# Local import format expansion

The Kindle follow-up is documented separately in [KINDLE_DELIVERY.md](KINDLE_DELIVERY.md).
The entries below preserve the initial format delivery and its evidence.

**READY_FOR_AUDIT.** Real iOS 18.5 and 26.5 tests each passed **49/49**, with
zero failures or skips. Both arm64 Release archives passed. The tested source
was `e4610b7981a1de1d85bb327a9ffb9f6d4d986ddd`. The archive label 1.0 (54.0)
was used for unsigned validation. It is separate from TestFlight 1.0 (53.1).

This change starts from `294a35d3d049b76895609b3d298dda3b595cb728` on a separate
branch. The existing signed TestFlight 1.0 (53.1) is the previous build.

| Formats | Imported into eBOOK |
| --- | --- |
| TXT, EPUB | Existing encodings, navigation, and local illustrations for EPUB. |
| PDF with a text layer | PDFKit extracts text one page at a time. Existing outline labels link to readable pages. Without an outline, page numbers provide navigation. The reader reflows the text for typography and speech. |
| FB2, FBZ | FictionBook main body, section headings, title and authors where present. FBZ is a ZIP with a single FB2 and optional folders. |
| DOCX, ODT | Main text and recognized headings. The source layout, images, and embedded objects are omitted. |
| RTF | Main text using the system RTF reader. |
| Compatible HTML/HTM/XHTML | Text and heading navigation from XML-compatible markup, including supported bare void tags. The offline parser ignores scripts and remote assets. Unreadable HTML should be saved as EPUB or TXT. |
| MD, Markdown | Text with `#` headings mapped to navigation. |
| CBZ | PNG, JPEG and GIF image pages in natural file order. Animated GIFs use their first frame. Page navigation and reading positions are available. |

PDF images and fixed layout are omitted in the reflowed book. Text-free pages
in a mixed PDF are skipped. An entirely image-only PDF needs OCR for this text
and speech workflow, so the importer prompts for a copy with a text layer.
Locked PDFs or PDFs that disallow copying produce explicit import errors.
Complex PDF column or table text order follows PDFKit's extraction.

The [Z-Library collection research](https://anthology.ach.org/volumes/vol0003/canons-in-shadows-critical-catalogue-of-ai-s-list/10.63744%40jLwrgN3hnrVS.pdf)
identifies PDF as the principal format in its corpus and lists EPUB, AZW and
MOBI among its main alternatives. The catalog also documents FB2, LIT and DjVu.
[Catalog FAQ](https://z-lib.pub/faq)

Kindle MOBI/AZW/AZW3, DjVu, CBR, LIT and legacy DOC remain conversion formats.
They need dedicated decoders or container support. Calibre accepts the Kindle
formats and can convert unprotected copies to EPUB. Its DjVu conversion requires
embedded text. [Calibre manual](https://manual.calibre-ebook.com/faq.html#what-formats-does-calibre-support-conversion-to-from)

## Verification

- Local project generation, bilingual catalog, and 13 packaging tests passed.
- The Files test PDF was created for this project and validated with pypdf.
- Read-only local inspection of the owner's PDF found 25 pages, extractable text
  on 24 of them, and no encryption. The owner file stayed local. This confirms
  its text layer independently of the synthetic PDFKit and Files tests.
- Existing Calibre 7.26.0 converted original MOBI and AZW3 fixtures to EPUB on
  Windows. Both resulting archives passed CRC and retained the original text.
- The free iOS workflow covers the actual system Files picker and reader for PDF,
  native parsers using original fixtures, existing long TXT/EPUB import,
  and an unsigned arm64 Release archive on iOS 18.5 and 26.5 runners.
- [Initial native run](https://github.com/Zhangsfish/eBOOK/actions/runs/46270199234),
  source `1be0bad7c89967631c6feed926418d5b10e1a026`:
  - iPhone 16 Pro with iOS 18.5 / Xcode 16.4: 49 passed, zero failed or skipped.
    The system Files PDF method passed, and the arm64 Release archive passed.
    The job ended red because exact-method accounting omitted the test whose
    declaration starts with `@MainActor`. No method was skipped or unexecuted.
  - iPhone 17 Pro with iOS 26.5 / Xcode 26.6: 48 passed, one failed, zero skipped.
    The one UI failure was a wait for `library.import` before the picker opened.
    The raw log contains an event-loop monitoring warning and has no import
    event or matching crash stack. The cause of that first launch is unverified.
    This run did not archive this OS lane after the UI failure.
- The counting script was corrected at `e4610b7981a1de1d85bb327a9ffb9f6d4d986ddd`.
  Replaying the first iOS 18.5 raw XCTest log with the new check matched all 49
  actual methods, including the annotated picker configuration test. The App
  and tests are byte-identical across those commits.
- The [final two-runtime workflow](https://github.com/Zhangsfish/eBOOK/actions/runs/46271231512)
  passed both jobs. The actual Files picker selected and imported the original
  PDF, opened the reader, confirmed its speech control and opened its page TOC
  on each runtime. The exact-method verifier confirmed all 49 methods per lane.
- Both unsigned arm64 Release archives verified six model resources, two
  notices, three privacy reasons, and four compiled localization tables.
  Downloaded artifact archives matched the GitHub SHA-256 and passed CRC.
  [Native result, method and archive evidence](NATIVE_EVIDENCE.json).
- App validation uses original fixtures. Physical iPhone testing and PDFKit
  ingestion of the owner's exact file have not been run. The added import entry
  is the bookshelf's plus button and has not been registered as an external
  share-sheet target. The workflow did not sign or upload the new package.
