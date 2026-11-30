#!/usr/bin/env python3
"""Build pinned ORT source for iOS without changing or reading the Suxin model.

Run on a standard macOS runner (Xcode, CMake, Git and Python must already exist):
  python3 tools/suxin/scripts/build_source_runtime.py \
    --work-dir "$RUNNER_TEMP/ebook-ort-source" \
    --output-dir "$RUNNER_TEMP/ebook-ort-runtime" --parallel 2

The full CPU build accepts the original ONNX bytes. It is deliberately not a
minimal/ORT-format conversion, and does not claim to remove Protobuf or Abseil.
No tools are installed, no signing identity is used and no model is downloaded.
SOURCE_RUNTIME.json is a build receipt, not an App privacy/compliance approval.
Raw compiler logs remain in work-dir; stdout contains bounded JSON progress only.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import time
import unittest


SOURCE_SHA = "33ca9628233dc8f002435e868d4c2e9f82766ca1"
SOURCE_REPOSITORY = "https://github.com/microsoft/onnxruntime.git"
# An explicit mirror is allowed only with identical Git commit and deps bytes.
SOURCE_MIRROR = "https://github.com/csukuangfj/onnxruntime.git"
DEPS_SHA256 = "894bd3f342b9fa570301f1a62830751e50657ec98a22b210d176b7dbb354ccc2"
VERSION = "1.28.2"
DEPLOYMENT_TARGET = "17.0"
PROTOBUF_PATCHES = {
    "protobuf_cmake.patch": "15c25dc027cdae5fabe907d1ca9d9372c654277e82c50c3c706d4f5946a6933d",
    "protobuf_android_log.patch": "89b3fae15ab93a394e5854bd0d1f1d63dedae12e7b638274e667b85debeffb94",
    "protobuf_s390x.patch": "c648a9222b7dbfd7989c0f392c3f5774d4a95e217e0df193316c54389ad0387a",
}
# v21.12 map.h with the exact pinned protobuf_cmake.patch applied. This proves
# this one header's resulting bytes, not a review of the entire dependency tree.
PROTOBUF_PATCHED_MAP_SHA256 = "8b7f70ff6725e2c79f42d4970cc84911ac47ccb42f0acbdf2b7780e6ba1a016b"
PACKAGE_SWIFT = '''// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "eBOOK-SourceRuntime",
    platforms: [.iOS(.v17)],
    products: [.library(name: "onnxruntime-ios", targets: ["OnnxruntimeIOS"])],
    targets: [.binaryTarget(name: "OnnxruntimeIOS", path: "onnxruntime.xcframework")]
)
'''
CMAKE_DEFINES = {
    "onnxruntime_USE_TELEMETRY": "OFF",
    "onnxruntime_ENABLE_INSTRUMENT": "OFF",
    "onnxruntime_ENABLE_MICROSOFT_INTERNAL": "OFF",
    "onnxruntime_BUILD_UNIT_TESTS": "OFF",
    # Upstream attaches the static-framework packaging commands to this target.
    # Only the separately prelinked static framework is staged for the App.
    "onnxruntime_BUILD_SHARED_LIB": "ON",
    "onnxruntime_BUILD_APPLE_FRAMEWORK": "ON",
    "onnxruntime_MINIMAL_BUILD": "OFF",
    "onnxruntime_EXTENDED_MINIMAL_BUILD": "OFF",
    "onnxruntime_DISABLE_EXCEPTIONS": "OFF",
    "onnxruntime_ENABLE_PYTHON": "OFF",
    "onnxruntime_USE_COREML": "OFF",
    "onnxruntime_USE_XNNPACK": "OFF",
    "onnxruntime_USE_KLEIDIAI": "OFF",
    "onnxruntime_USE_VCPKG": "OFF",
    "onnxruntime_USE_FULL_PROTOBUF": "OFF",
    "CMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED": "NO",
    "CMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED": "NO",
    "CMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY": "",
}


class BuildError(Exception):
    """A bounded, public-safe failure code; raw output stays in private logs."""


def require(condition: bool, code: str) -> None:
    if not condition:
        raise BuildError(code)


def digest(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def embedded_build_info(path: Path) -> list[str]:
    """Scan a large static archive with bounded memory, including chunk seams."""
    stamps: set[str] = set()
    tail = b""
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            combined = tail + block
            # A build stamp is small; require its terminating non-ASCII byte.
            for match in re.finditer(rb"ORT Build Info: ([ -~]{1,4096})(?=[^ -~])", combined):
                stamps.add(match.group(0).decode("ascii"))
            tail = combined[-8192:]
    require(bool(stamps), "EMBEDDED_SOURCE_STAMP_MISSING")
    for stamp in stamps:
        commit = re.search(r"git-commit-id=([0-9a-f]{7,40})(?:,|$)", stamp)
        require(commit is not None and SOURCE_SHA.startswith(commit.group(1)), "EMBEDDED_SOURCE_STAMP_MISMATCH")
    return sorted(stamps)


def emit(stage: str, **fields: object) -> None:
    print("EBOOK_SOURCE_RUNTIME " + json.dumps({"stage": stage, **fields}, sort_keys=True), flush=True)


def write_json(path: Path, value: object) -> None:
    path.write_text(json.dumps(value, indent=2, sort_keys=True) + "\n", encoding="utf-8", newline="\n")


def public_diagnostics(log_path: Path, work: Path) -> list[str]:
    """Bounded public-source compiler context; never publish the raw log."""
    with log_path.open("rb") as stream:
        stream.seek(max(0, log_path.stat().st_size - 256 * 1024))
        rows = stream.read().decode("utf-8", errors="replace").splitlines()
    error = re.compile(r"CMake Error|fatal error:|\berror:|FAILED:|Undefined symbols|\bld:|"
                       r"Could NOT find|CMake.*not found|Traceback \(most recent", re.I)
    selected: set[int] = set()
    for index, line in enumerate(rows):
        if error.search(line):
            selected.update(range(max(0, index - 1), min(len(rows), index + 5)))
            if len(selected) >= 30:
                break
    if not selected:
        selected.update(range(max(0, len(rows) - 16), len(rows)))
    result = []
    for index in sorted(selected)[:36]:
        line = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", rows[index])
        if re.search(r"BEGIN .*PRIVATE KEY|Authorization:|Bearer\s|password|access_token|"
                     r"client_secret|APP_STORE_CONNECT_PRIVATE_KEY", line, re.I):
            line = "<PRIVATE_VALUE_LINE_SUPPRESSED>"
        line = line.replace(str(work), "<WORK>").replace(str(Path.home()), "<HOME>")
        line = re.sub(r"/(?:Users|home)/[^/\s]+", "<HOME>", line)
        line = re.sub(r"[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}", "<UUID>", line)
        line = re.sub(r"(https?://[^\s?]+)\?[^\s]+", r"\1?<QUERY_SUPPRESSED>", line)
        result.append(line[:400])
    return result


def emit_failure_log(log_path: Path, work: Path, stage: str) -> None:
    details = public_diagnostics(log_path, work)
    log_path.with_suffix(".public.log").write_text("\n".join(details) + "\n", encoding="utf-8", newline="\n")
    emit(stage, status="FAIL", diagnostic_scope="BOUNDED_PUBLIC_SOURCE_BUILD_ONLY", details=details)


def run(command: list[str], *, cwd: Path, logs: Path, stage: str,
        timeout: int = 900, capture: bool = False) -> str:
    """Execute argv directly; never print command output, credentials or paths."""
    require(bool(re.fullmatch(r"[a-z0-9_-]+", stage)), "INVALID_STAGE")
    logs.mkdir(parents=True, exist_ok=True)
    started = time.monotonic()
    emit(stage, status="RUNNING")
    log_path = logs / (stage + ".log")
    with log_path.open("wb") as log:
        child = subprocess.Popen(command, cwd=cwd, stdout=log, stderr=subprocess.STDOUT,
                                 start_new_session=True)
        next_heartbeat = started + 45
        try:
            while child.poll() is None:
                elapsed = time.monotonic() - started
                if elapsed > timeout:
                    raise BuildError(stage.upper() + "_TIMEOUT")
                if time.monotonic() >= next_heartbeat:
                    emit(stage, status="RUNNING", elapsed_seconds=int(elapsed))
                    next_heartbeat += 45
                time.sleep(1)
        except BaseException:
            # Stop descendants too, so a timed-out xcodebuild cannot keep building.
            if child.poll() is None:
                if os.name == "posix":
                    import signal
                    os.killpg(child.pid, signal.SIGTERM)
                else:
                    child.terminate()
                try:
                    child.wait(timeout=15)
                except subprocess.TimeoutExpired:
                    if os.name == "posix":
                        os.killpg(child.pid, signal.SIGKILL)
                    else:
                        child.kill()
                    child.wait()
            log.flush()
            emit_failure_log(log_path, logs.parent, stage)
            raise
    if child.returncode != 0:
        emit_failure_log(log_path, logs.parent, stage)
        raise BuildError(stage.upper() + "_FAILED")
    emit(stage, status="PASS", elapsed_seconds=round(time.monotonic() - started, 3))
    if capture:
        require(log_path.stat().st_size <= 32 * 1024 * 1024, "CAPTURE_OUTPUT_LIMIT")
        return log_path.read_text(encoding="utf-8", errors="replace")
    return ""


def parse_dependencies(raw: str) -> list[dict[str, str]]:
    dependencies = []
    seen = set()
    for line in raw.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        pieces = line.split(";")
        require(len(pieces) == 3, "DEPENDENCY_ROW_SHAPE")
        name, url, checksum = pieces
        require(name not in seen and bool(re.fullmatch(r"[A-Za-z0-9_.-]+", name)), "DEPENDENCY_NAME")
        require(url.startswith("https://") and bool(re.fullmatch(r"[0-9a-f]{40}", checksum)),
                "DEPENDENCY_NOT_PINNED")
        seen.add(name)
        dependencies.append({"name": name, "url": url, "upstream_sha1": checksum})
    require(bool(dependencies), "DEPENDENCY_LIST_EMPTY")
    return dependencies


def parse_cache(text: str) -> dict[str, str]:
    return {m.group(1): m.group(2) for line in text.splitlines()
            if (m := re.fullmatch(r"([^#/:][^:=]*):[^=]+=(.*)", line))}


def source_patch_evidence(source: Path) -> list[dict[str, object]]:
    result = []
    for name, expected in PROTOBUF_PATCHES.items():
        path = source / "cmake/patches/protobuf" / name
        require(path.is_file() and not path.is_symlink(), "PROTOBUF_SOURCE_PATCH_MISSING")
        require(digest(path) == expected, "PROTOBUF_SOURCE_PATCH_HASH_MISMATCH")
        result.append({"path": "cmake/patches/protobuf/" + name,
                       "sha256": expected, "bytes": path.stat().st_size})
    return result


def postpatch_evidence(cache_text: str, build_dir: Path) -> dict[str, object]:
    cache = parse_cache(cache_text)
    require(cache.get("onnxruntime_USE_FULL_PROTOBUF") == "OFF", "PROTOBUF_LITE_NOT_CONFIGURED")
    tool_key = next((key for key in ["Patch_EXECUTABLE", "PATCH_EXECUTABLE"]
                     if cache.get(key) and not cache[key].endswith("-NOTFOUND")), None)
    require(tool_key is not None, "CMAKE_PATCH_EXECUTABLE_NOT_FOUND")
    tool = Path(cache[tool_key])
    require(tool.is_file() and os.access(tool, os.X_OK), "CMAKE_PATCH_EXECUTABLE_UNAVAILABLE")
    found_key = next((key for key in ["Patch_FOUND", "PATCH_FOUND"] if key in cache), None)
    if found_key:
        require(cache[found_key].upper() in ["ON", "TRUE", "1", "YES"], "CMAKE_PATCH_NOT_FOUND")
    header = build_dir / "Release/_deps/protobuf-src/src/google/protobuf/map.h"
    require(header.is_file() and not header.is_symlink(), "PROTOBUF_POSTPATCH_HEADER_MISSING")
    require(header.resolve().is_relative_to(build_dir.resolve()), "PROTOBUF_POSTPATCH_PATH_ESCAPE")
    require(digest(header) == PROTOBUF_PATCHED_MAP_SHA256, "PROTOBUF_POSTPATCH_HEADER_HASH_MISMATCH")
    text = header.read_text(encoding="utf-8")
    require("s += clock_gettime_nsec_np(CLOCK_UPTIME_RAW);" in text and "mach_absolute_time" not in text,
            "PROTOBUF_POSTPATCH_CALL_MISMATCH")
    evidence = {"scope": "EXACT_MAP_HEADER_ONLY_NOT_FULL_DEPENDENCY_TREE",
                "cmake_use_full_protobuf": "OFF", "patch_executable_cache_key": tool_key,
                "patch_executable_name": tool.name,
                "patch_found_cache_value": cache.get(found_key) if found_key else None,
                "patch_found_evidence": "CONFIGURED_EXECUTABLE_AND_EXACT_POSTPATCH_HEADER",
                "postpatch_header": "Release/_deps/protobuf-src/src/google/protobuf/map.h",
                "postpatch_header_sha256": digest(header), "postpatch_header_bytes": header.stat().st_size,
                "apple_entropy_call": "clock_gettime_nsec_np(CLOCK_UPTIME_RAW)",
                "mach_absolute_time_in_header": False,
                "privacy_reason_acceptance": "NOT_INFERRED_FROM_PATCH"}
    emit("protobuf_postpatch", status="PASS", header_sha256=evidence["postpatch_header_sha256"],
         apple_entropy_call=evidence["apple_entropy_call"], use_full_protobuf=False)
    return evidence


def privacy_resources(directory: Path | None) -> list[tuple[Path, str]]:
    """Accept only the two owner-audited source-variant privacy resource bundles."""
    if directory is None:
        return []
    require(directory.is_dir() and not directory.is_symlink(), "PRIVACY_DIR_INVALID")
    result = []
    for name, suffix, version in [("ONNXRuntimePrivacy", "onnxruntime", "1.28.2"),
                                  ("ProtobufPrivacy", "protobuf", "21.12")]:
        bundle = directory / (name + ".bundle")
        require(bundle.is_dir() and not bundle.is_symlink(), "PRIVACY_BUNDLE_MISSING")
        files = list(bundle.iterdir())
        require({p.name for p in files} == {"Info.plist", "PrivacyInfo.xcprivacy"}
                and all(p.is_file() and not p.is_symlink() for p in files), "PRIVACY_RESOURCE_WHITELIST")
        info = plistlib.loads((bundle / "Info.plist").read_bytes())
        require(info.get("CFBundleIdentifier") == "com.zhangsfish.ebook.sdkprivacy.source." + suffix
                and info.get("CFBundlePackageType") == "BNDL"
                and info.get("CFBundleName") == name
                and info.get("CFBundleShortVersionString") == version
                and info.get("CFBundleVersion") == "1" and "CFBundleExecutable" not in info,
                "PRIVACY_BUNDLE_IDENTITY_MISMATCH")
        manifest = plistlib.loads((bundle / "PrivacyInfo.xcprivacy").read_bytes())
        accessed = ([{"NSPrivacyAccessedAPIType": "NSPrivacyAccessedAPICategoryFileTimestamp",
                     "NSPrivacyAccessedAPITypeReasons": ["C617.1"]}] if name == "ONNXRuntimePrivacy" else [])
        expected = {"NSPrivacyTracking": False, "NSPrivacyTrackingDomains": [],
                    "NSPrivacyCollectedDataTypes": [], "NSPrivacyAccessedAPITypes": accessed}
        require(manifest == expected and manifest.get("NSPrivacyTracking") is False,
                "PRIVACY_MANIFEST_CONTENT_MISMATCH")
        if name == "ONNXRuntimePrivacy":
            result.append((bundle / "PrivacyInfo.xcprivacy", "PrivacyInfo.xcprivacy"))
        else:
            result.extend((bundle / filename, name + ".bundle/" + filename)
                          for filename in ["Info.plist", "PrivacyInfo.xcprivacy"])
    return result


def copy_privacy_resources(framework: Path, resources: list[tuple[Path, str]]) -> None:
    for source, relative in resources:
        target = framework / relative
        require(not target.exists() and not target.is_symlink(), "PRIVACY_TARGET_ALREADY_EXISTS")
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
        require(digest(target) == digest(source), "PRIVACY_COPY_DIGEST_MISMATCH")


def verify_cache(text: str, arch: str, sysroot: str) -> dict[str, str]:
    values = parse_cache(text)
    for key, expected in CMAKE_DEFINES.items():
        require(values.get(key) == expected, "CMAKE_SETTING_MISMATCH_" + key.upper())
    require(values.get("CMAKE_OSX_ARCHITECTURES") == arch, "CMAKE_ARCH_MISMATCH")
    actual_sysroot = values.get("CMAKE_OSX_SYSROOT", "").lower()
    require(sysroot in actual_sysroot, "CMAKE_SYSROOT_MISMATCH")
    require(values.get("CMAKE_OSX_DEPLOYMENT_TARGET") == DEPLOYMENT_TARGET, "CMAKE_TARGET_MISMATCH")
    require(values.get("CMAKE_GENERATOR") == "Xcode", "CMAKE_GENERATOR_MISMATCH")
    return {key: values[key] for key in [*CMAKE_DEFINES, "CMAKE_OSX_ARCHITECTURES",
                                       "CMAKE_OSX_DEPLOYMENT_TARGET", "CMAKE_GENERATOR"]}


def build_command(source: Path, build_dir: Path, sysroot: str, arch: str, parallel: int) -> list[str]:
    return [sys.executable, str(source / "tools/ci_build/build.py"), "--update", "--build",
            "--config", "Release", "--build_dir", str(build_dir), "--ios", "--use_xcode",
            "--apple_sysroot", sysroot, "--osx_arch", arch, "--apple_deploy_target", DEPLOYMENT_TARGET,
            "--build_apple_framework", "--parallel", str(parallel), "--skip_tests",
            "--skip_pip_install", "--skip_submodule_sync", "--no_kleidiai", "--cmake_extra_defines",
            *[f"{key}={value}" for key, value in CMAKE_DEFINES.items()]]


def verify_source(source: Path, logs: Path) -> list[dict[str, str]]:
    actual = run(["git", "rev-parse", "HEAD"], cwd=source, logs=logs,
                 stage="source_head", capture=True).strip()
    require(actual == SOURCE_SHA, "SOURCE_SHA_MISMATCH")
    dirty = run(["git", "status", "--porcelain=v1", "--untracked-files=all"],
                cwd=source, logs=logs, stage="source_clean", capture=True)
    require(not dirty.strip(), "SOURCE_NOT_CLEAN")
    modules = run(["git", "submodule", "status", "--recursive"], cwd=source,
                  logs=logs, stage="source_submodules", capture=True)
    require(all(not line or line.startswith(" ") for line in modules.splitlines()), "SUBMODULE_NOT_PINNED")
    require(digest(source / "cmake/deps.txt") == DEPS_SHA256, "DEPENDENCY_FILE_HASH_MISMATCH")
    require((source / "VERSION_NUMBER").read_text().strip() == VERSION, "SOURCE_VERSION_MISMATCH")
    source_patch_evidence(source)
    return parse_dependencies((source / "cmake/deps.txt").read_text(encoding="utf-8"))


def inspect_slice(framework: Path, build_dir: Path, sysroot: str, arch: str,
                  work: Path, logs: Path) -> dict[str, object]:
    prefix = sysroot + "_" + arch
    binary = framework / "onnxruntime"
    headers = framework / "Headers"
    require(binary.is_file() and (headers / "onnxruntime_c_api.h").is_file(), "FRAMEWORK_INCOMPLETE")
    require(binary.open("rb").read(8) == b"!<arch>\n", "FRAMEWORK_NOT_STATIC_ARCHIVE")
    architectures = run(["xcrun", "lipo", "-archs", str(binary)], cwd=work, logs=logs,
                        stage=prefix + "_arch", capture=True).strip().split()
    require(architectures == [arch], "FRAMEWORK_ARCH_MISMATCH")
    defined = run(["xcrun", "nm", "-gU", str(binary)], cwd=work, logs=logs,
                  stage=prefix + "_symbols", capture=True)
    require(any(re.search(r"\b[Tt]\s+_OrtGetApiBase$", line) for line in defined.splitlines()),
            "EXPORTED_C_API_MISSING")
    api_header = (headers / "onnxruntime_c_api.h").read_text(encoding="utf-8")
    version = re.search(r"^#define\s+ORT_API_VERSION\s+(\d+)\s*$", api_header, re.M)
    require(version is not None, "C_API_VERSION_MISSING")
    cache = build_dir / "Release/CMakeCache.txt"
    require(cache.is_file(), "CMAKE_CACHE_MISSING")
    cache_text = cache.read_text(encoding="utf-8")
    cache_evidence = verify_cache(cache_text, arch, sysroot)
    protobuf_evidence = postpatch_evidence(cache_text, build_dir)
    sdk = run(["xcrun", "--sdk", sysroot, "--show-sdk-path"], cwd=work, logs=logs,
              stage=prefix + "_sdk", capture=True).strip()
    require(Path(sdk).is_dir(), "SDK_PATH_INVALID")
    probe = work / (prefix + "_api_probe.cpp")
    probe.write_text('#include "onnxruntime_c_api.h"\nint main() {\n'
                     'const OrtApiBase* base = OrtGetApiBase();\n'
                     'return base && base->GetApi(ORT_API_VERSION) ? 0 : 1;\n}\n',
                     encoding="utf-8", newline="\n")
    executable = work / (prefix + "_api_probe")
    target = f"{arch}-apple-ios{DEPLOYMENT_TARGET}" + ("-simulator" if sysroot == "iphonesimulator" else "")
    run(["xcrun", "--sdk", sysroot, "clang++", "-target", target, "-isysroot", sdk,
         "-std=c++17", "-I", str(headers), str(probe), str(binary), "-lz", "-framework",
         "Foundation", "-framework", "Accelerate", "-o", str(executable)],
        cwd=work, logs=logs, stage=prefix + "_api_link", timeout=300)
    build_version = run(["xcrun", "vtool", "-show-build", str(executable)], cwd=work,
                        logs=logs, stage=prefix + "_platform", capture=True)
    expected_platform = "IOSSIMULATOR" if sysroot == "iphonesimulator" else "IOS"
    require(bool(re.search(r"\bplatform\s+" + expected_platform + r"\b", build_version)),
            "LINKED_PLATFORM_MISMATCH")
    return {"platform": sysroot, "architecture": arch, "binary_sha256": digest(binary),
            "binary_bytes": binary.stat().st_size, "exported_c_api": "OrtGetApiBase",
            "c_api_version": int(version.group(1)), "c_api_link": "PASS_NOT_EXECUTED",
            "embedded_build_info": embedded_build_info(binary),
            "postpatch_protobuf": protobuf_evidence,
            "cache": cache_evidence,
            "defined_component_symbol_counts": {
                "Abseil": sum("absl" in line for line in defined.splitlines()),
                "Protobuf": sum("protobuf" in line for line in defined.splitlines())}}


def perform(args: argparse.Namespace) -> None:
    require(platform.system() == "Darwin", "MACOS_XCODE_REQUIRED")
    require(1 <= args.parallel <= 4, "PARALLEL_OUT_OF_RANGE")
    require(60 <= args.build_timeout_seconds <= 18000, "TIMEOUT_OUT_OF_RANGE")
    for command in ["git", "cmake", "xcrun", "xcodebuild"]:
        require(shutil.which(command) is not None, "MISSING_" + command.upper())
    resources = privacy_resources(args.privacy_dir)
    work, output = args.work_dir.resolve(), args.output_dir.resolve()
    require(work != output and work not in output.parents and output not in work.parents,
            "WORK_OUTPUT_MUST_BE_DISJOINT")
    require(not work.exists() or not any(work.iterdir()), "WORK_DIR_NOT_EMPTY")
    require(not output.exists() or not any(output.iterdir()), "OUTPUT_DIR_NOT_EMPTY")
    work.mkdir(parents=True, exist_ok=True)
    output.mkdir(parents=True, exist_ok=True)
    logs = work / "logs"
    receipt: dict[str, object] = {
        "schema": "ebook-source-runtime-v1", "status": "RUNNING", "source_sha": SOURCE_SHA,
        "source_repository": args.source_repository, "runtime_version": VERSION,
        "deps_sha256": DEPS_SHA256, "configuration": "Release", "execution_provider": "CPU",
        "original_onnx_model": "NOT_READ_OR_MODIFIED", "minimal_build": False,
        "telemetry_requested": False, "sdk_supplier_signature": "NOT_CLAIMED_SOURCE_BUILD",
        "privacy_compliance": "NOT_ESTABLISHED", "model_inference": "NOT_RUN",
        "source_dependencies_still_require_privacy_materials": True,
    }
    started = time.monotonic()
    try:
        xcode = run(["xcodebuild", "-version"], cwd=work, logs=logs, stage="xcode_version", capture=True)
        receipt["xcode"] = xcode.strip().splitlines()
        cmake = run(["cmake", "--version"], cwd=work, logs=logs, stage="cmake_version", capture=True)
        receipt["cmake"] = cmake.splitlines()[0]
        source = work / "source"
        source.mkdir()
        run(["git", "init", "--quiet"], cwd=source, logs=logs, stage="source_init")
        run(["git", "remote", "add", "origin", args.source_repository], cwd=source,
            logs=logs, stage="source_remote")
        run(["git", "-c", "protocol.file.allow=never", "fetch", "--no-tags", "--depth", "1", "origin", SOURCE_SHA],
            cwd=source, logs=logs, stage="source_fetch", timeout=1800)
        run(["git", "-c", "core.autocrlf=false", "checkout", "--detach", SOURCE_SHA],
            cwd=source, logs=logs, stage="source_checkout")
        run(["git", "-c", "protocol.file.allow=never", "submodule", "update", "--init", "--recursive", "--depth", "1"],
            cwd=source, logs=logs, stage="source_submodule_checkout", timeout=1800)
        receipt["dependencies"] = verify_source(source, logs)
        receipt["protobuf_source_patches"] = source_patch_evidence(source)
        receipt["privacy_resources"] = [{"source_bundle": path.parent.name,
                                         "source_filename": path.name,
                                         "framework_path": relative,
                                         "sha256": digest(path), "bytes": path.stat().st_size}
                                        for path, relative in resources]
        slices = []
        commands = []
        for sysroot, arch in [("iphoneos", "arm64"), ("iphonesimulator", args.simulator_arch)]:
            build_dir = work / (sysroot + "-" + arch)
            command = build_command(source, build_dir, sysroot, arch, args.parallel)
            # Public receipt uses placeholders, never runner-private absolute paths.
            commands.append([part.replace(str(work), "<WORK>") for part in command])
            run(command, cwd=source, logs=logs, stage=sysroot + "_build", timeout=args.build_timeout_seconds)
            found = [p for p in build_dir.rglob("onnxruntime.framework") if p.parent.name == "static_framework"]
            require(len(found) == 1, "STATIC_FRAMEWORK_COUNT")
            copy_privacy_resources(found[0], resources)
            slices.append((found[0], inspect_slice(found[0], build_dir, sysroot, arch, work, logs)))
        verify_source(source, logs)
        receipt["build_commands"] = commands
        receipt["slices"] = [evidence for _, evidence in slices]
        xcframework = output / "onnxruntime.xcframework"
        run(["xcodebuild", "-create-xcframework", *[value for framework, _ in slices
             for value in ["-framework", str(framework)]], "-output", str(xcframework)],
            cwd=work, logs=logs, stage="assemble_xcframework", timeout=300)
        info = plistlib.loads((xcframework / "Info.plist").read_bytes())
        libraries = info.get("AvailableLibraries", [])
        require(len(libraries) == 2, "XCFRAMEWORK_SLICE_COUNT")
        expected = {("ios", None, ("arm64",)), ("ios", "simulator", (args.simulator_arch,))}
        actual = {(v.get("SupportedPlatform"), v.get("SupportedPlatformVariant"),
                   tuple(v.get("SupportedArchitectures", []))) for v in libraries}
        require(actual == expected, "XCFRAMEWORK_PLATFORMS_MISMATCH")
        shutil.copy2(source / "LICENSE", output / "ORT-LICENSE.txt")
        shutil.copy2(source / "ThirdPartyNotices.txt", output / "ORT-ThirdPartyNotices.txt")
        shutil.copy2(source / "cmake/deps.txt", output / "ORT-deps.txt")
        (output / "Package.swift").write_text(PACKAGE_SWIFT, encoding="utf-8", newline="\n")
        receipt["output_files"] = [{"path": str(p.relative_to(output)).replace("\\", "/"),
                                    "sha256": digest(p), "bytes": p.stat().st_size}
                                   for p in sorted(output.rglob("*")) if p.is_file()]
        receipt["status"] = "PASS_SOURCE_BUILD_AND_C_API_LINK"
        receipt["elapsed_seconds"] = round(time.monotonic() - started, 3)
        write_json(output / "SOURCE_RUNTIME.json", receipt)
        emit("complete", status=receipt["status"], source_sha=SOURCE_SHA,
             slice_count=len(slices), elapsed_seconds=receipt["elapsed_seconds"])
    except BaseException as exc:
        receipt["status"] = "FAIL"
        receipt["failure_code"] = str(exc) if isinstance(exc, BuildError) else type(exc).__name__
        receipt["elapsed_seconds"] = round(time.monotonic() - started, 3)
        write_json(output / "SOURCE_RUNTIME.json", receipt)
        raise


class ContractTests(unittest.TestCase):
    def test_full_cpu_command_preserves_onnx_and_telemetry_off(self):
        command = build_command(Path("source"), Path("build"), "iphoneos", "arm64", 2)
        self.assertNotIn("--minimal_build", command)
        self.assertNotIn("--use_coreml", command)
        self.assertIn("onnxruntime_USE_TELEMETRY=OFF", command)
        self.assertIn("onnxruntime_BUILD_SHARED_LIB=ON", command)
        self.assertIn("--skip_pip_install", command)
        self.assertIn("onnxruntime_DISABLE_EXCEPTIONS=OFF", command)
        self.assertIn("onnxruntime_USE_FULL_PROTOBUF=OFF", command)
        self.assertIn('name: "OnnxruntimeIOS", path: "onnxruntime.xcframework"', PACKAGE_SWIFT)

    def test_unpinned_dependency_rejected(self):
        for raw in ["a;http://example.com/a;" + "a" * 40,
                    "a;https://example.com/a;latest", "a;https://example.com/a;" + "a" * 40 + ";extra"]:
            with self.assertRaises(BuildError):
                parse_dependencies(raw)

    def test_dependency_duplicates_rejected(self):
        line = "a;https://example.com/a;" + "a" * 40
        with self.assertRaises(BuildError):
            parse_dependencies(line + "\n" + line)

    def test_cache_rejects_telemetry_and_wrong_arch(self):
        cache = {**CMAKE_DEFINES, "CMAKE_OSX_ARCHITECTURES": "arm64",
                 "CMAKE_OSX_SYSROOT": "iphoneos", "CMAKE_OSX_DEPLOYMENT_TARGET": "17.0",
                 "CMAKE_GENERATOR": "Xcode"}
        def text():
            return "\n".join(f"{k}:STRING={v}" for k, v in cache.items())
        verify_cache(text(), "arm64", "iphoneos")
        cache["onnxruntime_USE_TELEMETRY"] = "ON"
        with self.assertRaises(BuildError):
            verify_cache(text(), "arm64", "iphoneos")
        cache["onnxruntime_USE_TELEMETRY"] = "OFF"
        with self.assertRaises(BuildError):
            verify_cache(text(), "x86_64", "iphoneos")

    def test_file_digest_is_actual_bytes(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "original"
            path.write_bytes(b"abc")
            self.assertEqual(digest(path), hashlib.sha256(b"abc").hexdigest())

    def test_embedded_stamp_rejects_wrong_commit(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "archive"
            # Put the real stamp across a 1 MiB scan boundary.
            prefix = b"x" * (1024 * 1024 - 5)
            path.write_bytes(prefix + b"ORT Build Info: git-commit-id=" + SOURCE_SHA[:7].encode() + b", CPU\x00")
            self.assertEqual(len(embedded_build_info(path)), 1)
            path.write_bytes(b"ORT Build Info: git-commit-id=abcdef0, CPU\x00")
            with self.assertRaises(BuildError):
                embedded_build_info(path)

    def test_unpatched_header_cannot_pass(self):
        with tempfile.TemporaryDirectory() as directory:
            build = Path(directory)
            header = build / "Release/_deps/protobuf-src/src/google/protobuf/map.h"
            header.parent.mkdir(parents=True)
            header.write_text("s += mach_absolute_time();\n", encoding="utf-8")
            cache = "onnxruntime_USE_FULL_PROTOBUF:BOOL=OFF\nPatch_EXECUTABLE:FILEPATH=" + sys.executable
            with self.assertRaisesRegex(BuildError, "POSTPATCH_HEADER_HASH_MISMATCH"):
                postpatch_evidence(cache, build)

    def test_missing_patch_tool_cannot_pass(self):
        with self.assertRaisesRegex(BuildError, "PATCH_EXECUTABLE_NOT_FOUND"):
            postpatch_evidence("onnxruntime_USE_FULL_PROTOBUF:BOOL=OFF\nPatch_EXECUTABLE:FILEPATH=Patch_EXECUTABLE-NOTFOUND",
                               Path("unused"))

    def test_diagnostics_are_bounded_and_private_values_suppressed(self):
        with tempfile.TemporaryDirectory() as directory:
            work = Path(directory)
            log = work / "compile.log"
            log.write_text("noise\n" * 100 + "CMake Error at " + str(work) + "/source/CMakeLists.txt:1\n"
                           + "https://example.com/build?token=private\nAuthorization: Bearer private\n"
                           + "/Users/private-owner/file.cpp\n" + "x" * 2000 + "\n", encoding="utf-8")
            result = public_diagnostics(log, work)
            text = "\n".join(result)
            self.assertNotIn(str(work), text)
            self.assertNotIn("private-owner", text)
            self.assertNotIn("token=private", text)
            self.assertNotIn("Bearer private", text)
            self.assertLessEqual(len(result), 36)
            self.assertTrue(all(len(line) <= 400 for line in result))

    def test_privacy_copy_refuses_to_overwrite_framework_resource(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "PrivacyInfo.xcprivacy"
            source.write_bytes(b"new")
            framework = root / "onnxruntime.framework"
            framework.mkdir()
            (framework / "PrivacyInfo.xcprivacy").write_bytes(b"existing")
            with self.assertRaisesRegex(BuildError, "PRIVACY_TARGET_ALREADY_EXISTS"):
                copy_privacy_resources(framework, [(source, "PrivacyInfo.xcprivacy")])


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--work-dir", type=Path)
    parser.add_argument("--output-dir", type=Path)
    parser.add_argument("--simulator-arch", choices=["arm64", "x86_64"],
                        default="arm64" if platform.machine().lower() in ["arm64", "aarch64"] else "x86_64")
    parser.add_argument("--source-repository", choices=[SOURCE_REPOSITORY, SOURCE_MIRROR], default=SOURCE_REPOSITORY,
                        help="Explicit source host; both require identical pinned commit/deps. No automatic fallback.")
    parser.add_argument("--parallel", type=int, default=2)
    parser.add_argument("--privacy-dir", type=Path,
                        help="Audited tools/suxin/privacy/source; copy ORT manifest and Protobuf bundle into both slices.")
    parser.add_argument("--build-timeout-seconds", type=int, default=9000)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        result = unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(ContractTests))
        return 0 if result.wasSuccessful() else 1
    if not args.work_dir or not args.output_dir:
        parser.error("--work-dir and --output-dir are required")
    try:
        perform(args)
    except Exception as exc:
        code = str(exc) if isinstance(exc, BuildError) else type(exc).__name__
        emit("failed", status="FAIL", failure_code=code)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
