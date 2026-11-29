# Kindle ebooks in eBOOK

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

## Native verification

Pending. The real iOS workflow covers Kindle parsing, core format regressions,
PDF and AZW3 selection in Files, and an unsigned Release archive.
