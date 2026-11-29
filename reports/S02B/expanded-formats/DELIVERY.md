# Local import format expansion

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
- The free iOS workflow covers the actual system Files picker and reader for PDF,
  native parsers using original fixtures, existing long TXT/EPUB import,
  and an unsigned arm64 Release archive on iOS 18.5 and 26.5 runners.
- Native results are pending until the workflow finishes. The owner's PDF and
  physical iPhone testing have not been exercised through this new binary.
