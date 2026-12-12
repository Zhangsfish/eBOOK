"""Map verified current English iPhone/iPad captures into the existing artwork.

This prepares local inputs only; it never rewrites native screenshot pixels or
uploads files. Old capture manifests and prior previews are left untouched.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess

from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
SCENES = {'reader': '02-quiet-reading.png', 'library': '01-bookshelf.png',
          'speech': '03-suxin-rate.png', 'toc': '04-current-chapter.png',
          'typography': '05-reading-settings.png', 'modes': '06-shelf-modes.png'}
DEVICES = {'iphone16pro': ('iphone', 'iPhone 16 Pro', (1206, 2622)),
           'ipad13m4': ('ipad', 'iPad Pro 13-inch (M4)', (2064, 2752))}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--artifact', type=Path, required=True)
    parser.add_argument('--reader-sha', required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--reuse-verified-phone', action='store_true',
                        help='Reuse separately attributed prior phone captures only when UI sources are unchanged')
    args = parser.parse_args()
    assert re.fullmatch(r'[0-9a-f]{40}', args.reader_sha)
    proof_paths = list(args.artifact.rglob('PROVENANCE.json'))
    assert len(proof_paths) == 1
    proof = json.loads(proof_paths[0].read_text(encoding='utf-8'))
    assert proof['reader_sha'] == args.reader_sha
    assert proof['configuration'] == 'Release' and proof['ui_language'] == 'en'
    assert proof['no_app_model_audio_artifacts'] is True
    requested = set(proof['requested_device_keys'])
    assert requested == set(DEVICES) or (args.reuse_verified_phone and requested == {'ipad13m4'})
    tree = subprocess.check_output(['git', '-C', str(ROOT), 'rev-parse',
                                    args.reader_sha + ':Sources'], text=True).strip()
    manifests = list(args.artifact.rglob('CAPTURES.json'))
    assert len(manifests) == len(requested)
    devices = {}
    for manifest in manifests:
        data = json.loads(manifest.read_text(encoding='utf-8'))
        device, expected_name, size = DEVICES[data['device_key']]
        assert data['device'] == expected_name and data['reader_sha'] == args.reader_sha
        assert data['tool_sha'] == proof['tool_sha'] and data['build'] == proof['build']
        assert data['configuration'] == 'Release' and data['ui_language'] == 'en'
        assert data['shipping_sources_git_tree'] == tree and data['shipping_sources_unchanged'] is True
        assert data['capture_is_unsigned_simulator_rebuild'] is True
        assert data['debug_compilation_conditions'] == [] and data['speech_synthesis_started'] is False
        assert [data[k] for k in ['test_count', 'passed', 'failed', 'skipped']] == [1, 1, 0, 0]
        records = {row['file']: row for row in data['screenshots']}
        assert len(records) == len(data['screenshots']) == 7
        for filename, row in records.items():
            assert Path(filename).name == filename
            path = manifest.parent / filename
            assert path.stat().st_size == row['bytes']
            assert hashlib.sha256(path.read_bytes()).hexdigest() == row['sha256']
            with Image.open(path) as im:
                im.load()
                assert im.format == 'PNG' and im.size == size
        assert set(SCENES.values()).issubset(records)
        assert device not in devices
        devices[device] = {'ui_language': 'en', 'reader_sha': args.reader_sha,
                          'screens': {scene: str((manifest.parent / filename).resolve())
                                      for scene, filename in SCENES.items()},
                          'verified_screens': {scene: {key: records[filename][key] for key in ['sha256', 'bytes']}
                                               for scene, filename in SCENES.items()}}
    source_versions = {device: {'reader_sha': args.reader_sha, 'capture': 'CURRENT_ACTUAL_RELEASE'}
                       for device in devices}
    if args.reuse_verified_phone and 'iphone' not in devices:
        old_root = ROOT / 'marketing/store-english-20261129/captures'
        old_inputs = json.loads((old_root / 'INPUTS.json').read_text(encoding='utf-8'))
        phone = old_inputs['devices']['iphone']['localizations']['en']
        old_proof = json.loads((old_root / 'CAPTURE_PROVENANCE.json').read_text(encoding='utf-8'))['english']
        old_capture = old_proof['capture']
        old_sha = phone['reader_sha']
        assert old_capture['reader_sha'] == old_sha
        assert [old_capture[k] for k in ['test_count', 'passed', 'failed', 'skipped']] == [1, 1, 0, 0]
        assert old_capture['ui_language'] == 'en' and old_capture['configuration'] == 'Release'
        changed = subprocess.check_output(['git', '-C', str(ROOT), 'diff', '--name-only',
                                          old_sha, args.reader_sha, '--', 'Sources'], text=True).splitlines()
        assert not set(changed) - {'Sources/eBOOK/PrivacyInfo.xcprivacy'}, 'Prior phone UI source differs'
        for scene, relative in phone['screens'].items():
            path = old_root / relative
            expected = phone['verified_screens'][scene]
            assert path.stat().st_size == expected['bytes']
            assert hashlib.sha256(path.read_bytes()).hexdigest() == expected['sha256']
        devices['iphone'] = {**phone, 'screens': {scene: str((old_root / relative).resolve())
                                               for scene, relative in phone['screens'].items()}}
        source_versions['iphone'] = {'reader_sha': old_sha, 'capture': 'REUSED_PRIOR_ACTUAL_RELEASE',
                                     'run_url': old_inputs['source']['run_url'],
                                     'sources_diff_to_candidate': changed,
                                     'limit': 'Prior genuine phone screenshots, not new candidate phone capture; UI source is unchanged'}
    result = {'source': {'configuration': 'Release', 'native_ui_language': 'en',
                        'require_matching_ui_language': True, 'reader_sha': args.reader_sha,
                        'capture_tool_sha': proof['tool_sha'],
                        'run_url': 'https://github.com/Zhangsfish/eBOOK/actions/runs/' + str(proof['run_id']),
                        'capture_candidate': '1.0(' + proof['build'] + ') unsigned simulator only',
                        'requested_devices': ['iphone', 'ipad'], 'source_versions': source_versions,
                        'app_store_upload': 'NOT_RUN'},
              'devices': devices}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n', encoding='utf-8', newline='\n')
    print('Verified actual English PNGs with per-device source attribution; six scenes per device. No upload or pixel edits.')


if __name__ == '__main__':
    main()
