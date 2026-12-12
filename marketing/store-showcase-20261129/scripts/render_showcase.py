"""Compose authentic native captures with an editable bilingual poster system.

The app screen is placed last and is never repainted. This is an asset tool,
not part of the iOS app. Uses the existing Pillow/NumPy Windows environment.
"""
from pathlib import Path
from functools import lru_cache
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo
import argparse
import hashlib
import html
import json
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parents[1]
FONT_DIR = Path('C:/Windows/Fonts')
ICC_FILE = Path('C:/Windows/System32/spool/drivers/color/sRGB Color Space Profile.icm')
INK, ACCENT, MUTED = '#213D38', '#39766B', '#687B75'
MINT, PAPER, RIBBON = '#E3EEE7', '#F5EEDD', '#B47B57'
SCENES = ['reader', 'library', 'speech', 'toc', 'typography', 'modes']
PROFILES = {
    'iphone': {'size': [1320, 2868], 'phone_width': 840, 'phone_y': 1016,
               'border': 14, 'radius': 83, 'heading': 84, 'line': 126,
               'origin': [108, 218], 'subtitle': [108, 510], 'subtitle_size': 39,
               'brand': [108, 92, 62], 'brand_text': [192, 103, 30]},
    'ipad': {'size': [2064, 2752], 'phone_width': 1428, 'phone_y': 800,
             'border': 18, 'radius': 43, 'heading': 108, 'line': 140,
             'origin': [132, 184], 'subtitle': [132, 510], 'subtitle_size': 46,
             'brand': [132, 72, 76], 'brand_text': [234, 89, 38]},
}


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


@lru_cache(maxsize=64)
def font(locale, size, bold=False):
    name = ('msyhbd.ttc' if bold else 'msyh.ttc') if locale == 'zh-Hans' else (
        'segoeuib.ttf' if bold else 'segoeui.ttf')
    return ImageFont.truetype(str(FONT_DIR / name), size)


class Canvas:
    def __init__(self, size, locale, base):
        self.im = base.copy()
        self.locale = locale
        self.size = size
        self.bounds = []
        self.pills = []

    def text(self, xy, value, size=32, color=INK, bold=False):
        d = ImageDraw.Draw(self.im)
        box = d.textbbox(xy, value, font=font(self.locale, size, bold))
        assert 0 <= box[0] <= box[2] <= self.size[0], (value, box)
        assert 0 <= box[1] <= box[3] <= self.size[1], (value, box)
        self.bounds.append({'text': value, 'box': list(box), 'size': size})
        d.text(xy, value, font=font(self.locale, size, bold), fill=color)

    def centered(self, box, value, size=32, color=INK, bold=False):
        d = ImageDraw.Draw(self.im)
        gl, gt, gr, gb = d.textbbox((0, 0), value, font=font(self.locale, size, bold))
        x = round((box[0] + box[2] - gl - gr) / 2)
        y = round((box[1] + box[3] - gt - gb) / 2)
        self.text((x, y), value, size, color, bold)
        actual = self.bounds[-1]['box']
        return {'text': value, 'box': list(box), 'glyph_box': actual,
                'center_error': [abs((actual[0]+actual[2]-box[0]-box[2])/2),
                                 abs((actual[1]+actual[3]-box[1]-box[3])/2)]}

    def panel(self, box, radius=26, color='white', shadow=22):
        layer = Image.new('RGBA', self.size)
        ImageDraw.Draw(layer).rounded_rectangle(
            (box[0], box[1]+12, box[2], box[3]+12), radius, fill=(31, 58, 48, shadow))
        self.im.alpha_composite(layer.filter(ImageFilter.GaussianBlur(20)))
        ImageDraw.Draw(self.im).rounded_rectangle(box, radius, fill=color)

    def pill(self, box, value, size=33, color=ACCENT, fill='white'):
        self.panel(box, 22, fill, 13)
        info = self.centered(box, value, size, color, True)
        assert max(info['center_error']) <= .5
        assert info['glyph_box'][0] - box[0] >= 30
        assert box[2] - info['glyph_box'][2] >= 30
        self.pills.append(info)


@lru_cache(maxsize=2)
def background(width, height):
    yy, xx = np.mgrid[0:height, 0:width]
    arr = np.zeros((height, width, 3), dtype=np.float32) + [250, 251, 248]
    for cx, cy, sigma, tint, strength in [
        (-width*.1, height*.55, width*.52, [207, 229, 219], .65),
        (width*1.04, height*.54, width*.56, [242, 229, 205], .60),
    ]:
        alpha = np.exp(-((xx-cx)**2 + (yy-cy)**2)/(2*sigma*sigma)) * strength
        arr = arr*(1-alpha[:, :, None]) + np.array(tint)*alpha[:, :, None]
    return Image.fromarray(np.uint8(np.clip(arr, 0, 255)), 'RGB').convert('RGBA')


def arrow(d, start, end, color=ACCENT, width=7, tip=17):
    d.line([start, end], fill=color, width=width)
    angle = math.atan2(end[1]-start[1], end[0]-start[0])
    a = (end[0]-tip*math.cos(angle-.6), end[1]-tip*math.sin(angle-.6))
    b = (end[0]-tip*math.cos(angle+.6), end[1]-tip*math.sin(angle+.6))
    d.line([a, end, b], fill=color, width=width, joint='curve')


def book(c, box, title, color, ribbon=False):
    c.panel(box, 25, color)
    d = ImageDraw.Draw(c.im)
    d.line((box[0]+24, box[1]+10, box[0]+24, box[3]-10), fill='#B8CCC0', width=3)
    if ribbon:
        x = box[2]-57
        d.polygon([(x, box[1]), (x+24, box[1]), (x+24, box[1]+63),
                   (x+12, box[1]+51), (x, box[1]+63)], fill=RIBBON)
    ink = PAPER if color == ACCENT else INK
    c.centered((box[0]+40, box[1]+46, box[2]-25, box[3]-38), title, 39, ink, True)


def art(c, index, tablet=False):
    zh = c.locale == 'zh-Hans'
    if tablet:
        labels = [
            ['EPUB', 'TXT', '一段安静的阅读'] if zh else ['EPUB', 'TXT', 'Time to read'],
            ['选择文件', '导入书架', '接着读'] if zh else ['Choose a file', 'Add to library', 'Keep reading'],
            ['苏心', '中文朗读', '语速可调'] if zh else ['Suxin', 'Chinese voice', 'Your pace'],
            ['章节目录', '当前章节', '阅读进度'] if zh else ['Chapters', 'Current place', 'Reading progress'],
            ['字号', '行距', '阅读主题'] if zh else ['Text size', 'Line spacing', 'Themes'],
            ['上下滚动', '左右翻页', '轻点两侧'] if zh else ['Scroll', 'Swipe pages', 'Tap the sides'],
        ][index-1]
        x = 132
        for label in labels:
            width = math.ceil(ImageDraw.Draw(c.im).textlength(label, font=font(c.locale, 36, True)))+92
            c.pill((x, 652, x+width, 738), label, 36)
            x += width+34
        return
    d = ImageDraw.Draw(c.im)
    if index == 1:
        book(c, (257, 711, 503, 934), '雨停后的\n书店' if zh else 'Rain\nBookshop', MINT)
        book(c, (537, 654, 783, 923), '灯塔边\n的来信' if zh else 'Sea\nletters', ACCENT, True)
        book(c, (817, 711, 1063, 934), '山间\n慢车' if zh else 'Hillside\ntrain', PAPER)
    elif index == 2:
        for x, label, col in [(252, 'EPUB', ACCENT), (575, 'TXT', RIBBON)]:
            c.panel((x, 670, x+240, 911), 26)
            dd = ImageDraw.Draw(c.im)
            dd.rounded_rectangle((x+55, 697, x+185, 832), 9, fill='#F0F5F0')
            for yy, ww in [(729, 74), (751, 74), (773, 51)]:
                dd.rounded_rectangle((x+79, yy, x+79+ww, yy+6), 3, fill=col)
            c.centered((x+30, 840, x+210, 895), label, 33, col, True)
        dd = ImageDraw.Draw(c.im)
        arrow(dd, (852, 791), (965, 791))
        dd.rounded_rectangle((1000, 727, 1091, 855), 13, fill=ACCENT)
        dd.line((1018, 746, 1018, 836), fill='#BFD8CB', width=3)
    elif index == 3:
        c.panel((211, 685, 1109, 915), 34)
        dd = ImageDraw.Draw(c.im)
        for i, amplitude in enumerate([12, 24, 48, 30, 61, 82, 42, 65, 30, 54, 24, 12]):
            x = 274+i*26
            dd.rounded_rectangle((x, 800-amplitude, x+9, 800+amplitude), 5, fill=ACCENT)
        c.text((662, 727), '苏心' if zh else 'Suxin', 49, ACCENT, True)
        c.text((664, 808), '中文朗读 · 语速可调' if zh else 'Chinese, at your pace', 30, MUTED)
    elif index == 4:
        c.panel((243, 656, 1077, 934), 28)
        dd = ImageDraw.Draw(c.im)
        dd.line((294, 704, 294, 884), fill='#CBDDD2', width=4)
        labels = ['01', '02', '03']
        values = ['雨后的来信', '灯塔里的茶', '沿着旧地图'] if zh else ['After the rain', 'Tea by the lighthouse', 'Along an old map']
        for j, value in enumerate(values):
            y = 680+j*82
            if j == 2:
                dd.rounded_rectangle((271, y-1, 1048, y+67), 18, fill='#EAF2EC')
            dd.ellipse((286, y+22, 302, y+38), fill=ACCENT if j == 2 else '#CADBCF')
            c.text((330, y+8), labels[j], 32, ACCENT, True)
            c.text((421, y+6), value, 34, INK, j == 2)
    elif index == 5:
        for x, label in [(212, '字号' if zh else 'Text size'), (530, '行距' if zh else 'Spacing')]:
            c.panel((x, 687, x+275, 908), 25)
            if x == 212:
                c.centered((x+26, 706, x+249, 808), 'Aa', 63, ACCENT)
            else:
                dd = ImageDraw.Draw(c.im)
                for y in [728, 759, 790]:
                    dd.rounded_rectangle((x+64, y, x+212, y+6), 3, fill=ACCENT)
            c.centered((x+25, 820, x+250, 885), label, 31, MUTED)
        c.panel((848, 687, 1123, 908), 25)
        dd = ImageDraw.Draw(c.im)
        for x, col in [(902, '#FFFFFF'), (985, PAPER), (1068, '#222B29')]:
            dd.ellipse((x-24, 738, x+24, 786), fill=col, outline='#C4D0C9', width=2)
        c.centered((873, 820, 1098, 885), '主题' if zh else 'Themes', 31, MUTED)
    elif index == 6:
        for x, label, horizontal in [(208, '上下滚动' if zh else 'Scroll', False),
                                      (708, '左右翻页' if zh else 'Turn pages', True)]:
            c.panel((x, 674, x+404, 923), 28)
            dd = ImageDraw.Draw(c.im)
            if horizontal:
                arrow(dd, (x+222, 767), (x+122, 767), width=6)
                arrow(dd, (x+222, 767), (x+322, 767), width=6)
            else:
                arrow(dd, (x+202, 767), (x+202, 714), width=6)
                arrow(dd, (x+202, 767), (x+202, 820), width=6)
            c.centered((x+32, 840, x+372, 904), label, 33, ACCENT, True)


def render(frame, locale, device, raw_path, destination, icc):
    p = PROFILES[device]
    width, height = p['size']
    c = Canvas((width, height), locale, background(width, height))
    icon = Image.open(REPO/'Sources/eBOOK/Assets.xcassets/AppIcon.appiconset/AppIcon.png').convert('RGBA')
    ix, iy, iw = p['brand']
    icon = icon.resize((iw, iw), Image.Resampling.LANCZOS)
    mask = Image.new('L', (iw, iw)); ImageDraw.Draw(mask).rounded_rectangle((0, 0, iw, iw), iw//4, fill=255)
    icon.putalpha(mask); c.im.alpha_composite(icon, (ix, iy))
    bx, by, bs = p['brand_text']; c.text((bx, by), 'eBOOK', bs, MUTED, True)
    copy = frame['copy'][locale]
    hx, hy = p['origin']
    for n, line in enumerate(copy['headline_lines']):
        c.text((hx, hy+n*p['line']), line, p['heading'], INK if n == 0 else ACCENT, True)
    c.text(p['subtitle'], copy['subtitle'], p['subtitle_size'], MUTED)
    art(c, frame['index'], device == 'ipad')
    raw = Image.open(raw_path).convert('RGB')
    pw, py, border = p['phone_width'], p['phone_y'], p['border']
    sw = pw-2*border; sh = round(sw*raw.height/raw.width)
    ph, px = sh+2*border, (width-pw)//2
    assert py+ph <= height, (device, raw.size, py+ph, height)
    c.panel((px, py, px+pw, py+ph), p['radius']+border, '#252B2A', 50)
    screen = raw.resize((sw, sh), Image.Resampling.LANCZOS).convert('RGBA')
    screen_mask = Image.new('L', screen.size)
    ImageDraw.Draw(screen_mask).rounded_rectangle((0, 0, sw, sh), p['radius'], fill=255)
    screen.putalpha(screen_mask)
    # All decorative art and shadows are already done. Nothing paints over UI.
    c.im.alpha_composite(screen, (px+border, py+border))
    destination.parent.mkdir(parents=True, exist_ok=True)
    c.im.convert('RGB').save(destination, icc_profile=icc, optimize=True)
    return {'file': destination.as_posix(), 'locale': locale, 'device': device,
            'index': frame['index'], 'headline': copy['headline_lines'], 'subtitle': copy['subtitle'],
            'capture': str(Path(raw_path).resolve()), 'capture_sha256': digest(raw_path),
            'source_pixels': list(raw.size), 'pixels': [width, height],
            'phone_rect': [px, py, pw, ph], 'screen_rect': [px+border, py+border, sw, sh],
            'screen_radius': p['radius'], 'screen_transform': 'uniform LANCZOS resize and rounded mask only',
            'external_text_bounds': c.bounds, 'centered_pills': c.pills,
            'sha256': digest(destination)}


def contact(rows, output, icc):
    w = 360; h = 782 if rows[0]['device'] == 'iphone' else 480
    sheet = Image.new('RGB', (3*w, 2*h), '#FAFBF8')
    for i, row in enumerate(rows):
        im = Image.open(row['file']).resize((w, h), Image.Resampling.LANCZOS)
        sheet.paste(im, ((i % 3)*w, (i//3)*h))
    sheet.save(output, icc_profile=icc, optimize=True)


def export_medium(row, out, icc):
    original = Image.open(row['file']).convert('RGB')
    scaled = original.resize((1206, 2620), Image.Resampling.LANCZOS)
    result = Image.new('RGB', (1206, 2622)); result.paste(scaled, (0, 1))
    result.paste(scaled.crop((0, 0, 1206, 1)), (0, 0))
    result.paste(scaled.crop((0, 2619, 1206, 2620)), (0, 2621))
    out.parent.mkdir(parents=True, exist_ok=True); result.save(out, icc_profile=icc, optimize=True)
    return {'file': out.as_posix(), 'master': row['file'], 'master_sha256': row['sha256'],
            'pixels': [1206, 2622], 'sha256': digest(out), 'locale': row['locale'],
            'index': row['index'], 'device': 'iphone-medium',
            'transform': '1320x2868 to1206x2620 LANCZOS; one replicated background edge row top/bottom'}


def make_html(out, rows):
    sections = []
    for locale in ['zh-Hans', 'en']:
        for device in ['iphone', 'ipad']:
            cards = []
            for row in rows:
                if row['device'] != device or row['locale'] != locale:
                    continue
                rel = Path(row['file']).relative_to(out).as_posix()
                alt = html.escape(' / '.join(row['headline']))
                cards.append(f'<a href="{rel}"><img loading="lazy" src="{rel}" alt="{alt}"><span>{row["index"]:02d} · {alt}</span></a>')
            if cards:
                sections.append(f'<section data-lang="{locale}" data-device="{device}">{"".join(cards)}</section>')
    doc = '''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>eBOOK · 中英宣传图预览</title><style>body{margin:0;background:#f5f7f3;color:#213d38;font:16px/1.6 system-ui}header{max-width:1240px;margin:40px auto 26px;padding:0 24px}h1{font-size:30px;margin:0 0 8px}p{color:#687b75}button{border:1px solid #cbd9d0;border-radius:999px;padding:10px 25px;margin:8px 10px 8px 0;background:white;color:#39766b;font:inherit;cursor:pointer}button[aria-pressed=true]{background:#39766b;color:white}section{max-width:1240px;margin:0 auto 48px;padding:0 24px;display:grid;grid-template-columns:repeat(3,1fr);gap:20px}a{color:inherit;text-decoration:none}img{display:block;width:100%;border-radius:18px;box-shadow:0 12px 36px #213d3810}span{display:block;font-size:14px;margin:10px 4px 18px}[hidden]{display:none}@media(max-width:740px){section{grid-template-columns:repeat(2,1fr);gap:12px}h1{font-size:25px}}@media(max-width:430px){section{grid-template-columns:1fr}}</style><header><h1>eBOOK · 宣传图预览</h1><p>中文与英文各6张。点开图片可看完整尺寸。当前为本地审阅稿，尚未上传替换商店截图。</p><button data-choice="zh-Hans" aria-pressed="true">简体中文</button><button data-choice="en" aria-pressed="false">English</button></header>SECTIONS<script>function setLanguage(v){document.querySelectorAll('section').forEach(s=>s.hidden=s.dataset.lang!==v);document.querySelectorAll('button').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.choice===v)))}document.querySelectorAll('button').forEach(b=>b.addEventListener('click',()=>setLanguage(b.dataset.choice)));setLanguage('zh-Hans');</script></html>'''.replace('SECTIONS', ''.join(sections))
    doc = doc.replace('</header>', '<div><button data-device-choice="iphone" aria-pressed="true">iPhone</button><button data-device-choice="ipad" aria-pressed="false">iPad</button></div></header>')
    if not any(row['device'] == 'ipad' for row in rows):
        doc = doc.replace('<button data-device-choice="ipad" aria-pressed="false">iPad</button>', '')
    script_start = doc.index('<script>')
    doc = doc[:script_start] + '''<script>let language='zh-Hans',device='iphone';function show(){document.querySelectorAll('section').forEach(s=>s.hidden=s.dataset.lang!==language||s.dataset.device!==device);document.querySelectorAll('[data-choice]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.choice===language)));document.querySelectorAll('[data-device-choice]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.deviceChoice===device)))}document.querySelectorAll('[data-choice]').forEach(b=>b.addEventListener('click',()=>{language=b.dataset.choice;show()}));document.querySelectorAll('[data-device-choice]').forEach(b=>b.addEventListener('click',()=>{device=b.dataset.deviceChoice;show()}));show();</script></html>'''
    (out/'preview.html').write_text(doc, encoding='utf-8')


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--captures', type=Path, required=True)
    p.add_argument('--output', type=Path, default=ROOT/'output')
    p.add_argument('--locales', nargs='+', choices=['en', 'zh-Hans'], default=['en', 'zh-Hans'])
    args = p.parse_args(); out = args.output.resolve(); out.mkdir(parents=True, exist_ok=True)
    captures = json.loads(args.captures.read_text(encoding='utf-8'))
    copy = json.loads((ROOT/'copy.json').read_text(encoding='utf-8'))
    icc = ICC_FILE.read_bytes(); rows = []; medium = []
    for locale in args.locales:
        for device, config in captures['devices'].items():
            native_config = config.get('localizations', {}).get(locale, config)
            selected = []
            for frame, scene in zip(copy['frames'], SCENES):
                source = Path(native_config['screens'][scene])
                if not source.is_absolute(): source = args.captures.parent/source
                verified = native_config.get('verified_screens', {}).get(scene)
                if captures.get('source', {}).get('configuration') == 'Release':
                    assert verified, 'Release inputs need the original CI capture hash/bytes'
                if verified:
                    assert digest(source) == verified['sha256'] and source.stat().st_size == verified['bytes']
                row = render(frame, locale, device, source, out/'masters'/device/locale/f'{frame["index"]:02d}-{frame["id"]}.png', icc)
                row['native_ui_language'] = native_config.get('ui_language', captures.get('source', {}).get('native_ui_language', 'zh-Hans'))
                row['reader_sha'] = native_config.get('reader_sha', captures.get('source', {}).get('reader_sha'))
                if verified:
                    row['verified_capture'] = verified
                rows.append(row); selected.append(row)
                if device == 'iphone': medium.append(export_medium(row, out/'upload'/'iphone-medium'/locale/Path(row['file']).name, icc))
            contact(selected, out/f'CONTACT-{device}-{locale}.png', icc)
        # Freeze each rendered language before the next locale is processed.
        freeze = {Path(row['file']).relative_to(out).as_posix(): digest(row['file']) for row in rows if row['locale'] == locale}
        (out/f'FREEZE-{locale}.json').write_text(json.dumps(freeze, indent=2)+'\n', encoding='utf-8')
    for row in rows:
        assert digest(row['file']) == row['sha256'], 'Another locale changed an already rendered PNG'
    manifest = {'status': 'OWNER_REVIEW_DRAFT_NOT_UPLOADED',
                'native_ui_language': captures.get('source', {}).get('native_ui_language', 'zh-Hans'),
                'capture_source': captures.get('source', {}), 'icc_sha256': digest(ICC_FILE),
                'capture_inputs_file': args.captures.resolve().as_posix(),
                'capture_inputs_sha256': digest(args.captures),
                'fonts': {name: digest(FONT_DIR/name) for name in ['segoeui.ttf', 'segoeuib.ttf', 'msyh.ttc', 'msyhbd.ttc']},
                'masters': rows, 'upload_derivatives': medium}
    (out/'RENDER_MANIFEST.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    make_html(out, rows)
    print(f'Rendered{len(rows)} native-screen compositions and{len(medium)} medium upload derivatives. Not uploaded.')


if __name__ == '__main__':
    main()
