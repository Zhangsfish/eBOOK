"""Inspect the source-built SDK and its active link in the candidate App."""
from pathlib import Path
import argparse
import json
import plistlib

from audit_sdk_privacy import (
    MAX_BINARY, app_data, component_symbols, manifest_evidence, map_evidence,
    macho, probes, require, sha, static_objects,
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--app', type=Path, required=True)
    parser.add_argument('--source-package', type=Path, required=True)
    parser.add_argument('--link-map', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()

    framework = args.source_package / 'onnxruntime.xcframework'
    libraries = plistlib.loads((framework / 'Info.plist').read_bytes())['AvailableLibraries']
    device = [item for item in libraries if item.get('SupportedPlatform') == 'ios'
              and not item.get('SupportedPlatformVariant')]
    require(len(device) == 1 and device[0]['SupportedArchitectures'] == ['arm64'], 'EXPECTED_DEVICE_SLICE')
    slice_path = framework / device[0]['LibraryIdentifier'] / device[0]['LibraryPath'] / 'onnxruntime'
    require(slice_path.is_file() and slice_path.stat().st_size <= MAX_BINARY, 'SOURCE_DEVICE_BINARY')
    archive = slice_path.read_bytes()
    objects = static_objects(archive)
    all_symbols = set().union(*(item['defined'] for _, item in objects))
    require('_OrtGetApiBase' in all_symbols, 'SOURCE_C_API_NOT_DEFINED')

    info, binary, files = app_data(args.app)
    require(info.get('CFBundleIdentifier') == 'com.zhangsfish.ebook', 'EXPECTED_EBOOK_APP')
    parsed = macho(binary)
    active_map = map_evidence(args.link_map, parsed)
    require(active_map['ort_live'], 'SOURCE_RUNTIME_FINAL_LINK_NOT_PROVEN')
    runtime_imports = []
    for name, item in objects:
        relevant = probes(item)
        if any(relevant.values()):
            runtime_imports.append({'object': name, **relevant})
    evidence = {
        'source_revision': '33ca9628233dc8f002435e868d4c2e9f82766ca1',
        'source_runtime_archive_sha256': sha(archive),
        'app_executable_sha256': sha(binary),
        'app_bundle_manifests': manifest_evidence(files),
        'linked_runtime': active_map,
        'sdk_defined_component_symbol_counts': {name: len(items) for name, items in component_symbols(all_symbols).items()},
        'sdk_api_probes_by_object': runtime_imports,
        'app_executable_api_probes': probes(parsed),
        'evidence_scope': 'SOURCE_BUILD_AND_BUNDLE_EVIDENCE_ONLY',
    }
    args.output.write_text(json.dumps(evidence, indent=2) + '\n', encoding='utf-8')
    print('SOURCE_RUNTIME_STATIC_LINK_VERIFIED', evidence['source_runtime_archive_sha256'])


if __name__ == '__main__':
    main()
