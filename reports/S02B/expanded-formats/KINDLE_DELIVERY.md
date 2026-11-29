# Kindle ebooks in eBOOK

**READY_FOR_AUDIT.** iOS 18.5 and 26.5 each passed 56/56, including actual
Files selection and opening of an original KF8 `.azw3`. Both unsigned Release
archives passed. The tested source is `f13754ce4cf2703f141851ef7566354a3b94fc17`.

The existing Files import accepts `.mobi`, `.azw`, and `.azw3` for unprotected
reflowable Kindle books. The decoder checks the file container and selects the
KF8 book once in a supported dual-format file. It extracts the title, authors,
reading-order text, and chapter labels where available. Text uses the existing
reader, chapter navigation, saved positions, and local narration.

Kindle import reflows text. Images, fonts and fixed page layout are outside this
view. Protected files, print replicas and unsupported variants report an import
error. No online service or file conversion step is involved.

The bundled decoder adapts the MIT [Foliate.js MOBI implementation](https://github.com/johnfactotum/foliate-js/blob/78914aef4466eb960965702401634c2cb348e9b1/mobi.js).
The pinned license and integration notice ship in `Kindle` and are readable
from the library's Open Source Licenses screen. The Swift wrapper creates a
local JavaScriptCore context and evaluates only the checked-in decoder. A
bounded system HTML parser turns book markup into data for BookBuilder. It
does not execute scripts or retrieve images, links or external declarations.

[Fixture provenance](KINDLE_FIXTURES.md) covers original Calibre 7.26.0 MOBI6,
KF8 and dual output. The `.azw` test intentionally uses the same original legacy
MOBI bytes under that extension. Local JavaScript parsing kept the 54 original
paragraph markers once each across all three containers and mapped the three
chapter labels in order. It does not substitute for Apple JavaScriptCore or
the iOS Files path.

- `node tools/kindle/test_decoder.cjs` passed 28 checks on Node 24.15.0. This
  includes both dual-format protection flags, bad records, input/expansion
  limits, and the exact Foliate.js license hash.
- The native HTML adapter compiled with C++17 and `-Wall -Wextra -Werror` on
  the existing WSL compiler and libxml2. All 13 original decoded sections and
  15 independent text, callback, and bound checks passed in that environment.
- The three Calibre containers use PalmDOC compression. HUFF/CDIC code is
  included and bounded, but no positive HUFF/CDIC fixture was available.
- The native resource and project checks passed locally, including 225 strings
  per app language and all 13 existing packaging tests.

## Native verification

The [native run](https://github.com/Zhangsfish/eBOOK/actions/runs/46274910864)
uses source `f13754ce4cf2703f141851ef7566354a3b94fc17`. It covers Kindle parsing,
core format regressions, PDF and AZW3 selection in Files, and an unsigned
Release archive.

- iOS 18.5, iPhone 16 Pro, Xcode 16.4 (16F6): **56 passed, zero failed or
  skipped**. All six Kindle importer methods and the actual Files AZW3 method
  passed. Unsigned arm64 Release archive 1.0 (54.0) passed with all three
  Kindle bundle files verified against the checked-in source. Artifact
  `15316046679` matched its GitHub digest and ZIP CRC.
- iOS 26.5, iPhone 17 Pro, Xcode 26.6 (17F113): **56 passed, zero failed or
  skipped**. The same six Kindle methods and Files AZW3 method passed. Unsigned
  arm64 Release archive 1.0 (54.0) and all three Kindle bundle files passed.
  Artifact `15316915035` also matched its GitHub digest and ZIP CRC.
- Both jobs passed the existing PDF Files method and TXT/EPUB regressions.
  [Actual native evidence](KINDLE_NATIVE_EVIDENCE.json) contains safe summaries
  from both artifacts and their verified digests.
- The new code was verified on simulators and in unsigned archives. The
  phone package remains the earlier TestFlight 1.0 (53.1). Physical iPhone
  Kindle testing and signing the new build are still pending.
