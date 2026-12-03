# Offline Kindle text decoder

- `Kindle/KindleDecoder.js` is the bundled synchronous, text-only MOBI/KF8 decoder.
  It adapts the PDB, PalmDOC, HUFF/CDIC, INDX/TAGX/CNCX and KF8 skeleton/fragment
  algorithms from `johnfactotum/foliate-js/mobi.js` at
  `78914aef4466eb960965702401634c2cb348e9b1` (MIT, John Factotum 2022).
- Upstream `mobi.js`: 47,716 bytes, SHA-256
  `016526df13a9f11ee6671a8c74346e1cf41fe6bdfe50165fdcbf744f015694f3`.
  Upstream `LICENSE`: 1,070 bytes, SHA-256
  `b621ffc351fe263bc9b09dd0bc1c9332fda9c462a3904c1e4f0b4d3236b9c28c`.
  Original verified downloads stay ignored in `.local-test-data/kindle-development/`.
- `Kindle/LICENSE` retains the exact upstream MIT notice; bundle it with
  `Kindle/NOTICE.md` and the decoder. This is foliate-js, not the
  separate GPL Foliate desktop application. No lingo-reader code is used.
- Runtime API: `kindleOpen(Uint8Array | ArrayBuffer | number[])` returns
  `{title, author, sectionCount, toc, section(index)}`. Each section returns
  `{html, title, depth, anchors: []}`; the raw HTML is data and must never be executed.
  `toc` maps original NCX labels/depth to section indices, not exact characters.
- Host installs synchronous `ebookDecode(Uint8Array, encoding)` for strict
  `utf-8` / `windows-1252` decoding. The typed-array view is passed directly,
  without per-byte bridging. Return null/undefined to signal decoding failure.
- No DOM, WebView, URL, Blob, fetch, filesystem, font loader, remote import,
  DRM algorithm or resource rendering is present. Native integration owns file
  copying, resource bundling and HTML-to-bounded-BookBuilder processing.
- Limits: input64MiB, expanded text32MiB, section8MiB, PDB16,384records,
  sections4,096; bounded indices/dictionary, recursive phrases and work budget.
  Reject nonzero PalmDOC protection in the primary and selected combo header;
  never fall back around a protected/broken selected KF8 header. Fixed-layout,
  print-replica, unsupported encodings/versions/compression are rejected.
- Errors contain only public codes: `KINDLE_INVALID`, `KINDLE_UNSUPPORTED`,
  `KINDLE_DRM`, `KINDLE_LIMIT`, `KINDLE_ENCODING`. Native integration localizes
  these. Do not log imported text, metadata, filenames or native bridge contents.
- Tests must use original synthetic MOBI/KF8 files; no private Kindle book,
  DRM-protected commercial file, model, credential or generated private output
  may enter Git/CI. Actual Node tests and iOS/JavaScriptCore tests are different
  evidence states; do not substitute one for the other.
- Run `node tools/kindle/test_decoder.cjs` for the stable 28-check host suite
  and exact upstream-license hash check. It requires only the existing Node
  runtime, uses original fixtures and logs aggregate counts without book text.
  The three current fixtures use PalmDOC compression; HUFF/CDIC support has
  not yet been validated by a HUFF-compressed fixture or a real Kindle book.
