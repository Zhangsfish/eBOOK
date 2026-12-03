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

## Owner phone trial

The owner requested a TestFlight update for the expanded formats. Sign the
tested source `f13754ce4cf2703f141851ef7566354a3b94fc17` using the existing bridge
and make it available to the existing internal phone group. Keep the App Store
draft on 53.1 and leave PR #14 open. Record the actual build and group status in
`reports/S02B/expanded-formats/PHONE_DELIVERY.md`, then wait for phone feedback.

## Voice playback follow-up

The owner tested 54.1 and reported ineffective voice changes, unavailable
system voices, and system speech while Suxin was selected. Repair the live
switch at the saved listening offset. Keep supported Mandarin on Suxin, route
only unsupported spans to Apple, and display the voice in use. Keep both the
reading anchor and paused state independent of voice selection. Verify with
original text, including mixed text and a real Suxin PCM check, on the existing
free macOS workflow. Record the exact tested revision and retain the App Store
preparation draft on its existing build.

The owner authorizes direct internal TestFlight delivery when a verified update
needs a phone trial. Use the existing signing bridge and its `public-owner-group`
operation for the exact Apple build. Verify the group association and
`IN_BETA_TESTING` before giving the owner the version to test.
