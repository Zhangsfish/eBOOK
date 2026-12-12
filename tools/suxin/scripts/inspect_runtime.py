"""Inspect a hash-pinned iOS XCFramework as data, never install/execute it.

Distinguish original ZIP notices from hash-pinned, matching-source supplements.
No neural model or waveform is included in the resulting small JSON evidence.
"""
from pathlib import Path, PurePosixPath
import argparse
import hashlib
import json
import plistlib
import re
import struct
import subprocess
import urllib.request
import urllib.error
import zipfile

ROOT = Path(__file__).resolve().parents[3]
URL = 'https://github.com/csukuangfj/onnxruntime-libs/releases/download/v1.28.2/onnxruntime-ios-static-xcframework-1.28.2.xcframework.zip'
SHA = '2c2299acbb461d26d4bac4bc85985d40e7c7177ed6072703ae0846d88b0b4599'
SOURCE_COMMIT = '33ca9628233dc8f002435e868d4c2e9f82766ca1'
SOURCE_DEPS_SHA = '894bd3f342b9fa570301f1a62830751e50657ec98a22b210d176b7dbb354ccc2'
MAX_BINARY = 256 * 1024 * 1024
SOURCE_NOTICES = [
    ('LICENSE', 'ONNXRuntime-LICENSE.txt', 1073,
     '2f07c72751aed99790b8a4869cf2311df85a860b22ded05fa22803587a48922c'),
    ('ThirdPartyNotices.txt', 'ONNXRuntime-ThirdPartyNotices.txt', 325054,
     '0e07b95f3a8d6230037707c5c4a2b554d12c4cb67369669ac255635528ffcee2'),
]
EIGEN_COMMIT = '1d8b82b0740839c0de7f1242a3585e3390ff5f33'
SOURCE_AVAILABILITY = [
    {'component': 'Eigen', 'source_commit': EIGEN_COMMIT, 'kind': 'source_archive',
     'source_url': f'https://github.com/eigen-mirror/eigen/archive/{EIGEN_COMMIT}/eigen-{EIGEN_COMMIT}.zip',
     'bytes': 4075744, 'sha256': '6a60d76351f97132669daeeb721d6bf14b008101883ad2d687a3201c5c461eb0',
     'ort_dependency_sha1': '05b19b49e6fbb91246be711d801160528c135e34'},
    {'component': 'Eigen', 'source_commit': SOURCE_COMMIT, 'kind': 'upstream_patch',
     'source_url': f'https://raw.githubusercontent.com/csukuangfj/onnxruntime/{SOURCE_COMMIT}/cmake/patches/eigen/s390x-build.patch',
     'bytes': 17794, 'sha256': '6d41f4504f665bc591336c668a1aa16ffc5e0f02fe9c2f9c46c6f5660b54c849'},
    {'component': 'Eigen', 'source_commit': SOURCE_COMMIT, 'kind': 'upstream_patch',
     'source_url': f'https://raw.githubusercontent.com/csukuangfj/onnxruntime/{SOURCE_COMMIT}/cmake/patches/eigen/s390x-build-werror.patch',
     'bytes': 610, 'sha256': 'a1a7b0ca8382cb00542587b6bc725f59abd59ad5bb491825f7876ad6e344ef0b'},
]


def digest(path):
    with path.open('rb') as source:
        return hashlib.file_digest(source, 'sha256').hexdigest()


def binary_architectures(data, depth=0):
    """Read actual Mach-O/static-archive CPU types; plist labels are not proof."""
    if not data or len(data) > MAX_BINARY or depth > 2:
        raise ValueError('Runtime binary size or nesting is invalid')
    magic = data[:4]
    fat_formats = {b'\xca\xfe\xba\xbe': ('>', False), b'\xbe\xba\xfe\xca': ('<', False),
                   b'\xca\xfe\xba\xbf': ('>', True), b'\xbf\xba\xfe\xca': ('<', True)}
    if magic in fat_formats:
        endian, wide = fat_formats[magic]
        if len(data) < 8:
            raise ValueError('Runtime fat header is truncated')
        count = struct.unpack_from(endian + 'I', data, 4)[0]
        width = 32 if wide else 20
        table_end = 8 + count * width
        if not 0 < count <= 16 or table_end > len(data):
            raise ValueError('Runtime fat architecture table is invalid')
        cpus, ranges = set(), []
        for index in range(count):
            row = struct.unpack_from(endian + ('IIQQII' if wide else 'IIIII'), data, 8 + index * width)
            cpu, _, offset, size = row[:4]
            if not size or offset < table_end or offset + size > len(data):
                raise ValueError('Runtime fat slice bounds are invalid')
            if cpu in cpus or any(offset < end and start < offset + size for start, end in ranges):
                raise ValueError('Runtime fat slices are duplicated or overlapping')
            actual = binary_architectures(data[offset:offset + size], depth + 1)
            if actual != [cpu_name(cpu)]:
                raise ValueError('Runtime fat CPU does not match its actual slice')
            cpus.add(cpu)
            ranges.append((offset, offset + size))
        return sorted(cpu_name(cpu) for cpu in cpus)
    if data.startswith(b'!<arch>\n'):
        offset, cpus = 8, set()
        while offset < len(data):
            if offset + 60 > len(data) or data[offset + 58:offset + 60] != b'`\n':
                raise ValueError('Runtime static archive header is invalid')
            header = data[offset:offset + 60]
            try:
                size = int(header[48:58].decode('ascii').strip())
            except (ValueError, UnicodeError) as error:
                raise ValueError('Runtime static archive member size is invalid') from error
            if size < 0 or offset + 60 + size > len(data):
                raise ValueError('Runtime static archive member bounds are invalid')
            payload = data[offset + 60:offset + 60 + size]
            name = header[:16].decode('ascii').strip()
            if name.startswith('#1/'):
                try:
                    width = int(name[3:])
                except ValueError as error:
                    raise ValueError('Runtime static archive filename is invalid') from error
                if not 0 < width <= len(payload):
                    raise ValueError('Runtime static archive filename bounds are invalid')
                name, payload = payload[:width].rstrip(b'\0').decode('utf-8'), payload[width:]
            if payload[:4] in {b'\xcf\xfa\xed\xfe', b'\xfe\xed\xfa\xcf',
                               b'\xce\xfa\xed\xfe', b'\xfe\xed\xfa\xce'}:
                cpus.update(binary_architectures(payload, depth + 1))
            elif name.rstrip('/') not in {'', '__.SYMDEF', '__.SYMDEF SORTED',
                                         '__.SYMDEF_64', '__.SYMDEF_64 SORTED'}:
                raise ValueError('Runtime static archive has an unrecognized object format')
            offset += 60 + size + size % 2
        if offset != len(data) or len(cpus) != 1:
            raise ValueError('Runtime static archive must contain one actual CPU architecture')
        return sorted(cpus)
    thin_formats = {b'\xcf\xfa\xed\xfe': ('<', 32), b'\xfe\xed\xfa\xcf': ('>', 32),
                    b'\xce\xfa\xed\xfe': ('<', 28), b'\xfe\xed\xfa\xce': ('>', 28)}
    if magic not in thin_formats:
        raise ValueError('Runtime binary is not Mach-O or a static archive')
    endian, header_size = thin_formats[magic]
    if len(data) < header_size:
        raise ValueError('Runtime Mach-O header is truncated')
    return [cpu_name(struct.unpack_from(endian + 'I', data, 4)[0])]


def cpu_name(cpu):
    names = {0x0100000C: 'arm64', 0x01000007: 'x86_64'}
    if cpu not in names:
        raise ValueError('Runtime has an unsupported CPU architecture')
    return names[cpu]


def source_file(package, relative):
    """Resolve only ordinary package files, without following a symlink escape."""
    path = PurePosixPath(relative)
    if not isinstance(relative, str) or not path.parts or path.is_absolute() or '..' in path.parts or '\\' in relative:
        raise ValueError('Source runtime package path is invalid')
    target = package.joinpath(*path.parts)
    if any(package.joinpath(*path.parts[:index]).is_symlink() for index in range(1, len(path.parts) + 1)):
        raise ValueError('Source runtime package must not contain symbolic links')
    if not target.is_file() or not target.resolve().is_relative_to(package):
        raise ValueError('Source runtime package file is missing or outside its root')
    return target


def inspect_source_package(package):
    """Bind a completed pinned-source build receipt to the bytes actually linked.

    No vendor archive is read or downloaded. A receipt/hash match establishes
    artifact integrity, not deterministic reproducibility or Apple clearance.
    """
    package = package.resolve()
    if not package.is_dir():
        raise ValueError('Source runtime package directory is missing')
    receipt_path = source_file(package, 'SOURCE_RUNTIME.json')
    if receipt_path.stat().st_size > 1024 * 1024:
        raise ValueError('Source runtime build receipt is too large')
    receipt = json.loads(receipt_path.read_text(encoding='utf-8'))
    expected = {'schema': 'ebook-source-runtime-v1', 'status': 'PASS_SOURCE_BUILD_AND_C_API_LINK',
                'source_sha': SOURCE_COMMIT, 'runtime_version': '1.28.2', 'deps_sha256': SOURCE_DEPS_SHA,
                'configuration': 'Release', 'execution_provider': 'CPU'}
    if any(receipt.get(key) != value for key, value in expected.items()):
        raise ValueError('Source runtime receipt does not identify the completed pinned CPU build')
    if receipt.get('minimal_build') is not False or receipt.get('telemetry_requested') is not False:
        raise ValueError('Source runtime must retain full ONNX support with telemetry disabled')
    if receipt.get('source_repository') not in {'https://github.com/microsoft/onnxruntime.git',
                                               'https://github.com/csukuangfj/onnxruntime.git'}:
        raise ValueError('Source runtime receipt repository is unexpected')
    outputs = receipt.get('output_files')
    if not isinstance(outputs, list) or not 1 <= len(outputs) <= 512:
        raise ValueError('Source runtime receipt output list is invalid')
    declared = {}
    for row in outputs:
        if not isinstance(row, dict) or not isinstance(row.get('path'), str) or row['path'] in declared:
            raise ValueError('Source runtime receipt output paths are invalid or duplicated')
        target = source_file(package, row['path'])
        if (type(row.get('bytes')) is not int or not 0 < row['bytes'] <= MAX_BINARY or
                not isinstance(row.get('sha256'), str) or not re.fullmatch(r'[0-9a-f]{64}', row['sha256']) or
                target.stat().st_size != row['bytes'] or digest(target) != row['sha256']):
            raise ValueError('Source runtime output differs from its completed build receipt')
        declared[row['path']] = row
    for source, _, size, sha in SOURCE_NOTICES:
        relative = 'ORT-LICENSE.txt' if source == 'LICENSE' else 'ORT-ThirdPartyNotices.txt'
        if relative not in declared or declared[relative]['bytes'] != size or declared[relative]['sha256'] != sha:
            raise ValueError('Source runtime exact-commit notices do not match the pinned source')
    if declared.get('ORT-deps.txt', {}).get('sha256') != SOURCE_DEPS_SHA:
        raise ValueError('Source runtime dependency declarations do not match the pinned source')
    info_relative = 'onnxruntime.xcframework/Info.plist'
    if info_relative not in declared or declared[info_relative]['bytes'] > 1024 * 1024:
        raise ValueError('Source runtime XCFramework plist is missing from its receipt')
    info = plistlib.loads(source_file(package, info_relative).read_bytes())
    libraries = info.get('AvailableLibraries')
    if not isinstance(libraries, list) or len(libraries) != 2:
        raise ValueError('Source runtime requires exactly device and simulator libraries')
    receipt_slices = receipt.get('slices')
    if not isinstance(receipt_slices, list) or len(receipt_slices) != 2:
        raise ValueError('Source runtime receipt requires exactly device and simulator slices')
    binaries, platforms = [], set()
    for library in libraries:
        variant = library.get('SupportedPlatformVariant')
        if library.get('SupportedPlatform') != 'ios' or variant not in {None, 'simulator'} or variant in platforms:
            raise ValueError('Source runtime library platform is invalid or duplicated')
        platforms.add(variant)
        identifier, library_path = library.get('LibraryIdentifier'), library.get('LibraryPath')
        if not isinstance(identifier, str) or not re.fullmatch(r'[A-Za-z0-9_-]+', identifier) or library_path != 'onnxruntime.framework':
            raise ValueError('Source runtime framework path is unexpected')
        member = f'onnxruntime.xcframework/{identifier}/{library_path}/onnxruntime'
        if member not in declared:
            raise ValueError('Source runtime binary is missing from its receipt')
        data = source_file(package, member).read_bytes()
        architectures = binary_architectures(data)
        if (architectures != sorted(library.get('SupportedArchitectures', [])) or len(architectures) != 1 or
                variant is None and architectures != ['arm64']):
            raise ValueError('Source runtime binary CPU does not match its XCFramework platform')
        stamps = sorted({stamp.decode('ascii') for stamp in re.findall(rb'ORT Build Info: [ -~]+', data)})
        commits = [re.search(r'git-commit-id=([0-9a-f]{7,40})(?:,|$)', stamp) for stamp in stamps]
        if not commits or any(match is None or not SOURCE_COMMIT.startswith(match.group(1)) for match in commits):
            raise ValueError('Source runtime embedded build commit does not match the pinned source')
        platform = 'iphonesimulator' if variant == 'simulator' else 'iphoneos'
        matches = [row for row in receipt_slices if isinstance(row, dict) and
                   row.get('platform') == platform and row.get('architecture') == architectures[0]]
        if len(matches) != 1 or matches[0].get('binary_sha256') != declared[member]['sha256'] or matches[0].get('binary_bytes') != len(data):
            raise ValueError('Source runtime slice does not match its actual binary')
        binaries.append({'member': member, 'sha256': declared[member]['sha256'], 'bytes': len(data),
                         'actual_architectures': architectures, 'embedded_build_info': stamps})
    return {'runtime_version': '1.28.2', 'runtime_origin': 'SOURCE_BUILD',
            'source_package': {**expected, 'receipt_sha256': digest(receipt_path),
                               'source_repository': receipt['source_repository'],
                               'output_files_verified': len(declared), 'artifact_integrity_verified': True,
                               'reproducible_build_verified': False},
            'available_libraries': libraries, 'binaries': binaries, 'included_notices': [],
            'distribution_clearance': 'PENDING_INDEPENDENT_REVIEW',
            'notice_limits': 'Pinned-source build receipt and actual output hashes verified; not deterministic reproducibility, supplier signature, complete dependency privacy, or App Store clearance.'}


def inspect_vendor_archive(archive, notices, explicit=False):
    """Retain the existing hash-pinned vendor path for historical beta builds."""
    if not archive.exists():
        if explicit:
            raise FileNotFoundError('Specified local archive does not exist')
        archive.parent.mkdir(parents=True, exist_ok=True)
        part = archive.with_suffix('.partial')
        with urllib.request.urlopen(URL, timeout=90) as response, part.open('xb') as output:
            total = 0
            while data := response.read(1024 * 1024):
                total += len(data)
                if total > 256 * 1024 * 1024:
                    raise ValueError('Unexpected runtime archive size')
                output.write(data)
        if digest(part) != SHA:
            raise ValueError('Runtime checksum mismatch; preserve partial for inspection')
        part.rename(archive)
    if digest(archive) != SHA:
        raise ValueError('Runtime checksum mismatch; existing file preserved')
    with zipfile.ZipFile(archive) as package:
        members = package.namelist()
        plist_name = next(name for name in members if name.endswith('.xcframework/Info.plist'))
        info = plistlib.loads(package.read(plist_name))
        included = []
        for name in members:
            leaf = Path(name).name
            if leaf.lower() in ['license', 'license.txt', 'thirdpartynotices.txt', 'third_party_notices.txt', 'notice', 'notice.txt']:
                data = package.read(name)
                if len(data) > 2 * 1024 * 1024:
                    raise ValueError('Unexpected notice size')
                output_name = hashlib.sha256(name.encode()).hexdigest()[:10] + '-' + leaf
                (notices / output_name).write_bytes(data)
                included.append({'member': name, 'bundle_file': output_name, 'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()})
        binaries = []
        for name in members:
            if not name.endswith('/onnxruntime.framework/onnxruntime'):
                continue
            data = package.read(name)
            stamps = sorted({stamp.decode('ascii') for stamp in re.findall(rb'ORT Build Info: [ -~]+', data)})
            if not stamps or any('git-commit-id=' + SOURCE_COMMIT[:7] + ',' not in stamp for stamp in stamps):
                raise ValueError('Runtime embedded source commit does not match notice source')
            binaries.append({'member': name, 'sha256': hashlib.sha256(data).hexdigest(),
                             'bytes': len(data), 'embedded_build_info': stamps})
    return {'runtime_version': '1.28.2', 'spm_revision': '8ebc5ebf92190903c274a7621ba4c96a732335ec',
            'archive_url': URL, 'archive_sha256': SHA, 'archive_bytes': archive.stat().st_size,
            'available_libraries': info['AvailableLibraries'], 'binaries': binaries, 'included_notices': included,
            'distribution_clearance': 'PENDING_INDEPENDENT_REVIEW',
            'notice_limits': 'Exact embedded commit located in binary publisher fork; not a reproducible-build proof or complete static dependency BOM/model-rights determination.'}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--archive', type=Path)
    parser.add_argument('--verify-spm-dir', type=Path)
    parser.add_argument('--source-package', type=Path,
                        help='Inspect a completed pinned-source build without downloading/reading the vendor binary')
    args = parser.parse_args()
    if args.source_package and (args.archive or args.verify_spm_dir):
        parser.error('--source-package is separate from --archive and --verify-spm-dir')
    local = ROOT / '.local-test-data/s02b'
    notices = local / 'bundle/NativeNotices'
    if args.source_package:
        evidence = inspect_source_package(args.source_package)
        # Verify the complete package before changing canonical bundled evidence.
        notices.mkdir(parents=True, exist_ok=True)
    else:
        notices.mkdir(parents=True, exist_ok=True)
        archive = args.archive or local / 'downloads/onnxruntime-ios-1.28.2.zip'
        evidence = inspect_vendor_archive(archive, notices, explicit=bool(args.archive))
    supplemental = []
    source_cache = local / 'downloads/source-notices'
    if not args.source_package:
        source_cache.mkdir(parents=True, exist_ok=True)
    for path, bundle_file, size, sha in SOURCE_NOTICES:
        url = f'https://raw.githubusercontent.com/csukuangfj/onnxruntime/{SOURCE_COMMIT}/{path}'
        cached = source_cache / (SOURCE_COMMIT[:7] + '-' + bundle_file)
        if args.source_package:
            source_name = 'ORT-LICENSE.txt' if path == 'LICENSE' else 'ORT-ThirdPartyNotices.txt'
            data = source_file(args.source_package.resolve(), source_name).read_bytes()
        elif cached.exists():
            data = cached.read_bytes()
        else:
            with urllib.request.urlopen(url, timeout=30) as response:
                data = response.read(size + 1)
        if len(data) != size or hashlib.sha256(data).hexdigest() != sha:
            raise ValueError('Exact-commit source notice integrity mismatch')
        if not args.source_package and not cached.exists():
            cached.write_bytes(data)
        (notices / bundle_file).write_bytes(data)
        supplemental.append({'source_url': url, 'source_repository': 'csukuangfj/onnxruntime',
                             'source_commit': SOURCE_COMMIT, 'bundle_file': bundle_file,
                             'bytes': size, 'sha256': sha, 'embedded_short_commit_matches': True,
                             'reproducible_build_verified': False})
    evidence['supplemental_source_notices'] = supplemental
    queries = []
    # Source mode is entirely local. Upstream HTTP probes remain in the original
    # vendor mode and never stand in for a package/source integrity check.
    for url in [] if args.source_package else ['https://api.github.com/repos/microsoft/onnxruntime/git/ref/tags/v1.28.2',
                'https://raw.githubusercontent.com/microsoft/onnxruntime/v1.28.2/LICENSE',
                'https://raw.githubusercontent.com/microsoft/onnxruntime/v1.28.2/ThirdPartyNotices.txt']:
        try:
            with urllib.request.urlopen(url, timeout=20) as response:
                data = response.read(2 * 1024 * 1024)
                queries.append({'url': url, 'http_status': response.status, 'bytes': len(data),
                                'sha256': hashlib.sha256(data).hexdigest(), 'binary_binding_verified': False})
        except urllib.error.HTTPError as problem:
            queries.append({'url': url, 'http_status': problem.code})
        except (OSError, TimeoutError):
            queries.append({'url': url, 'http_status': None, 'state': 'NETWORK_UNAVAILABLE_NOT_LICENSE_VERDICT'})
    evidence['source_notice_queries'] = queries
    if args.verify_spm_dir:
        resolved = []
        # SPM may resolve unused static AND shared products from this package.
        # Inspect the exact binary target in Xcode's ProcessXCFramework command,
        # not all unrelated frameworks sharing the leaf name onnxruntime.
        target = args.verify_spm_dir / 'artifacts/onnxruntime-libs/OnnxruntimeIOS'
        for item in evidence['binaries']:
            binary = target / item['member']
            actual = digest(binary) if binary.is_file() else None
            if actual != item['sha256']:
                details = {'member': item['member'], 'expected_sha256': item['sha256'], 'actual_sha256': actual,
                           'target_exists': target.is_dir(), 'state': 'FAIL_RESOLVED_RUNTIME_INTEGRITY'}
                build = ROOT / 'build'; build.mkdir(exist_ok=True)
                (build / 's02b-runtime-verification-failed.json').write_text(json.dumps(details, indent=2) + '\n')
                print(json.dumps(details), flush=True)
                raise ValueError('Resolved Xcode runtime differs from pinned XCFramework')
            archs = subprocess.check_output(['lipo', '-archs', str(binary)], text=True).strip()
            resolved.append({'member': item['member'], 'actual_architectures': archs, 'sha256': item['sha256']})
        if len(resolved) != 2:
            raise ValueError('Both device and simulator slices must be inspected')
        evidence['resolved_xcode_slices'] = resolved
    integration_notice = (ROOT / 'tools/suxin/NOTICE.md').read_bytes()
    notice_text = integration_notice.decode('utf-8')
    if any(row['source_url'] not in notice_text for row in SOURCE_AVAILABILITY):
        raise ValueError('User-facing notice must retain the fixed Eigen source and patch URLs')
    (notices / 'Integration-NOTICE.md').write_bytes(integration_notice)
    evidence['integration_notice'] = {'bundle_file': 'Integration-NOTICE.md',
                                      'bytes': len(integration_notice),
                                      'sha256': hashlib.sha256(integration_notice).hexdigest()}
    # Source/patch bytes were fetched and checked during the release review.
    # They are acquisition links, not new runtime/bundle resource files.
    evidence['source_availability'] = SOURCE_AVAILABILITY
    text = json.dumps(evidence, indent=2, ensure_ascii=False) + '\n'
    (notices / 'runtime-provenance.json').write_text(text, encoding='utf-8', newline='\n')
    build = ROOT / 'build'; build.mkdir(exist_ok=True)
    (build / 's02b-runtime.json').write_text(text, encoding='utf-8', newline='\n')
    summary = {'included_notice_count': len(evidence['included_notices']), 'supplemental_notice_count': len(supplemental),
               'embedded_source_commit_prefix': SOURCE_COMMIT[:7], 'slices': len(evidence['available_libraries'])}
    if args.source_package:
        summary.update({'runtime_origin': 'SOURCE_BUILD', 'source_receipt_sha256': evidence['source_package']['receipt_sha256'],
                        'actual_architectures': [item['actual_architectures'] for item in evidence['binaries']]})
    else:
        summary.update({'runtime_archive_sha256': SHA, 'runtime_archive_bytes': archive.stat().st_size})
    print(json.dumps(summary))


if __name__ == '__main__':
    main()
