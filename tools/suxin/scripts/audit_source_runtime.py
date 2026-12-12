"""Inspect the source-built SDK and its active link in the candidate App."""
from pathlib import Path
import argparse
import json
import plistlib

from audit_sdk_privacy import (
    MAX_BINARY, app_data, component_symbols, manifest_evidence, map_evidence,
    macho, probes, require, sha, static_objects, MATERIALS,
)
from inspect_runtime import SOURCE_COMMIT


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    product = parser.add_mutually_exclusive_group(required=True)
    product.add_argument('--app', type=Path)
    product.add_argument('--ipa', type=Path)
    parser.add_argument('--source-package', type=Path, required=True)
    parser.add_argument('--link-map', type=Path, required=True)
    parser.add_argument('--reference', type=Path)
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
    receipt = json.loads((args.source_package / 'SOURCE_RUNTIME.json').read_text(encoding='utf-8'))
    require(receipt['source_sha'] == SOURCE_COMMIT and receipt['status'] == 'PASS_SOURCE_BUILD_AND_C_API_LINK',
            'EXPECTED_PINNED_SOURCE_RECEIPT')
    device_receipts = [item for item in receipt['slices'] if item['platform'] == 'iphoneos']
    require(len(device_receipts) == 1 and device_receipts[0]['binary_sha256'] == sha(archive),
            'DEVICE_BINARY_RECEIPT_MISMATCH')
    objects = static_objects(archive)
    all_symbols = set().union(*(item['defined'] for _, item in objects))
    require('_OrtGetApiBase' in all_symbols, 'SOURCE_C_API_NOT_DEFINED')

    require(not args.ipa or args.reference, 'SIGNED_IPA_REQUIRES_ARCHIVE_REFERENCE')
    info, binary, files = app_data(args.app, args.ipa)
    require(info.get('CFBundleIdentifier') == 'com.zhangsfish.ebook', 'EXPECTED_EBOOK_APP')
    parsed = macho(binary)
    require(parsed['filetype'] == 2 and parsed['uuid'], 'APP_EXECUTABLE_UUID')
    active_map = map_evidence(args.link_map, parsed, args.reference)
    require(active_map['ort_live'], 'SOURCE_RUNTIME_FINAL_LINK_NOT_PROVEN')
    require(all(active_map['active_ort_component_symbol_counts'][name] > 0 for name in ('Abseil', 'Protobuf')),
            'FINAL_LINKED_DEPENDENCIES_NOT_PROVEN')
    manifests = manifest_evidence(files)
    for name in ('ONNXRuntimePrivacy', 'ProtobufPrivacy'):
        path = f'{name}.bundle/PrivacyInfo.xcprivacy'
        expected = (MATERIALS / 'source' / path).read_bytes()
        require(files.get(path) == expected, 'SDK_MANIFEST_MISSING_OR_CHANGED_' + name)
    final_probes = probes(parsed)
    declared_categories = {category for row in manifests for category in row['accessed_api_reasons']}
    require(all('NSPrivacyAccessedAPICategory' + category in declared_categories
                for category in final_probes['category_probes']), 'FINAL_API_PROBE_CATEGORY_MISSING')
    runtime_imports = []
    for name, item in objects:
        relevant = probes(item)
        if any(relevant.values()):
            runtime_imports.append({'object': name, **relevant})
    evidence = {
        'schema_version': 1,
        'version': info.get('CFBundleShortVersionString'),
        'build': info.get('CFBundleVersion'),
        'source_revision': SOURCE_COMMIT,
        'source_runtime_archive_sha256': sha(archive),
        'executable': {'sha256': sha(binary), 'uuid': parsed['uuid'],
                       'code_sections_sha256': parsed['code_sections_sha256']},
        'app_bundle_manifests': manifests,
        'link_map': active_map,
        'sdk_defined_component_symbol_counts': {name: len(items) for name, items in component_symbols(all_symbols).items()},
        'sdk_api_probes_by_object': runtime_imports,
        'app_executable_api_probes': final_probes,
        'evidence_scope': 'SOURCE_BUILD_AND_BUNDLE_EVIDENCE_ONLY',
    }
    args.output.write_text(json.dumps(evidence, indent=2) + '\n', encoding='utf-8')
    print('SOURCE_RUNTIME_STATIC_LINK_VERIFIED', evidence['source_runtime_archive_sha256'])


if __name__ == '__main__':
    main()
