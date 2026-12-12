"""Verify English Release captures and retain the approved Chinese originals."""
from pathlib import Path
import argparse
import hashlib
import json
import shutil
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parents[1]
OLD = REPO/'marketing/store-showcase-20261129/captures'
SCENES = {'reader': '02-quiet-reading.png', 'library': '01-bookshelf.png',
          'speech': '03-suxin-rate.png', 'toc': '04-current-chapter.png',
          'typography': '05-reading-settings.png', 'modes': '06-shelf-modes.png'}


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def copy_verified(source, destination, expected):
    assert sha(source) == expected['sha256'] and source.stat().st_size == expected['bytes']
    with Image.open(source) as image:
        image.load(); assert image.format == 'PNG' and image.size == (1206, 2622)
        assert image.mode in ['RGB', 'RGBA']
        if image.mode == 'RGBA': assert image.getchannel('A').getextrema() == (255, 255)
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.exists(): assert sha(destination) == expected['sha256'], 'Never overwrite a different prior capture'
    else: shutil.copyfile(source, destination)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('artifact', type=Path)
    parser.add_argument('--reader-sha', required=True)
    args = parser.parse_args()
    manifests = list(args.artifact.rglob('CAPTURES.json')); assert len(manifests) == 1
    data = json.loads(manifests[0].read_text(encoding='utf-8'))
    provenance = list(args.artifact.rglob('PROVENANCE.json')); assert len(provenance) == 1
    proof = json.loads(provenance[0].read_text(encoding='utf-8'))
    assert data['reader_sha'] == proof['reader_sha'] == args.reader_sha
    assert data['tool_sha'] == proof['tool_sha']
    assert data['configuration'] == proof['configuration'] == 'Release'
    assert data['app_version'] == proof['app_version'] == '1.0'
    assert data['build'] == proof['build'] == '53.1'
    assert proof['ui_language'] == 'en'
    tested = json.loads((REPO/'reports/S02B/english-localization/ACTUAL_RESULTS.json').read_text(encoding='utf-8'))
    assert tested['app_source_sha'] == args.reader_sha and tested['candidate'] == '1.0(53.1)'
    assert tested['status'] == 'PASS_ACTUAL_FOCUSED_BILINGUAL_REGRESSION'
    assert data['shipping_sources_git_tree'] == tested['sources_git_tree']
    assert proof['source_fixture_manifest'] == json.loads((ROOT/'capture/fixtures/FIXTURES.json').read_text(encoding='utf-8'))
    assert proof['no_app_model_audio_artifacts'] is True
    assert data['device'] == 'iPhone 16 Pro' and data['ui_language'] == 'en'
    assert data['shipping_sources_unchanged'] is True and data['debug_compilation_conditions'] == []
    assert data['testability_enabled'] is True and data['speech_synthesis_started'] is False
    assert [data[k] for k in ['test_count', 'passed', 'failed', 'skipped']] == [1, 1, 0, 0]
    assert len(data['screenshots']) == 7
    captured = {}
    for row in data['screenshots']:
        assert Path(row['file']).name == row['file']
        dest = ROOT/'captures/en/iphone'/row['file']
        copy_verified(manifests[0].parent/row['file'], dest, row)
        captured[row['file']] = row
    assert set(SCENES.values()).issubset(captured)
    old = json.loads((OLD/'INPUTS.json').read_text(encoding='utf-8'))
    old_phone = old['devices']['iphone']
    zh_screens = {}
    for scene, relative in old_phone['screens'].items():
        dest = ROOT/'captures/zh-Hans/iphone'/Path(relative).name
        copy_verified(OLD/relative, dest, old_phone['verified_screens'][scene])
        zh_screens[scene] = dest.relative_to(ROOT/'captures').as_posix()
    source = {'configuration': 'Release', 'native_ui_language': 'per_locale',
              'requested_devices': ['iphone'], 'require_matching_ui_language': True,
              'reader_sha': data['reader_sha'], 'capture_tool_sha': data['tool_sha'],
              'run_url': 'https://github.com/Zhangsfish/eBOOK/actions/runs/'+str(proof['run_id']),
              'workflow_conclusion': 'success', 'evidence_scope': 'Actual English iPhone capture; unchanged earlier Chinese art',
              'source_versions': {'en': '1.0(53.1)', 'zh-Hans': '1.0(52.1)'},
              'app_store_upload': 'NOT_RUN'}
    config = {'screens': zh_screens, 'verified_screens': old_phone['verified_screens'],
              'ui_language': 'zh-Hans', 'reader_sha': old['source']['reader_sha'],
              'localizations': {'en': {
                  'screens': {k: 'en/iphone/'+v for k,v in SCENES.items()},
                  'verified_screens': {k: {s: captured[v][s] for s in ['sha256','bytes']} for k,v in SCENES.items()},
                  'ui_language': 'en', 'reader_sha': data['reader_sha']}}}
    for name, value in [('INPUTS.json', {'source': source, 'devices': {'iphone': config}}),
                        ('CAPTURE_PROVENANCE.json', {'english': {'capture': data, 'provenance': proof}, 'chinese': old['source']})]:
        (ROOT/'captures'/name).write_text(json.dumps(value, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    print('Actual English Release1/1 plus unchanged verified Chinese captures mapped; no native pixels edited.')


if __name__ == '__main__':
    main()
