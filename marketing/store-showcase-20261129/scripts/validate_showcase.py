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
    all_rows = manifest['masters'] + manifest['upload_derivatives']
    groups = defaultdict(list); details = []
    for row in all_rows:
        path = Path(row['file']); assert sha(path) == row['sha256']
        with Image.open(path) as im:
            im.load()
            assert im.format == 'PNG' and im.mode == 'RGB'
            assert list(im.size) == row['pixels'] and 'transparency' not in im.info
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
              'native_ui_language': manifest['native_ui_language'], 'image_count': len(details),
              'negative_check': negative, 'groups': {f'{a}/{b}': len(v) for (a,b),v in groups.items()},
              'files': details}
    (out/'VALIDATION.json').write_text(json.dumps(report, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    # Portable review bundle: exact upload-size phone PNGs, native iPad posters,
    # two phone contact sheets and a small readme, not CI logs or private paths.
    packaged = [(Path(row['file']), f'iphone-medium/{row["locale"]}/{Path(row["file"]).name}')
                for row in manifest['upload_derivatives']]
    packaged += [(Path(row['file']), f'ipad-13/{row["locale"]}/{Path(row["file"]).name}')
                 for row in manifest['masters'] if row['device'] == 'ipad']
    for locale in ['zh-Hans', 'en']:
        p = out/f'CONTACT-iphone-{locale}.png'
        if p.exists(): packaged.append((p, f'previews/{p.name}'))
    readme = ('eBOOK bilingual promotional display cards - owner review draft.\n'
              'iphone-medium:1206x2622 RGB/sRGB; ipad-13:2064x2752 when included.\n'
              'Each language has6 individual PNGs, ordered01-06.\n'
              'English promotional text shows the actual current Chinese app UI.\n'
              'Not uploaded to App Store Connect; pending owner visual approval.\n').encode('utf-8')
    archive = out/'eBOOK-bilingual-store-preview.zip'
    with ZipFile(archive, 'w', ZIP_DEFLATED) as z:
        for path, name in sorted(packaged, key=lambda row: row[1]):
            info = ZipInfo(name, (2026, 11, 29, 0, 0, 0)); info.compress_type = ZIP_DEFLATED
            z.writestr(info, path.read_bytes())
        info = ZipInfo('README.txt', (2026, 11, 29, 0, 0, 0)); info.compress_type = ZIP_DEFLATED
        z.writestr(info, readme)
    with ZipFile(archive) as z:
        assert z.testzip() is None and len(z.namelist()) == len(packaged)+1
    print(f'PASS:{len(details)} PNGs; native-screen differences0; ZIP CRC PASS; {negative}')


if __name__ == '__main__':
    main()
