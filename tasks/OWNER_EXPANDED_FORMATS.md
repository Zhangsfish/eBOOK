# Owner format expansion

READY_FOR_AUDIT. Support direct local imports where the existing reader and bounded
platform APIs can handle the files. Preserve 53.1 in the release branch and
work in `codex/expanded-book-formats` from the existing reader candidate.

Implement text-layer PDF, FB2/FBZ, DOCX, ODT, RTF, compatible HTML/XHTML,
Markdown text and CBZ image pages in Files import. Keep TXT/EPUB regressions,
reading anchors and the local speech path. Extract text without OCR. Use local
files only. Scan-only PDF may be viewed by ordinary PDF viewers, but the new
eBOOK import requires a usable text layer. Keep the user's PDF out of Git/CI.

Validate with original fixtures and actual unsigned iOS builds on free public
CI. This task does not authorize a new TestFlight upload or App Store change.
Record delivery and remaining format tradeoffs in `reports/S02B/expanded-formats/`.

## Kindle follow-up

The owner asked to prioritize direct MOBI, AZW and AZW3 imports. Continue in the
same format branch and PR #14. Support unprotected reflowable MOBI6/7 and KF8,
including dual-format files. Restore readable text, chapter navigation and local
speech. Preserve all previously added formats. Validate only original Kindle
fixtures and keep the existing phone build and release process separate.
