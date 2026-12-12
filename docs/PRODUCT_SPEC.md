# Product Specification — eBOOK

## Product definition
A minimal iPhone ebook reader whose two primary jobs are:
1. Let a user import and comfortably read their own ebook.
2. Let the user listen to that same book in a pleasant, natural Mandarin voice.

The product should feel quiet, legible, and dependable. Reading and listening are the product; everything else is secondary.

## Target platform
- iPhone / iOS first.
- Native SwiftUI interface.
- App Store distribution is the intended destination.
- iPad-specific layouts are not required for the first MVP, but avoid architecture that prevents them.

## MVP features

### Library
- Import via the system document picker / Files.
- EPUB and TXT are the initial required formats.
- The expanded-import candidate also accepts unprotected reflowable MOBI, AZW,
  AZW3, PDF with a text layer, FB2/FBZ, DOCX, ODT, RTF, compatible HTML/XHTML,
  Markdown and CBZ from Files. Text flows
  through the existing reflow and local speech reader. CBZ displays image pages.
  PDF import uses the existing text layer and outline where available. Image-only
  PDFs are outside the import workflow. No OCR is included.
- For TXT, support common Chinese ebook encodings: UTF-8, UTF-16, and GBK/GB18030.
- Show title, author when available, format, and reading progress. Use a local illustrated placeholder derived from the existing fingerprint. Highlight the last successfully opened book without duplicating its row. With five or more books, allow title/author search.
- Let the mini-player reopen the playing book at its independent reading position.
- Open, remove, and resume a book.
- Store imported content locally and persist reading/listening positions.
- Graceful handling of unsupported, encrypted, malformed, and oversized files.
- Bookshelf settings choose vertical scrolling or horizontal pages before opening a book.
- Bookshelf appearance has independent system/normal/warm/night choices. It never changes the saved book-reading theme.
- The bookshelf settings also offer a replayable animated beginner tutorial and feedback/contact. The tutorial appears once, can be skipped immediately, and demonstrates actions without changing books or preferences.

### Reading
- EPUB chapter/section navigation and table of contents.
- Each TOC opening reveals and marks the chapter at the live reading position;
  stale chapter searches are cleared. Browsing or closing the TOC preserves the
  reading anchor; only choosing a chapter navigates the book.
- TXT reading with sensible paragraph and chapter heuristics; do not pretend TXT has a reliable semantic TOC if it does not.
- Font size controls, line spacing, page/background themes, including a warm low-glare / eye-comfort theme.
- The book theme remains adjustable inside reading settings, independently of bookshelf appearance.
- Horizontal mode turns a viewport-sized native page with left/right swipes or single taps in the left/right thirds (previous/next). The middle stays available for text interaction. Vertical scrolling remains available. Mode/typography changes preserve the nearby source position.
- Progress indicator and restore last reading position.
- A quiet bottom-right ellipsis opens one bottom row of exit/speech/TOC/typography icons, with progress below. Show the current chapter with the controls. The slider seeks within a block on release and has a small visible thumb and retains a full-height native touch/accessibility control; the ellipsis closes the controls.
- Screen should remain readable with Dynamic Type and VoiceOver support.

### Listening
- Play, pause, resume, seek, skip chapter, and playback speed.
- Continue audio while the screen is locked / app is in background where iOS permits.
- Respect audio-session interruptions and headphone controls. Cancel automatic resume after route loss or intervening user actions. The player and reading settings both expose voice and speed for books with text.
- Track listening position separately from reading position.
- Speech should be chunked at paragraph/sentence boundaries, not sent as one enormous request.
- First milestone may use Apple AVSpeechSynthesizer as a functional baseline. Design a provider abstraction so premium cloud voices can be added without rewriting the player.
- Clearly communicate when a voice requires network access. Keep a local fallback.

## Explicit non-goals
- No bookstore, content discovery, scraping, online library, social/community, comments, highlights/notes, recommendation feed, user accounts, ads, or subscription/paywall in the MVP.
- No DRM circumvention.
- No bundled full copyrighted books.
- No requirement to sync across devices in the MVP.

## Quality bar
- Importing a valid EPUB/TXT should be straightforward.
- The first reading screen should be usable without onboarding.
- Keep product copy brief: no repeated local-storage/privacy/rights/implementation disclaimers in the bookshelf, settings, TOC or playback panel. Retain concise operational states, necessary errors and deletion consequences.
- Typography and background themes should be calm and comfortable for long sessions.
- The speech voice should sound natural over long-form Chinese fiction, not like a navigation system or news bulletin.
- Playback must not restart from the beginning after ordinary app suspension or navigation.
- Failures must be visible and recoverable; no silent loss of reading position.

## App Store and content rights
The app is a user-import reader. Users provide their own files. The app must not source or redistribute copyrighted books. Any external content source, if ever added, requires explicit authorization and terms review. Apple App Review Guidelines require rights to third-party material and restrict unauthorized downloading/conversion of third-party media. Review current rules before release:
- https://developer.apple.com/app-store/review/guidelines/
- https://developer.apple.com/support/reader-apps/

## Example validation title
`绝境黑夜` by 滚开 is a useful real-world long-form Chinese novel for compatibility/performance testing, but it is copyrighted content. Do not fetch, commit, package, or redistribute an unauthorized EPUB/TXT copy. Validate the parser with synthetic/public-domain Chinese test content first. If the owner supplies a lawfully obtained, DRM-free file that can be exported from the source platform, it can be imported locally for private compatibility testing.
