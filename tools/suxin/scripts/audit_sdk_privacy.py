#!/usr/bin/env python3
"""Read a final App/IPA and pinned ORT as data; emit bounded, public-safe evidence.

No model extraction, networking, signing or mutation of the inspected product.
Exit 1: invalid input/package/resource contract. Exit 2: --strict-public blocked.
Default exit 0 records unresolved public requirements without blocking owner beta.
"""
from pathlib import Path, PurePosixPath
import argparse
import hashlib
import json
import plistlib
import re
import struct
import zipfile

ROOT = Path(__file__).resolve().parents[3]
MATERIALS = ROOT / 'tools/suxin/privacy'
ORT_SHA = '2c2299acbb461d26d4bac4bc85985d40e7c7177ed6072703ae0846d88b0b4599'
ABSEIL_SHA = 'f232217ae9edf2ab6a541a28eff50cfe05303c2b4756fff95cca72eccbc3b898'
ARM64 = 0x0100000C
MAX_BINARY = 256 * 1024 * 1024
API_SYMBOLS = {
    'FileTimestamp': {'_stat', '_fstat', '_lstat', '_fstatat', '_getattrlist',
                      '_getattrlistat', '_getattrlistbulk'},
    'DiskSpace': {'_statfs', '_fstatfs', '_statvfs', '_fstatvfs'},
    'SystemBootTime': {'_mach_absolute_time'},
}
API_SELECTORS = {
    'SystemBootTime': {'systemUptime'},
    'ActiveKeyboards': {'activeInputModes'},
    'UserDefaults': {'standardUserDefaults', 'initWithSuiteName:'},
}
CONTEXT_SYMBOLS = {'_sysctl', '_sysctlbyname', '_clock_gettime', '_getattrlist',
                   '_getattrlistat', '_getattrlistbulk'}


class ContractError(ValueError):
    pass


def require(condition, code):
    if not condition:
        raise ContractError(code)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def thin_arm64(data):
    require(0 < len(data) <= MAX_BINARY, 'BINARY_SIZE')
    if data[:4] == b'\xca\xfe\xba\xbe':
        require(len(data) >= 8, 'FAT_HEADER')
        count = struct.unpack_from('>I', data, 4)[0]
        require(0 < count <= 16 and 8 + count * 20 <= len(data), 'FAT_ARCHES')
        matches = []
        for index in range(count):
            cpu, _, offset, size, _ = struct.unpack_from('>IIIII', data, 8 + index * 20)
            require(offset + size <= len(data), 'FAT_BOUNDS')
            if cpu == ARM64:
                matches.append(data[offset:offset + size])
        require(len(matches) == 1, 'ONE_ARM64_SLICE_REQUIRED')
        return matches[0]
    return data


def macho(data):
    """Inspect LC_SYMTAB and selected ObjC selectors, including stripped binaries.

    The section digest excludes signatures and link-edit metadata. It binds an
    exported/re-signed IPA's code/data to the archive used with the private map.
    This is not an Apple signature verification or a complete call-graph audit.
    """
    data = thin_arm64(data)
    require(len(data) >= 32 and data[:4] == b'\xcf\xfa\xed\xfe', 'MACHO64_REQUIRED')
    _, cpu, _, filetype, ncmd, sizeofcmds, _, _ = struct.unpack_from('<8I', data)
    require(cpu == ARM64 and ncmd <= 4096 and 32 + sizeofcmds <= len(data), 'MACHO_HEADER')
    defined, undefined, selectors = set(), set(), set()
    sections, uuid, offset, table = [], None, 32, None
    for _ in range(ncmd):
        require(offset + 8 <= 32 + sizeofcmds, 'LOAD_COMMAND_HEADER')
        command, size = struct.unpack_from('<II', data, offset)
        require(size >= 8 and offset + size <= 32 + sizeofcmds, 'LOAD_COMMAND_BOUNDS')
        if command == 2:
            require(size >= 24, 'SYMTAB_COMMAND')
            table = struct.unpack_from('<IIII', data, offset + 8)
        elif command == 0x1B:
            require(size >= 24, 'UUID_COMMAND')
            uuid = data[offset + 8:offset + 24].hex()
        elif command == 0x19:
            require(size >= 72, 'SEGMENT_COMMAND')
            nsections = struct.unpack_from('<I', data, offset + 64)[0]
            require(72 + nsections * 80 <= size, 'SECTION_COUNT')
            for index in range(nsections):
                start = offset + 72 + index * 80
                name, segment, _, length, fileoff, _, _, _, flags, _, _, _ = struct.unpack_from('<16s16sQQ8I', data, start)
                name = name.rstrip(b'\0').decode('ascii', 'strict')
                segment = segment.rstrip(b'\0').decode('ascii', 'strict')
                if flags & 0xFF in {1, 0xC, 0x12}:  # zerofill sections have no file bytes
                    continue
                require(fileoff + length <= len(data), 'SECTION_BOUNDS')
                payload = data[fileoff:fileoff + length]
                sections.append((segment, name, payload))
                if name == '__objc_methname':
                    selectors.update(p.decode('ascii', 'ignore') for p in payload.split(b'\0'))
        offset += size
    if table:
        symoff, count, stroff, strsize = table
        require(count <= 5000000 and symoff + count * 16 <= len(data) and stroff + strsize <= len(data), 'SYMTAB_BOUNDS')
        for index in range(count):
            string_index, kind, _, _, _ = struct.unpack_from('<IBBHQ', data, symoff + index * 16)
            if not string_index or kind & 0xE0:
                continue
            require(string_index < strsize, 'SYMBOL_STRING_INDEX')
            end = data.find(b'\0', stroff + string_index, stroff + strsize)
            require(end >= 0, 'SYMBOL_STRING_END')
            symbol = data[stroff + string_index:end].decode('ascii', 'replace')
            (defined if kind & 0xE else undefined).add(symbol)
    fingerprint = hashlib.sha256()
    for segment, name, payload in sections:
        fingerprint.update(segment.encode() + b'\0' + name.encode() + b'\0')
        fingerprint.update(struct.pack('<Q', len(payload)))
        fingerprint.update(payload)
    return {'defined': defined, 'undefined': undefined, 'selectors': selectors,
            'uuid': uuid, 'filetype': filetype, 'code_sections_sha256': fingerprint.hexdigest()}


def static_objects(data):
    data = thin_arm64(data)
    require(data.startswith(b'!<arch>\n'), 'STATIC_ARCHIVE_REQUIRED')
    offset, objects = 8, []
    while offset + 60 <= len(data):
        header = data[offset:offset + 60]
        require(header[58:60] == b'`\n', 'AR_HEADER')
        size = int(header[48:58].decode().strip())
        require(size >= 0 and offset + 60 + size <= len(data), 'AR_BOUNDS')
        payload = data[offset + 60:offset + 60 + size]
        name = header[:16].decode().strip().rstrip('/')
        if name.startswith('#1/'):
            width = int(name[3:])
            require(width <= size, 'AR_NAME_BOUNDS')
            name, payload = payload[:width].rstrip(b'\0').decode(), payload[width:]
        if payload[:4] == b'\xcf\xfa\xed\xfe':
            objects.append((Path(name).name, macho(payload)))
        offset += 60 + size + size % 2
    require(objects, 'STATIC_OBJECTS_REQUIRED')
    return objects


def component_symbols(symbols):
    return {name: sorted(s for s in symbols if re.search(pattern, s, re.I))
            for name, pattern in {'Abseil': r'absl', 'Protobuf': r'protobuf'}.items()}


def probes(info):
    api = {}
    for category in API_SYMBOLS.keys() | API_SELECTORS.keys():
        matches = (info['undefined'] & API_SYMBOLS.get(category, set())) | (info['selectors'] & API_SELECTORS.get(category, set()))
        if matches:
            api[category] = sorted(matches)
    return {'category_probes': api, 'context_required_symbols': sorted(info['undefined'] & CONTEXT_SYMBOLS)}


def runtime_evidence(path):
    require(path.is_file() and path.stat().st_size <= MAX_BINARY, 'ORT_ARCHIVE_INPUT')
    with path.open('rb') as stream:
        require(hashlib.file_digest(stream, 'sha256').hexdigest() == ORT_SHA, 'ORT_ARCHIVE_HASH')
    with zipfile.ZipFile(path) as package:
        names = package.namelist()
        require(len(names) == len(set(names)), 'ORT_DUPLICATE_MEMBER')
        member = 'onnxruntime.xcframework/ios-arm64/onnxruntime.framework/onnxruntime'
        require(package.getinfo(member).file_size <= MAX_BINARY, 'ORT_BINARY_SIZE')
        data = package.read(member)
        objects = static_objects(data)
        symbols = set().union(*(info['defined'] for _, info in objects))
        result = {'archive_sha256': ORT_SHA, 'device_binary_sha256': sha(data),
                  'privacy_manifest_count': sum(n.endswith('/PrivacyInfo.xcprivacy') for n in names),
                  'signature_resource_count': sum('_CodeSignature/' in n for n in names),
                  'component_defined_symbol_counts': {key: len(value) for key, value in component_symbols(symbols).items()},
                  'object_members': [name for name, _ in objects],
                  'api_probes_by_object': {name: probes(info) for name, info in objects},
                  'source_rebuild_verified': False}
        return result


def app_data(app=None, ipa=None):
    """Return only executable/plist/manifests; never read or extract model/books."""
    if ipa:
        with zipfile.ZipFile(ipa) as package:
            names = [item.filename for item in package.infolist()]
            require(len(names) == len(set(names)), 'IPA_DUPLICATE_MEMBER')
            for name in names:
                path = PurePosixPath(name)
                require(not path.is_absolute() and '..' not in path.parts and '\\' not in name, 'IPA_UNSAFE_MEMBER')
            roots = {str(PurePosixPath(n).parent) for n in names if re.fullmatch(r'Payload/[^/]+\.app/Info\.plist', n)}
            require(len(roots) == 1, 'IPA_ONE_APP_REQUIRED')
            prefix = roots.pop() + '/'
            def read(relative, limit):
                item = package.getinfo(prefix + relative)
                require(item.file_size <= limit and (item.external_attr >> 16) & 0xF000 != 0xA000, 'IPA_MEMBER_BOUNDS_OR_SYMLINK')
                return package.read(item)
            info = plistlib.loads(read('Info.plist', 1024 * 1024))
            executable = info.get('CFBundleExecutable')
            require(isinstance(executable, str) and re.fullmatch(r'[A-Za-z0-9_.-]+', executable), 'APP_EXECUTABLE_NAME')
            manifests = {n[len(prefix):]: read(n[len(prefix):], 1024 * 1024)
                         for n in names if n.startswith(prefix) and n.endswith('/PrivacyInfo.xcprivacy')}
            return info, read(executable, MAX_BINARY), manifests
    require(app.is_dir() and not app.is_symlink(), 'APP_DIRECTORY')
    info_path = app / 'Info.plist'
    require(info_path.is_file() and not info_path.is_symlink() and info_path.stat().st_size <= 1024 * 1024, 'APP_INFO')
    info = plistlib.loads(info_path.read_bytes())
    executable = info.get('CFBundleExecutable')
    require(isinstance(executable, str) and re.fullmatch(r'[A-Za-z0-9_.-]+', executable), 'APP_EXECUTABLE_NAME')
    binary = app / executable
    require(binary.is_file() and not binary.is_symlink() and binary.stat().st_size <= MAX_BINARY, 'APP_EXECUTABLE')
    manifests = {}
    for path in app.rglob('PrivacyInfo.xcprivacy'):
        require(not path.is_symlink() and path.resolve().is_relative_to(app.resolve()) and path.stat().st_size <= 1024 * 1024, 'MANIFEST_PATH_OR_SIZE')
        manifests[path.relative_to(app).as_posix()] = path.read_bytes()
    return info, binary.read_bytes(), manifests


def manifest_evidence(files):
    result = []
    allowed = {'NSPrivacyTracking', 'NSPrivacyTrackingDomains', 'NSPrivacyCollectedDataTypes', 'NSPrivacyAccessedAPITypes'}
    for name, payload in sorted(files.items()):
        document = plistlib.loads(payload)
        require(isinstance(document, dict) and not document.keys() - allowed, 'MANIFEST_TOP_LEVEL_KEYS')
        require(type(document.get('NSPrivacyTracking')) is bool, 'MANIFEST_TRACKING_TYPE')
        for key in allowed - {'NSPrivacyTracking'}:
            require(isinstance(document.get(key, []), list), 'MANIFEST_ARRAY_TYPE')
        reasons = {}
        for entry in document.get('NSPrivacyAccessedAPITypes', []):
            require(isinstance(entry, dict) and set(entry) == {'NSPrivacyAccessedAPIType', 'NSPrivacyAccessedAPITypeReasons'}, 'MANIFEST_API_ENTRY')
            category, values = entry['NSPrivacyAccessedAPIType'], entry['NSPrivacyAccessedAPITypeReasons']
            require(isinstance(category, str) and isinstance(values, list) and values and all(isinstance(v, str) and re.fullmatch(r'[A-Z0-9]{4}\.\d+', v) for v in values), 'MANIFEST_API_REASON')
            require(category not in reasons, 'MANIFEST_DUPLICATE_CATEGORY')
            reasons[category] = values
        result.append({'path': name, 'sha256': sha(payload), 'tracking': document['NSPrivacyTracking'],
                       'collected_data_entry_count': len(document.get('NSPrivacyCollectedDataTypes', [])),
                       'accessed_api_reasons': reasons})
    require(any(row['path'] == 'PrivacyInfo.xcprivacy' for row in result), 'APP_MANIFEST_MISSING')
    supplemental = [row for row in result if row['path'] == 'AbseilPrivacy.bundle/PrivacyInfo.xcprivacy']
    require(len(supplemental) == 1 and supplemental[0]['sha256'] == ABSEIL_SHA, 'ABSEIL_UPSTREAM_MANIFEST_MISSING_OR_CHANGED')
    return result


def map_evidence(path, info, reference=None):
    if not path:
        return {'status': 'NOT_PROVIDED', 'active_component_symbol_counts': {}, 'ort_live': False}
    require(path.is_file() and path.stat().st_size <= 64 * 1024 * 1024, 'LINK_MAP_INPUT')
    payload = path.read_bytes()
    text = payload.decode('utf-8', 'replace')
    require('# Symbols:' in text and '# Object files:' in text and '# Dead Stripped Symbols:' in text, 'LINK_MAP_SECTIONS')
    active = text.split('# Symbols:', 1)[1].split('# Dead Stripped Symbols:', 1)[0]
    origins = dict(re.findall(r'(?m)^\[\s*(\d+)\]\s+(.+)$', text.split('# Symbols:', 1)[0]))
    live, ort_symbols = set(), set()
    for address, index, symbol in re.findall(r'(?m)^0x([0-9A-Fa-f]+)\s+0x[0-9A-Fa-f]+\s+\[\s*(\d+)\]\s+(\S+)\s*$', active):
        if int(address, 16) == 0:
            continue
        live.add(symbol)
        if re.search(r'onnxruntime\.framework/onnxruntime.*\([^)]*\.o\)', origins.get(index, '')):
            ort_symbols.add(symbol)
    if reference:
        old = json.loads(reference.read_text(encoding='utf-8'))
        require(old.get('schema_version') == 1 and old.get('link_map', {}).get('sha256') == sha(payload), 'REFERENCE_MAP_HASH')
        oldbinary = old.get('executable', {})
        require(oldbinary.get('uuid') == info['uuid'] and oldbinary.get('code_sections_sha256') == info['code_sections_sha256'], 'REFERENCE_CODE_MISMATCH')
        bound = 'REFERENCE_UUID_AND_CODE_SECTIONS_MATCH'
    else:
        # A caller may inspect a re-signed archive. A private map has no UUID;
        # avoid claiming a cryptographic binding to it based on a filename.
        bound = 'CALLER_SUPPLIED_ARCHIVE_MAP_NOT_INDEPENDENTLY_BOUND'
    return {'status': 'PARSED', 'sha256': sha(payload), 'binding': bound,
            'ort_live': '_OrtGetApiBase' in ort_symbols,
            'active_component_symbol_counts': {name: len(value) for name, value in component_symbols(live).items()},
            'active_ort_component_symbol_counts': {name: len(value) for name, value in component_symbols(ort_symbols).items()}}


def audit(args):
    runtime = runtime_evidence(args.runtime_archive)
    info, binary, files = app_data(args.app, args.ipa)
    require(info.get('CFBundleIdentifier') == 'com.zhangsfish.ebook', 'EXPECTED_EBOOK_APP')
    parsed = macho(binary)
    require(parsed['filetype'] == 2 and parsed['uuid'], 'APP_EXECUTABLE_UUID')
    manifests = manifest_evidence(files)
    linkmap = map_evidence(args.link_map, parsed, args.reference)
    require(not args.reference or args.link_map, 'REFERENCE_REQUIRES_MAP')
    counts = {name: len(values) for name, values in component_symbols(parsed['defined']).items()}
    components = {}
    for name in ['Abseil', 'Protobuf']:
        active = linkmap.get('active_ort_component_symbol_counts', {}).get(name, 0)
        components[name] = {'runtime_defined_symbols': runtime['component_defined_symbol_counts'][name],
                            'final_defined_symbols': counts[name], 'active_ort_map_symbols': active,
                            'final_presence': 'PROVEN_BY_SYMBOL_OR_ACTIVE_MAP' if counts[name] or active else 'UNKNOWN_STRIPPED_OR_NOT_PROVEN'}
    blockers = ['ORT_SUPPLIER_SIGNATURE_NOT_VERIFIED', 'PROTOBUF_EXACT_VERSION_MANIFEST_UNAVAILABLE',
                'ORT_OWN_REQUIRED_API_PURPOSES_NOT_VERIFIED', 'SDK_RESOURCE_BUNDLE_APPLE_RECOGNITION_NOT_VERIFIED']
    final_probes = probes(parsed)
    host_reasons = next(row['accessed_api_reasons'] for row in manifests if row['path'] == 'PrivacyInfo.xcprivacy')
    coverage = {category: {'declared_in_host_manifest': bool(host_reasons.get('NSPrivacyAccessedAPICategory' + category)),
                           'sdk_purpose_verified': False}
                for category in final_probes['category_probes']}
    if any(not row['declared_in_host_manifest'] for row in coverage.values()):
        blockers.append('FINAL_API_PROBE_CATEGORY_MISSING_FROM_HOST_MANIFEST')
    if not linkmap['ort_live']:
        blockers.append('ORT_FINAL_ACTIVE_LINK_NOT_PROVEN')
    if any(row['final_presence'].startswith('UNKNOWN') for row in components.values()):
        blockers.append('LISTED_SDK_FINAL_PRESENCE_INCOMPLETE')
    return {'schema_version': 1, 'scope': 'FINAL_BINARY_AND_SDK_MATERIALS_NOT_PUBLIC_COMPLIANCE_CLEARANCE',
            'input_kind': 'IPA' if args.ipa else 'APP', 'version': info.get('CFBundleShortVersionString'),
            'build': info.get('CFBundleVersion'), 'executable': {'sha256': sha(binary), 'uuid': parsed['uuid'],
            'code_sections_sha256': parsed['code_sections_sha256']}, 'runtime': runtime, 'components': components,
            'link_map': linkmap, 'final_api_probes': final_probes, 'api_category_coverage': coverage, 'manifests': manifests,
            'public_status': 'BLOCKED', 'public_blockers': blockers,
            'internal_phone_gate': 'EVIDENCE_RECORDED_PUBLIC_GAPS_DO_NOT_BLOCK_INTERNAL_PHONE',
            'limits': ['Symbol probes are not exhaustive call-graph, data-collection or required-reason-purpose validation.',
                       'Archive presence differs from final dead-stripped code; a map without reference is caller-associated.',
                       'App reasons are not copied to a supplier SDK; upstream Abseil empty API list covers Abseil only.',
                       'No Apple validation, upstream SDK signature or public compliance approval is inferred.']}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    product = parser.add_mutually_exclusive_group(required=True)
    product.add_argument('--app', type=Path)
    product.add_argument('--ipa', type=Path)
    parser.add_argument('--runtime-archive', type=Path, required=True)
    parser.add_argument('--link-map', type=Path)
    parser.add_argument('--reference', type=Path)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--strict-public', action='store_true')
    args = parser.parse_args()
    try:
        result = audit(args)
    except (ContractError, OSError, ValueError, struct.error, KeyError, zipfile.BadZipFile) as error:
        code = str(error) if isinstance(error, ContractError) else type(error).__name__
        print('EBOOK_SDK_PRIVACY_ERROR ' + json.dumps({'reason': code}, sort_keys=True))
        return 1
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2, sort_keys=True) + '\n', encoding='utf-8', newline='\n')
    print('EBOOK_SDK_PRIVACY ' + json.dumps({'build': result['build'], 'public_status': result['public_status'],
          'public_blockers': result['public_blockers'], 'manifest_count': len(result['manifests']),
          'components': result['components']}, sort_keys=True))
    return 2 if args.strict_public and result['public_status'] != 'CLEARED' else 0


if __name__ == '__main__':
    raise SystemExit(main())
