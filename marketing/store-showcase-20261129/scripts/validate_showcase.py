"""Validate formats, layout, native screen pixels and upload derivatives."""
from pathlib import Path
from collections import defaultdict
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo
import argparse
import hashlib
import json
import numpy as np
from PIL import Image, ImageDraw


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def screen_difference(row, image):
    raw = Image.open(row['capture']).convert('RGB')
    x, y, w, h = row['screen_rect']
    expected = np.asarray(raw.resize((w, h), Image.Resampling.LANCZOS))
    actual = np.asarray(image.crop((x, y, x+w, y+h)))
    mask = Image.new('L', (w, h))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w, h), row['screen_radius'], fill=255)
    opaque = np.asarray(mask) == 255
    return int(np.any(expected != actual, axis=2)[opaque].sum())


def main():
    p = argparse.ArgumentParser()
    p.add_argument('output', type=Path)
    p.add_argument('--allow-draft', action='store_true')
    p.add_argument('--negative-check', action='store_true')
    args = p.parse_args(); out = args.output.resolve()
    manifest = json.loads((out/'RENDER_MANIFEST.json').read_text(encoding='utf-8'))
    source = manifest['capture_source']
    configuration = source.get('configuration', 'UNKNOWN')
    if not args.allow_draft:
        assert configuration == 'Release', 'Final candidate requires real Release captures'
        assert sha(manifest['capture_inputs_file']) == manifest['capture_inputs_sha256']
    expected_sizes = {'iphone': [1320, 2868], 'ipad': [2064, 2752], 'iphone-medium': [1206, 2622]}
    all_rows = manifest['masters'] + manifest['upload_derivatives']
    groups = defaultdict(list); details = []
    for row in all_rows:
        path = Path(row['file']); assert sha(path) == row['sha256']
        with Image.open(path) as im:
            im.load()
            assert im.format == 'PNG' and im.mode == 'RGB'
            assert list(im.size) == row['pixels'] and 'transparency' not in im.info
            assert row['pixels'] == expected_sizes[row['device']]
            assert hashlib.sha256(im.info['icc_profile']).hexdigest() == manifest['icc_sha256']
            if row['device'] == 'iphone-medium':
                assert sha(row['master']) == row['master_sha256']
                master = Image.open(row['master']).convert('RGB')
                core = master.resize((1206, 2620), Image.Resampling.LANCZOS)
                expected = Image.new('RGB', (1206, 2622)); expected.paste(core, (0, 1))
                expected.paste(core.crop((0, 0, 1206, 1)), (0, 0))
                expected.paste(core.crop((0, 2619, 1206, 2620)), (0, 2621))
                assert np.array_equal(np.asarray(im), np.asarray(expected))
                changed = None
            else:
                assert sha(row['capture']) == row['capture_sha256']
                if not args.allow_draft:
                    assert row['capture_sha256'] == row['verified_capture']['sha256']
                    assert Path(row['capture']).stat().st_size == row['verified_capture']['bytes']
                    if source.get('require_matching_ui_language'):
                        assert row['native_ui_language'] == row['locale'], 'Promotional/native UI languages differ'
                changed = screen_difference(row, im)
                assert changed == 0, ('Native screen was repainted', path, changed)
                for text in row['external_text_bounds']:
                    a, b, c, d = text['box']
                    assert 0 <= a <= c <= im.width and 0 <= b <= d <= im.height
                for pill in row['centered_pills']:
                    assert max(pill['center_error']) <= .5
                px, py, pw, ph = row['phone_rect']
                assert px >= 0 and py >= 0 and px+pw <= im.width and py+ph <= im.height
            details.append({'file': path.relative_to(out).as_posix(), 'pixels': row['pixels'],
                            'mode': 'RGB', 'icc': 'sRGB_PRESENT', 'sha256': sha(path),
                            'native_screen_changed_pixels': changed})
            groups[(row['device'], row['locale'])].append(row)
    if not args.allow_draft:
        selected = set(source.get('requested_devices', ['iphone', 'ipad']))
        assert selected and selected <= {'iphone', 'ipad'}
        required = selected | ({'iphone-medium'} if 'iphone' in selected else set())
        assert set(groups) == {(device, locale) for device in required for locale in ['en', 'zh-Hans']}
    for key, rows in groups.items():
        assert sorted(row['index'] for row in rows) == [1, 2, 3, 4, 5, 6], key
        if key[0] != 'iphone-medium':
            assert len({tuple(row['phone_rect']) for row in rows}) == 1
            freeze = json.loads((out/f'FREEZE-{key[1]}.json').read_text(encoding='utf-8'))
            for row in rows:
                assert freeze[Path(row['file']).relative_to(out).as_posix()] == sha(row['file'])
    for device in ['iphone', 'ipad']:
        en = groups.get((device, 'en')); zh = groups.get((device, 'zh-Hans'))
        if en and zh:
            for a, b in zip(en, zh):
                if a.get('native_ui_language', 'zh-Hans') == b.get('native_ui_language', 'zh-Hans'):
                    assert a['capture_sha256'] == b['capture_sha256']
                assert a['screen_rect'] == b['screen_rect']
    negative = 'NOT_RUN'
    if args.negative_check:
        row = manifest['masters'][0]
        changed = Image.open(row['file']).convert('RGB')
        x, y, w, h = row['screen_rect']; point = (x+w//2, y+h//2)
        old = changed.getpixel(point); changed.putpixel(point, ((old[0]+1) % 256, old[1], old[2]))
        assert screen_difference(row, changed) == 1
        negative = 'PASS_REJECTS_ONE_CHANGED_NATIVE_PIXEL_EVEN_WITH_NEW_FILE_HASH'
    report = {'status': 'PASS_FORMAT_LAYOUT_PIXEL_CHECKS', 'owner_visual_approval': 'PENDING',
              'app_store_upload': 'NOT_RUN', 'capture_configuration': configuration,
              'device_scope': source.get('requested_devices', ['iphone', 'ipad']),
              'capture_workflow_conclusion': source.get('workflow_conclusion', 'UNKNOWN'),
              'capture_evidence_scope': source.get('evidence_scope', 'UNKNOWN'),
              'native_ui_language': manifest['native_ui_language'], 'image_count': len(details),
              'negative_check': negative, 'groups': {f'{a}/{b}': len(v) for (a,b),v in groups.items()},
              'files': details}
    (out/'VALIDATION.json').write_text(json.dumps(report, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    # Portable review bundle: exact upload-size phone PNGs, native iPad posters,
    # contact sheets and an offline HTML preview, not CI logs or private paths.
    packaged = [(Path(row['file']), f'iphone-medium/{row["locale"]}/{Path(row["file"]).name}')
                for row in manifest['upload_derivatives']]
    packaged += [(Path(row['file']), f'ipad-13/{row["locale"]}/{Path(row["file"]).name}')
                 for row in manifest['masters'] if row['device'] == 'ipad']
    for device in ['iphone', 'ipad']:
        for locale in ['zh-Hans', 'en']:
            p = out/f'CONTACT-{device}-{locale}.png'
            if p.exists(): packaged.append((p, f'previews/{p.name}'))
    portable_html = (out/'preview.html').read_text(encoding='utf-8').replace(
        'masters/iphone/', 'iphone-medium/').replace('masters/ipad/', 'ipad-13/').encode('utf-8')
    readme = ('eBOOK bilingual promotional display cards - owner review draft.\n'
              'iphone-medium:1206x2622 RGB/sRGB; ipad-13:2064x2752 when included.\n'
              'Open preview.html after extracting the entire ZIP. No network required.\n'
              'Each language has6 individual PNGs per device, ordered01-06.\n' +
              ('Promotional and actual native UI languages match.\n' if source.get('require_matching_ui_language') else
               'English promotional text shows the actual current Chinese app UI.\n') +
              'Not uploaded to App Store Connect; pending owner visual approval.\n').encode('utf-8')
    archive = out/'eBOOK-bilingual-store-preview.zip'
    with ZipFile(archive, 'w', ZIP_DEFLATED) as z:
        for path, name in sorted(packaged, key=lambda row: row[1]):
            info = ZipInfo(name, (2026, 11, 29, 0, 0, 0)); info.compress_type = ZIP_DEFLATED
            z.writestr(info, path.read_bytes())
        info = ZipInfo('README.txt', (2026, 11, 29, 0, 0, 0)); info.compress_type = ZIP_DEFLATED
        z.writestr(info, readme)
        info = ZipInfo('preview.html', (2026, 11, 29, 0, 0, 0)); info.compress_type = ZIP_DEFLATED
        z.writestr(info, portable_html)
    with ZipFile(archive) as z:
        assert z.testzip() is None and len(z.namelist()) == len(packaged)+2
        from html.parser import HTMLParser
        class ImageLinks(HTMLParser):
            def handle_starttag(self, tag, attrs):
                if tag in ['a', 'img']:
                    links = dict(attrs)
                    assert links.get('href', links.get('src')) in z.namelist()
        ImageLinks().feed(z.read('preview.html').decode('utf-8'))
    print(f'PASS:{len(details)} PNGs; native-screen differences0; ZIP CRC PASS; {negative}')


if __name__ == '__main__':
    main()
