"""Create a local-only bilingual original-book attachment; no app, model or audio."""
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import argparse
import hashlib
import io
import json
import re
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[4]
LOCAL = ROOT/'.local-test-data'
SOURCES = [
    ('en', 'Letters by the Lighthouse', 'marketing/store-english-20261129/capture/fixtures/lighthouse.epub'),
    ('en', 'The Bookshop After Rain', 'marketing/store-english-20261129/capture/fixtures/The Bookshop After Rain.txt'),
    ('zh-Hans', '灯塔边的来信', 'marketing/store-showcase-20261129/capture/fixtures/lighthouse.epub'),
    ('zh-Hans', '雨停后的书店', 'marketing/store-showcase-20261129/capture/fixtures/雨停后的书店.txt'),
]
ENGLISH = '''eBOOK - original bilingual review samples

All stories in this archive were written for the eBOOK project. No commercial
book, model, generated speech or app installation package is included.

1. Extract the ZIP in Files on iOS. Keep the en and zh-Hans folders together.
2. In Library, tap + and import one EPUB or TXT. No account is required.
3. Letters by the Lighthouse is the English EPUB. Open Chapters, choose Chapter 3
   Along the Old Map, then reopen Chapters to see the current chapter marker.
4. The Bookshop After Rain is an English TXT with Chapter headings.
5. For English listening, choose Default Voice or an installed Apple English
   voice in Reading Settings, then open listening controls and tap Listen.
6. For Suxin Mandarin listening, import the Chinese EPUB/TXT and choose
   Suxin (Chinese). Suxin is a Chinese model; use the Chinese text for this check.
7. Hide closes the listening panel. Pause/resume, background listening and saved
   positions should be checked in the actual candidate installed on a phone.

The interface can be English or Simplified Chinese through iOS app-language
settings. This does not translate book contents. The source/build fields in
SAMPLES.json are provenance labels, not evidence of installation or approval.
'''
CHINESE = '''eBOOK 双语原创审核样本

本包书籍均为eBOOK项目新写的原创故事，不含商业小说、模型、生成音频或App安装包。

1. 在iOS“文件”解压ZIP，保留en与zh-Hans两个文件夹。
2. 在书架点＋导入EPUB或TXT，无需账号。
3. 英文EPUB为Letters by the Lighthouse；在目录选择Chapter 3 Along the Old Map，
   重新打开目录查看当前章节标记。英文TXT The Bookshop After Rain带Chapter标题。
4. 英语朗读：在阅读设置选择默认语音或已安装的苹果英语声音，再打开朗读控制开始。
5. 中文苏心：导入中文EPUB/TXT，选择苏心后朗读。苏心是中文模型，勿用英文样本
   把苹果系统回退的声音当作苏心英语能力。
6. 收起面板、暂停/继续、后台听书和位置恢复，须在实际安装的候选包上检查。

界面语言可在iOS的App语言设置里选择英文或简体中文，书籍内容不会随之翻译。
SAMPLES.json中的源码/构建字段用于溯源，不代表该包已经安装、审核通过或公开上线。
'''


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def load_books():
    records, payloads = [], {}
    for language, title, relative in SOURCES:
        source = (ROOT/relative).resolve()
        assert source.is_relative_to(ROOT) and source.is_file() and not source.is_symlink()
        raw = source.read_bytes()
        expected = json.loads((source.parent/'FIXTURES.json').read_text(encoding='utf-8'))
        item = next(row for row in expected['files'] if row['file'] == source.name)
        if source.suffix == '.txt':
            canonical = raw.decode('utf-8-sig').replace('\r\n', '\n').replace('\r', '\n').encode('utf-8')
            assert sha(raw) == item['sha256'] or sha(canonical) == item['sha256'], 'TXT fixture does not match its source manifest'
        else:
            canonical = raw
            assert sha(raw) == item['sha256'] and len(raw) == item['bytes']
            with ZipFile(io.BytesIO(raw)) as epub:
                assert epub.testzip() is None
                for name in epub.namelist():
                    if name.endswith(('.xml', '.opf', '.xhtml')):
                        ElementTree.fromstring(epub.read(name))
        name = 'samples/'+language+'/'+title+source.suffix
        payloads[name] = canonical
        records.append({'archive_path': name, 'language': language, 'title': title,
                        'bytes': len(canonical), 'sha256': sha(canonical), 'source': relative,
                        'source_working_bytes_sha256': sha(raw), 'source_fixture_sha256': item['sha256'],
                        'representation': 'UTF-8 LF' if source.suffix == '.txt' else 'Unchanged source EPUB bytes'})
    return records, payloads


def bundle_bytes(reader_sha, build):
    records, payloads = load_books()
    payloads['README-en.txt'] = ENGLISH.encode('utf-8')
    payloads['README-zh-Hans.txt'] = CHINESE.encode('utf-8')
    manifest = {'schema_version': 1, 'origin': 'Entirely original project-created English and Chinese fiction',
                'version': '1.0', 'preparation_reader_ref': reader_sha, 'intended_installed_build': build,
                'candidate_source_build_binding': 'NOT_CLAIMED_SAMPLE_PREPARATION_CONTEXT_ONLY',
                'installation_or_review_result': 'NOT_CLAIMED', 'files': records}
    payloads['SAMPLES.json'] = (json.dumps(manifest, ensure_ascii=False, indent=2)+'\n').encode('utf-8')
    out = io.BytesIO()
    with ZipFile(out, 'w', ZIP_DEFLATED) as archive:
        for name, data in sorted(payloads.items()):
            item = ZipInfo(name, (2026, 11, 29, 0, 0, 0))
            item.create_system = 3
            item.external_attr = 0o100644 << 16
            item.compress_type = ZIP_DEFLATED
            archive.writestr(item, data)
    raw = out.getvalue()
    with ZipFile(io.BytesIO(raw)) as archive:
        assert archive.testzip() is None and set(archive.namelist()) == set(payloads)
        assert all(archive.read(name) == data for name, data in payloads.items())
    return raw, manifest


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--reader-sha', required=True, help='Exact preparation source context, not a build/test claim')
    parser.add_argument('--build', default='PENDING_APPLE_READBACK')
    parser.add_argument('--output-dir', type=Path,
                        default=LOCAL/'release-20261129/remediation/review-samples')
    args = parser.parse_args()
    reader_sha = args.reader_sha.lower()
    assert re.fullmatch('[0-9a-f]{40}', reader_sha), 'Exact source SHA is required'
    assert args.build == 'PENDING_APPLE_READBACK' or re.fullmatch(r'[1-9][0-9]*\.[1-9][0-9]*', args.build)
    out = args.output_dir.resolve()
    assert out.is_relative_to(LOCAL.resolve()), 'Generated review attachments must remain in the ignored local directory'
    raw, manifest = bundle_bytes(reader_sha, args.build)
    assert bundle_bytes(reader_sha, args.build)[0] == raw, 'Repeat package differs'
    out.mkdir(parents=True, exist_ok=True)
    target = out/'eBOOK-review-samples-en-zh.zip'
    if target.exists():
        assert target.read_bytes() == raw, 'Preserve the previous package; choose a new output directory'
    else:
        with target.open('xb') as stream:
            stream.write(raw)
    report = {'status': 'LOCAL_ORIGINAL_SAMPLE_PACKAGE_VERIFIED', 'upload': 'NOT_RUN',
              'zip_file': target.name, 'bytes': len(raw), 'sha256': sha(raw),
              'deterministic_repeat': 'PASS', 'zip_crc_and_all_members': 'PASS',
              'book_count': len(manifest['files']), 'preparation_reader_ref': reader_sha,
              'intended_installed_build': args.build, 'actual_phone_result': 'NOT_RUN'}
    (out/'PACKAGE.json').write_text(json.dumps(report, indent=2)+'\n', encoding='utf-8', newline='\n')
    print(json.dumps(report, indent=2))


if __name__ == '__main__': main()
