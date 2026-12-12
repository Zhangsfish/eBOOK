"""Verify actual CI Release captures and copy safe, unedited native images."""
from pathlib import Path
import argparse
import hashlib
import json
import shutil
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
READER = '59e68cf42d7e0b42eb637e59cc6049281c24577d'
SOURCES_TREE = 'ec6fcef6f9466baf2bf3e25e92fc18bec3d6bb05'
MAPPING = {'reader': '02-quiet-reading.png', 'library': '01-bookshelf.png',
           'speech': '03-suxin-rate.png', 'toc': '04-current-chapter.png',
           'typography': '05-reading-settings.png', 'modes': '06-shelf-modes.png'}
EXPECTED = {'iPhone 16 Pro': ('iphone', (1206, 2622)),
            'iPad Pro 13-inch (M4)': ('ipad', (2064, 2752))}


def digest(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('artifact', type=Path)
    parser.add_argument('--output', type=Path, default=ROOT/'captures')
    parser.add_argument('--devices', nargs='+', choices=['iphone', 'ipad'], default=['iphone', 'ipad'])
    parser.add_argument('--run-metadata', type=Path,
                        help='Actual gh run JSON needed for a completed device in a later-failed workflow')
    args = parser.parse_args(); artifact = args.artifact.resolve(); out = args.output.resolve()
    manifests = list(artifact.rglob('CAPTURES.json'))
    selected = set(args.devices)
    manifests = [p for p in manifests if EXPECTED[json.loads(p.read_text(encoding='utf-8'))['device']][0] in selected]
    assert len(manifests) == len(selected), 'Need one actual successful capture manifest per selected device'
    provenance_files = list(artifact.rglob('PROVENANCE.json'))
    if len(provenance_files) == 1:
        provenance = json.loads(provenance_files[0].read_text(encoding='utf-8'))
    else:
        assert not provenance_files and args.run_metadata
        run = json.loads(args.run_metadata.read_text(encoding='utf-8'))
        assert run['status'] == 'completed' and run['conclusion'] == 'failure'
        failures = list(artifact.rglob('FAILURE.json')); assert len(failures) == 1
        failure = json.loads(failures[0].read_text(encoding='utf-8'))
        assert selected == {'iphone'} and failure['stage'] == 'ipad13m4-release-uitest'
        assert failure['reader_sha'] == READER and failure['configuration'] == 'Release'
        provenance = {'reader_sha': READER, 'configuration': 'Release', 'run_id': run['databaseId'],
                      'tool_sha': run['headSha'], 'workflow_conclusion': 'failure',
                      'evidence_scope': 'Completed iPhone capture method only; later iPad method failed',
                      'later_device_failure': failure}
    assert provenance['reader_sha'] == READER and provenance['configuration'] == 'Release'
    run_id = str(provenance['run_id']); assert run_id.isdigit()
    out.mkdir(parents=True, exist_ok=True)
    input_manifest = {'source': {'configuration': 'Release', 'reader_sha': READER,
        'sources_git_tree': SOURCES_TREE, 'native_ui_language': 'zh-Hans',
        'run_url': 'https://github.com/Zhangsfish/eBOOK/actions/runs/'+run_id,
        'capture_tool_sha': provenance['tool_sha'], 'testability_enabled_for_capture_test': True,
        'requested_devices': sorted(selected),
        'workflow_conclusion': provenance.get('workflow_conclusion', 'success'),
        'evidence_scope': provenance.get('evidence_scope', 'Both actual device methods passed'),
        'signed_binary_byte_equivalence': 'NOT_CLAIMED', 'app_store_upload': 'NOT_RUN'}, 'devices': {}}
    details = []
    for manifest_path in manifests:
        data = json.loads(manifest_path.read_text(encoding='utf-8'))
        assert data['device'] in EXPECTED
        device, pixels = EXPECTED[data['device']]
        assert device not in input_manifest['devices']
        assert data['configuration'] == 'Release' and data['ui_language'] == 'zh-Hans'
        assert data['reader_sha'] == READER and data['tool_sha'] == provenance['tool_sha']
        assert data['shipping_sources_git_tree'] == SOURCES_TREE and data['shipping_sources_unchanged'] is True
        assert [data[k] for k in ['test_count', 'passed', 'failed', 'skipped']] == [1, 1, 0, 0]
        assert data['debug_compilation_conditions'] == [] and data['speech_synthesis_started'] is False
        assert len(data['screenshots']) == 7
        images = {}; verified = {}
        for row in data['screenshots']:
            assert Path(row['file']).name == row['file']
            source = manifest_path.parent/row['file']
            assert digest(source) == row['sha256'] and source.stat().st_size == row['bytes']
            with Image.open(source) as im:
                im.load(); assert im.format == 'PNG' and im.size == pixels
                assert im.mode in ['RGB', 'RGBA']
                if im.mode == 'RGBA': assert im.getchannel('A').getextrema() == (255, 255)
            dest = out/device/row['file']; dest.parent.mkdir(parents=True, exist_ok=True)
            if dest.exists(): assert digest(dest) == digest(source), 'Do not overwrite different prior native captures'
            else: shutil.copyfile(source, dest)
            images[row['file']] = dest.relative_to(out).as_posix()
            verified[row['file']] = {'sha256': row['sha256'], 'bytes': row['bytes']}
        assert set(MAPPING.values()).issubset(images)
        input_manifest['devices'][device] = {
            'screens': {k: images[v] for k, v in MAPPING.items()},
            'verified_screens': {k: verified[v] for k, v in MAPPING.items()}}
        details.append(data)
    assert set(input_manifest['devices']) == selected
    (out/'INPUTS.json').write_text(json.dumps(input_manifest, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    (out/'CAPTURE_PROVENANCE.json').write_text(json.dumps({'source': provenance, 'devices': details}, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    print(f'Verified{len(selected)} successful Release device method(s); six core scenes each mapped without re-encoding.')


if __name__ == '__main__':
    main()
