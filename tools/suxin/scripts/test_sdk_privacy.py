"""Portable parser/contract tests using synthetic bytes, never iOS build evidence."""
from pathlib import Path
import argparse
import importlib.util
import json
import plistlib
import struct
import tempfile
import unittest
import warnings
import zipfile

SPEC = importlib.util.spec_from_file_location('audit_sdk_privacy', Path(__file__).with_name('audit_sdk_privacy.py'))
audit = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(audit)


def fixture(defined=(), undefined=(), uuid=b'0' * 16):
    text, selectors = b'code-fixture', b'systemUptime\0standardUserDefaults\0'
    commands_size = 24 + 232 + 24
    text_offset = 32 + commands_size
    selector_offset = text_offset + len(text)
    symoff = selector_offset + len(selectors)
    strings, entries = b'\0', b''
    for names, kind in [(defined, 0xF), (undefined, 1)]:
        for name in names:
            entries += struct.pack('<IBBHQ', len(strings), kind, 1 if kind == 0xF else 0, 0, 0x1000 if kind == 0xF else 0)
            strings += name.encode() + b'\0'
    header = struct.pack('<8I', 0xFEEDFACF, audit.ARM64, 0, 2, 3, commands_size, 0, 0)
    uuidcmd = struct.pack('<II', 0x1B, 24) + uuid
    segment = struct.pack('<II16sQQQQIIII', 0x19, 232, b'__TEXT', 0, 4096, 0, 0, 7, 5, 2, 0)
    def section(name, offset, payload):
        return struct.pack('<16s16sQQ8I', name, b'__TEXT', 0, len(payload), offset, 0, 0, 0, 0, 0, 0, 0)
    segment += section(b'__text', text_offset, text) + section(b'__objc_methname', selector_offset, selectors)
    symcmd = struct.pack('<6I', 2, 24, symoff, len(entries) // 16, symoff + len(entries), len(strings))
    return header + uuidcmd + segment + symcmd + text + selectors + entries + strings


def map_text():
    return ('# Object files:\n[ 1] /private/path/onnxruntime.framework/onnxruntime(prelinked_objects.o)\n'
            '# Symbols:\n0x00001000 0x20 [ 1] _OrtGetApiBase\n'
            '0x00001020 0x20 [ 1] __ZN4absl3OneEv\n'
            '# Dead Stripped Symbols:\n0x00002000 0x20 [ 1] __ZN6google8protobuf4GoneEv\n')


class SDKPrivacyContracts(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name)

    def manifests(self):
        document = {'NSPrivacyTracking': False, 'NSPrivacyTrackingDomains': [],
                    'NSPrivacyCollectedDataTypes': [], 'NSPrivacyAccessedAPITypes': []}
        return {'PrivacyInfo.xcprivacy': plistlib.dumps(document),
                'AbseilPrivacy.bundle/PrivacyInfo.xcprivacy': (audit.MATERIALS / 'AbseilPrivacy.bundle/PrivacyInfo.xcprivacy').read_bytes()}

    def test_real_upstream_manifest_hash_and_empty_statement(self):
        result = audit.manifest_evidence(self.manifests())
        row = next(r for r in result if r['path'].startswith('Abseil'))
        self.assertEqual(row['sha256'], audit.ABSEIL_SHA)
        self.assertEqual(row['accessed_api_reasons'], {})

    def test_missing_sdk_manifest_rejected(self):
        with self.assertRaisesRegex(audit.ContractError, 'ABSEIL_UPSTREAM'):
            audit.manifest_evidence({'PrivacyInfo.xcprivacy': self.manifests()['PrivacyInfo.xcprivacy']})

    def test_changed_sdk_statement_rejected(self):
        files = self.manifests()
        files['AbseilPrivacy.bundle/PrivacyInfo.xcprivacy'] += b'\n'
        with self.assertRaisesRegex(audit.ContractError, 'ABSEIL_UPSTREAM'):
            audit.manifest_evidence(files)

    def test_invalid_privacy_type_rejected(self):
        files = self.manifests()
        files['PrivacyInfo.xcprivacy'] = plistlib.dumps({'NSPrivacyTracking': 'false'})
        with self.assertRaisesRegex(audit.ContractError, 'TRACKING_TYPE'):
            audit.manifest_evidence(files)

    def test_defined_components_and_undefined_apis_distinguished(self):
        parsed = audit.macho(fixture(['__ZN4absl3OneEv', '__ZN6google8protobuf3OneEv'], ['_stat']))
        self.assertEqual(len(audit.component_symbols(parsed['defined'])['Abseil']), 1)
        self.assertEqual(audit.probes(parsed)['category_probes']['FileTimestamp'], ['_stat'])
        self.assertNotIn('_stat', parsed['defined'])

    def test_objc_uptime_detected_without_swift_symbol(self):
        self.assertEqual(audit.probes(audit.macho(fixture()))['category_probes']['SystemBootTime'], ['systemUptime'])

    def test_context_sysctl_not_invented_as_boot_time(self):
        parsed = audit.macho(fixture(undefined=['_sysctl']))
        self.assertEqual(audit.probes(parsed)['context_required_symbols'], ['_sysctl'])
        self.assertNotIn('_sysctl', audit.probes(parsed)['category_probes']['SystemBootTime'])

    def test_truncated_macho_rejected(self):
        with self.assertRaises(audit.ContractError):
            audit.macho(fixture()[:60])

    def test_fat_bounds_rejected(self):
        with self.assertRaisesRegex(audit.ContractError, 'FAT_BOUNDS'):
            audit.thin_arm64(struct.pack('>7I', 0xCAFEBABE, 1, audit.ARM64, 0, 1000, 2000, 0))

    def test_signature_only_suffix_preserves_section_digest(self):
        before = audit.macho(fixture())
        after = audit.macho(fixture() + b'fixture-signature')
        self.assertEqual(before['code_sections_sha256'], after['code_sections_sha256'])

    def test_changed_code_changes_section_digest(self):
        before = fixture()
        after = before.replace(b'code-fixture', b'code-changed')
        self.assertNotEqual(audit.macho(before)['code_sections_sha256'], audit.macho(after)['code_sections_sha256'])

    def test_map_excludes_dead_stripped_sdk(self):
        path = self.base / 'fixture.map'
        path.write_text(map_text(), encoding='utf-8')
        result = audit.map_evidence(path, audit.macho(fixture()))
        self.assertTrue(result['ort_live'])
        self.assertEqual(result['active_ort_component_symbol_counts'], {'Abseil': 1, 'Protobuf': 0})
        self.assertNotIn('/private/path', json.dumps(result))

    def test_map_reference_rejects_unrelated_binary(self):
        path = self.base / 'fixture.map'
        path.write_text(map_text(), encoding='utf-8')
        reference = self.base / 'reference.json'
        reference.write_text(json.dumps({'schema_version': 1, 'link_map': {'sha256': audit.sha(path.read_bytes())}, 'executable': {'uuid': 'unrelated', 'code_sections_sha256': 'wrong'}}))
        with self.assertRaisesRegex(audit.ContractError, 'REFERENCE_CODE_MISMATCH'):
            audit.map_evidence(path, audit.macho(fixture()), reference)

    def test_map_reference_accepts_same_uuid_and_sections(self):
        path = self.base / 'fixture.map'
        path.write_text(map_text(), encoding='utf-8')
        parsed = audit.macho(fixture())
        reference = self.base / 'reference.json'
        reference.write_text(json.dumps({'schema_version': 1, 'link_map': {'sha256': audit.sha(path.read_bytes())}, 'executable': {key: parsed[key] for key in ['uuid', 'code_sections_sha256']}}))
        self.assertEqual(audit.map_evidence(path, parsed, reference)['binding'], 'REFERENCE_UUID_AND_CODE_SECTIONS_MATCH')

    def test_wrong_runtime_archive_hash_rejected(self):
        path = self.base / 'wrong.zip'
        path.write_bytes(b'not the pinned binary')
        with self.assertRaisesRegex(audit.ContractError, 'ORT_ARCHIVE_HASH'):
            audit.runtime_evidence(path)

    def test_ipa_traversal_rejected_without_extracting(self):
        path = self.base / 'unsafe.ipa'
        with zipfile.ZipFile(path, 'w') as archive:
            archive.writestr('../escape', 'no extraction')
        with self.assertRaisesRegex(audit.ContractError, 'IPA_UNSAFE'):
            audit.app_data(ipa=path)

    def test_duplicate_ipa_member_rejected(self):
        path = self.base / 'duplicate.ipa'
        with zipfile.ZipFile(path, 'w') as archive, warnings.catch_warnings():
            warnings.simplefilter('ignore', UserWarning)
            archive.writestr('a', 'first')
            archive.writestr('a', 'second')
        with self.assertRaisesRegex(audit.ContractError, 'IPA_DUPLICATE'):
            audit.app_data(ipa=path)

    def test_ipa_reads_only_declared_files_not_models(self):
        path = self.base / 'synthetic.ipa'
        info = {'CFBundleExecutable': 'eBOOK', 'CFBundleIdentifier': 'com.zhangsfish.ebook'}
        with zipfile.ZipFile(path, 'w') as archive:
            archive.writestr('Payload/eBOOK.app/Info.plist', plistlib.dumps(info))
            archive.writestr('Payload/eBOOK.app/eBOOK', fixture())
            for name, value in self.manifests().items():
                archive.writestr('Payload/eBOOK.app/' + name, value)
            archive.writestr('Payload/eBOOK.app/Suxin/model.onnx', b'not-real-model-do-not-read')
        _, _, manifests = audit.app_data(ipa=path)
        self.assertEqual(len(manifests), 2)
        self.assertEqual(list(self.base.iterdir()), [path])


if __name__ == '__main__':
    unittest.main()
