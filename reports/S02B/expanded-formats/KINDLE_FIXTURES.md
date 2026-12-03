# 原创 Kindle 导入夹具

这些文件只包含本次新写的三个短章节、54 个原创段落。没有真实书籍、
商业小说、音频、封面、密钥或加密内容。它们不是修改扩展名伪装的 KF8，
也不是从 DRM 文件移除保护得到的文件。

生成环境：Windows，本机已有 `C:/Program Files/Calibre2/ebook-convert.exe`，
实际版本 `calibre 7.26.0`。生成器仅使用已有 Python 标准库；没有安装软件。
Calibre 只用于制作与验证测试输入，不进入 iOS App 或其运行时依赖。

## 已实际生成的文件

| 文件（Tests/Fixtures/） | 字节 | 实际容器 | SHA-256 |
|---|---:|---|---|
| kindle_original_mobi6.mobi | 12843 | BOOKMOBI；10 records；MOBI6；PalmDOC compression 2；UTF-8 | cbef6d73db16682e02352c94364764bce22ea9d895d7b8be1ae788bda3dab6b5 |
| kindle_original_kf8.azw3 | 15641 | BOOKMOBI；21 records；MOBI8/KF8；PalmDOC compression 2；UTF-8 | 8721adad3429d3629515010160fdfa955b9752183fbf62c71c74ffb5cc2fc73d |
| kindle_original_combo.mobi | 28481 | BOOKMOBI；31 records；record 0 为 MOBI6，record 10 为 KF8 | 9eac34d03b6d0703ddc5bb6343e0ed111f5ef56ac512b2f499e54f3686bf541d |

所有已记录的 MOBI header protection flag 均为 0。MOBI6 主 header 长度为
232；独立 KF8 与 combo 两个 header 长度均为 264。标准 PalmDB big-endian
record table 已逐个读回确认，表中版本来自 header 而非文件扩展名推测。

`.azw` 单测把**同一份**原创 MOBI6 字节写到临时 `Original.azw`，验证旧式
AZW 容器的正常扩展名分派；它不代表 KFX、Topaz、AZW4 或受保护 AZW。
保护测试只把上述原创夹具 PalmDOC header 的 protection field（record 起点
加 12 的两个字节）改成 2，验证明确拒绝和失败清理。没有真实加密样本，
没有解密代码，也不据此声称测试了现实中的每一种 DRM。

## 固定原创输入与重建

标题 `Original Kindle Walks`，作者 `eBOOK Synthetic Fixtures`。三个章节是：
`第一章 清晨的纸船`、`Chapter 2 The Quiet Bridge`、`第三章 灯下归来`。
每章 18 个段落，编号为 `原创段落 c-i。`，用于发现正文漏失或 combo 双重展开。

从仓库根目录运行下面 Python 代码，产生忽略目录中的原始 EPUB。
当前输入 EPUB 为 2780 字节，SHA-256：
`efbfe1240c50af097ece04670f7c349b59dd578912cd304d442625313485cfb4`。

```python
from pathlib import Path
import zipfile
import html

folder = Path('.local-test-data/kindle-fixtures')
folder.mkdir(parents=True, exist_ok=True)
chapters = [
    ('第一章 清晨的纸船', '清晨的河边，一只纸船沿着浅浅的水纹慢慢前行。',
     'The paper boat carried a small blue star toward the morning.'),
    ('Chapter 2 The Quiet Bridge', '她把 Reader 42 写在便笺上，然后笑着说：“旅程刚刚开始。”',
     'Each step on the quiet bridge sounded softer than the last.'),
    ('第三章 灯下归来', '灯下归来的人，把地图放回书架，也把明天留在心里。',
     'A warm lamp made the empty room feel ready for a new story.')
]
files = {
    'mimetype': 'application/epub+zip',
    'META-INF/container.xml': '<?xml version="1.0"?><container xmlns="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0"><rootfiles><rootfile full-path="OEBPS/book.opf" media-type="application/oebps-package+xml"/></rootfiles></container>'
}
items = ['<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>']
spine, nav = [], []
for n, (title, zh, en) in enumerate(chapters, 1):
    paragraphs = ''.join('<p>' + html.escape(f'原创段落 {n}-{i}。{zh} {en}') + '</p>' for i in range(1, 19))
    files[f'OEBPS/chapter{n}.xhtml'] = '<?xml version="1.0" encoding="UTF-8"?><html xmlns="http://www.w3.org/1999/xhtml"><head><title>' + html.escape(title) + '</title></head><body><h1>' + html.escape(title) + '</h1>' + paragraphs + '</body></html>'
    items.append(f'<item id="c{n}" href="chapter{n}.xhtml" media-type="application/xhtml+xml"/>')
    spine.append(f'<itemref idref="c{n}"/>')
    nav.append(f'<navPoint id="c{n}" playOrder="{n}"><navLabel><text>{html.escape(title)}</text></navLabel><content src="chapter{n}.xhtml"/></navPoint>')
files['OEBPS/book.opf'] = '<?xml version="1.0" encoding="UTF-8"?><package xmlns="http://www.idpf.org/2007/opf" version="2.0" unique-identifier="book-id"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="book-id">urn:uuid:f2b332f9-861c-4d3e-aa4c-017ac50d0029</dc:identifier><dc:title>Original Kindle Walks</dc:title><dc:creator>eBOOK Synthetic Fixtures</dc:creator><dc:language>zh</dc:language><dc:date>2026-11-29</dc:date></metadata><manifest>' + ''.join(items) + '</manifest><spine toc="ncx">' + ''.join(spine) + '</spine></package>'
files['OEBPS/toc.ncx'] = '<?xml version="1.0" encoding="UTF-8"?><ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1"><head><meta name="dtb:uid" content="urn:uuid:f2b332f9-861c-4d3e-aa4c-017ac50d0029"/></head><docTitle><text>Original Kindle Walks</text></docTitle><navMap>' + ''.join(nav) + '</navMap></ncx>'
with zipfile.ZipFile(folder / 'kindle_original_source.epub', 'w') as archive:
    for name in sorted(files, key=lambda n: (n != 'mimetype', n)):
        entry = zipfile.ZipInfo(name, (1980, 1, 1, 0, 0, 0))
        entry.create_system = 3
        entry.compress_type = zipfile.ZIP_STORED if name == 'mimetype' else zipfile.ZIP_DEFLATED
        archive.writestr(entry, files[name].encode('utf-8'))
```

实际执行的 PowerShell 转换命令如下。`old`、`both` 是 Calibre 官方输出选项；
`.azw3` 由 AZW3 output plugin 真正生成 KF8。

```powershell
& 'C:/Program Files/Calibre2/ebook-convert.exe' .local-test-data/kindle-fixtures/kindle_original_source.epub Tests/Fixtures/kindle_original_mobi6.mobi --mobi-file-type old --output-profile kindle --pubdate 2026-11-29T00:00:00Z --timestamp 2026-11-29T00:00:00Z --pretty-print
& 'C:/Program Files/Calibre2/ebook-convert.exe' .local-test-data/kindle-fixtures/kindle_original_source.epub Tests/Fixtures/kindle_original_kf8.azw3 --output-profile kindle --pubdate 2026-11-29T00:00:00Z --timestamp 2026-11-29T00:00:00Z --pretty-print
& 'C:/Program Files/Calibre2/ebook-convert.exe' .local-test-data/kindle-fixtures/kindle_original_source.epub Tests/Fixtures/kindle_original_combo.mobi --mobi-file-type both --output-profile kindle --pubdate 2026-11-29T00:00:00Z --timestamp 2026-11-29T00:00:00Z --pretty-print
```

重建保证原始文字与格式路径可复现，不保证 Calibre 再次运行产生相同的
二进制哈希：PalmDB creation/modification 时间等生成字段仍由工具写入。
上表记录的是本次**未修补**的真实输出字节；没有为适应解析器修改生成内容。
测试保留这些固定二进制，因此 CI 不依赖安装或运行 Calibre。

官方选项依据：[Calibre ebook-convert](https://manual.calibre-ebook.com/generated/en/ebook-convert.html#mobi-output-options)。
当前在线手册版本可能与已有 7.26.0 不同；本次还实际检查了本机对应输出类型的
`--help`，并成功执行三条命令，退出码均为 0。

## 已验证与尚未验证

- **PASS（Windows 工具）**：三种输出都由真实 Calibre 生成；逐个读回 PalmDB、
  MOBI version、compression、encoding、protection 与 records 数。
- **PASS（Windows 工具）**：把每份输出再次通过同一 Calibre 转 TXT，实际命令为
  `ebook-convert input output.txt --txt-output-formatting plain --max-line-length 0`。
  三次退出码均为 0；每份 TXT 中 54 个原创编号各出现一次，均无 U+FFFD。
  这是夹具可读性核验，**不是 iOS App 导入通过**，也不是独立引擎互操作认证。
- **NOT_RUN（本子任务）**：`KindleBookImportTests` 的实际 Swift 编译、iOS 模拟器、
  真机、Files 选择与手机朗读。Windows 没有 Xcode；后续由根任务真实 CI 记录。
- 不覆盖 HUFF/CDIC、KFX、Topaz、AZW4、固定版面或加密书籍。

六个 XCTest 方法全部走 `BookImporter.importFile`。它们检查 MOBI6、同字节 AZW、
真实 KF8、双格式 combo 的正文/元数据/章节目标/阅读恢复，以及保护头与损坏输入
明确拒绝并无部分入库。具体方法名见 `Tests/CoreTests/KindleBookImportTests.swift`。
