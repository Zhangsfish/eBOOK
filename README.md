# eBOOK — iOS Reader

A focused iOS ebook reader for user-imported EPUB/TXT books, with a calm, high-quality Mandarin text-to-speech experience.

The library's **+** button also accepts DRM-free
MOBI, AZW and AZW3, text-layer PDF, FB2/FBZ, DOCX, ODT, RTF, compatible HTML/XHTML,
Markdown and CBZ. PDF text
reflows for reading and speech. CBZ displays image pages.
[Format details](reports/S02B/expanded-formats/DELIVERY.md) ·
[Kindle validation](reports/S02B/expanded-formats/KINDLE_DELIVERY.md).

## Owner phone trial · TestFlight 1.1 (67.1)

The existing owner group can update in place. The current build refreshes the
bookshelf and listening panel, improves progress restoration and handles
interruptions and illustrated EPUB files more reliably. It keeps the original
Suxin voice and local books. Both full iPhone simulator runs passed 141/141,
and the signed SDK regression passed 111/111.
[1.1 changes, checks and phone trial](reports/S02B/reader-1.1/DELIVERY.md).
The public version remains [1.0 (63.1)](reports/S02B/expanded-formats/SDK_RELEASE_REMEDIATION.md).

## Earlier phone trial · TestFlight 1.0 (53.1)

The native English/Simplified Chinese candidate is available in the existing
owner internal group. Update in TestFlight without uninstalling to retain books.
Actual App `06c10399132e8bc82845345b22bc0e656baea417` passed21/21 focused tests
on each of iOS18.5 and26.5, arm64 archives and final signed-package checks.
Apple returned VALID / APP_STORE_ELIGIBLE; the owner group shows it is testing.

The required-reason manifest and privacy policy are repaired. Original bilingual
review samples, accurate Notes/EN description and six iPhone store images per
locale are saved. English iPad material remains BLOCKED_CAPTURE after the last
native selection/import check failed; no complete new set was uploaded.
[Delivery/evidence](reports/RELEASE/2026-11-29/remediation/DELIVERY.md) ·
[Phone test and real recording](reports/RELEASE/2026-11-29/remediation/PHONE_TEST_AND_RECORDING.md) ·
[Original samples](https://zhangsfish.github.io/eBOOK/app/review/owner-trial-samples.zip).

**WAITING_OWNER_FEEDBACK / PUBLIC_READINESS_BLOCKED / NOT_RESUBMITTED / NOT_LIVE.**
Actual phone installation, speech and demo recording await the owner. The previous
52.1 submission remains withdrawn; current53.1 is a saved preparation draft with
MANUAL release. SDK supplier/privacy materials and China compliance remain open.
The intended China+US public launch has not occurred. No merge or new features.
[SDK evidence](reports/RELEASE/2026-11-29/remediation/SDK_PRIVACY.md) ·
[China items](reports/RELEASE/2026-11-29/remediation/CHINA_OWNER_ITEMS.md).

## Retained delivery: EPUB compatibility repair

**TestFlight0.1.0(50.1) is available — WAITING_OWNER_FEEDBACK.** The reader now
handles supported HTML-style unclosed void tags in EPUB chapters while retaining
strict revalidation and all import limits. Exact readerdfbcc0f9204a47960e16bb4a3270c9811a7da697
passed11/11 on each of iOS18.5/26.5 plus unsigned arm64/6+2 checks. Apple verified
existing-group availability at01:57:00Beijing on2026-11-28.
[Phone update](reports/S02B/epub-compatibility/PHONE_DELIVERY.md) · [Tests](reports/S02B/epub-compatibility/DELIVERY.md).
Update the existing App and retry the original EPUB. Private books remain local;
the native tests use original fixtures. Stop edits/uploads and await phone feedback.

### Retained49.1 delivery: compact reading controls and help

Internal **TestFlight0.1.0(49.1)** is available, with the bottom icon row/smaller
progress dot, animated tutorial and bookshelf feedback. State: **WAITING_OWNER_FEEDBACK**.
Exact reader1619c200ed7552be5687c4446240daefe676fb4c passed14/14 on each of iOS18.5/26.5;
Apple verified existing-group availability at22:43:46Beijing on2026-11-27.
The owner authorized direct internal testing without another web review for this scope.
[Phone update](reports/S02B/reader-help/PHONE_DELIVERY.md) · [Test report](reports/S02B/reader-help/DELIVERY.md).
Stop development/uploads and await actual phone feedback. No merge or public release.

### Retained 48.1 delivery

Internal TestFlight **0.1.0 (48.1)** includes shorter copy and horizontal side-tap page turns.
The approved reader passed 10 focused tests on each of iOS 18.5 and 26.5, including unsigned Release arm64
archive checks. Current state is **WAITING_OWNER_FEEDBACK**. [Phone update](reports/S02B/owner-polish/PHONE_DELIVERY.md) · [Test results](reports/S02B/owner-polish/DELIVERY.md)

### Previously approved implementation

The earlier audit repair and reading-mode implementation was approved for the owner beta.
See [repair task](tasks/S02B_R1_REPAIR_AND_PHONE_BETA.md),
[reading modes](tasks/S02B_READING_MODES.md) and
[repair evidence](reports/S02B/R1_FIXES_AND_PHONE_BETA.md). Desktop, simulator,
device and TestFlight states are reported separately. A successful CI build is
not a new installable phone release. The later model-training work in PR #11
does not block this implementation.

Tested source6469489062e6b91d743295cc2c08320334dbbf17 passes **55/55,0 skipped** on
both [iOS18.5](https://github.com/Zhangsfish/eBOOK/actions/runs/45858757489) and
[iOS26.5](https://github.com/Zhangsfish/eBOOK/actions/runs/45858764356): actual graph/PCM,
production phoneme boundaries, Files, long reading/TOC, horizontal pages and
independent shelf/reader themes. Both unsigned arm64 archives verify6 model files
and2 runtime notices;26 actually runs the old device-packaging entry. Earlier
failures/cancellations remain recorded, including the localized progress-label
test corrected with independent UTF16 position checks. Prior delivery/history remains in the
[canonical report](reports/S02B_SUXIN_IOS_INTEGRATION.md). Independent corrected-code
review precedes a new owner-only TestFlight build; phone acceptance is collected
using that build. The later47.1 delivery is recorded in
[owner phone trial](reports/S02B/OWNER_PHONE_TRIAL.md); the paragraph above describes
the preceding code-review snapshot, not a pending installation gate for47.1.

## Build and run

Requires a Mac with Python 3.11+, Xcode 16.4 or later and an iOS 17+ simulator/device. There
is no XcodeGen dependency. The App now uses a revision-pinned ONNX Runtime
SPM binary and verified local Suxin/model/dictionary resources. Preparation
downloads data only, installs no Python package and makes no TTS API call.
Models, dictionaries and generated audio stay under Git-ignored directories.
The device-preparation branch uses `com.zhangsfish.ebook`; select your own team
for local device signing. Existing unsigned CI packages require signing and cannot
be installed directly. Apple account setup/internal distribution is a separate
follow-up; see `tasks/S00_DEVICE_VALIDATION.md` and `reports/S00/device-01/`.

```bash
python3 scripts/generate_long_gb18030_fixture.py
python3 tools/suxin/scripts/prepare_resources.py
python3 tools/suxin/scripts/inspect_runtime.py
python3 scripts/generate_xcode_project.py --check
open eBOOK.xcodeproj
```

Choose the shared **eBOOK** scheme and an iPhone simulator, then Run. Product →
Test runs unit and UI tests. For the complete reproducible CI flow:

```bash
python3 tools/suxin/scripts/ci_integration.py --scope all
```

The script uses installed Xcode (prefers `/Applications/Xcode_16.4.app` when
available), boots an installed simulator and builds without signing. The real Files
test uses original TXT/EPUB fixtures in the observed system LocalStorage provider,
outside the reader container; other fixture-driven reader tests use App Documents.
It runs unit/UI tests and archives an unsigned arm64
Release App. The `integration` scope runs eighteen native frontend, real-graph,
PCM-playback, state/cache and production-boundary methods; `frontend` checks the author oracle
alone; `picker` performs actual TXT/EPUB selection and cancellation (two methods);
`reading` runs the five pagination/migration methods, eight reading/help UI methods
and the existing voice/rate persistence UI method, then an unsigned arm64 archive.
Only allowlisted JSON/log evidence and bounded original-fixture UI diagnostic
and requested mode/theme screenshots are uploaded by S02B CI. Model-containing
App/IPA/WAV files are not public artifacts. No tool installation or paid API.

`scripts/generate_xcode_project.py` recreates the checked-in project with Python
stdlib; use `--check` to verify it matches the sources. Recreate small original
fixtures with `python3 scripts/generate_small_fixtures.py`.

## Use

On the bookshelf, **书架设置** replaces the technical TXT-encoding toolbar
menu. Choose **上下滚动** or **左右翻页** before opening a book. Bookshelf appearance
has its own system/normal/warm/night setting. The reader's existing theme control
stays inside 阅读设置 and controls only the book; the two colors are independent.
Legacy preferences keep vertical scrolling and a system-following bookshelf.
In horizontal mode, tap the left third for the previous page or the right third
for the next, alongside the existing swipes. Centre taps do not turn pages.

The reader opens with only the text and a subtle **⋯** in the lower-right corner.
The entry has no white background/border and adapts to light, warm and dark themes.
Tap it for one bottom row of back, speech, TOC and typography icons, with the
progress slider underneath. Its visible dot is small, with a full-size transparent
drag target. The ellipsis on that lower row closes the controls
to keep reading. Body taps and scrolling do not open it. Controls overlay the text
without resizing the reading viewport. The 44-point entry remains accessible.
Open 朗读 from that panel for playback; 收起 keeps ongoing speech running.
Voice and rate remain in 阅读设置. Returning from these sheets hides the controls.

The first-visit tutorial can be skipped immediately; replay **新手教程** from the
bookshelf settings. Its local animated examples cover import, page modes, reading
controls and speech; Reduce Motion uses static artwork. **意见反馈** in the same
menu offers the existing public contact email, copy-email and personal homepage.

Tap **导入书籍** and choose a local TXT or EPUB through Files. TXT defaults to
BOM/strict UTF-8/UTF-16 heuristics/legacy-encoding detection. A byte stream can be
valid in multiple encodings; automatic detection cannot prove the author's intent.
For an ambiguous file, resave it as UTF-8 before import. Decoder APIs retain all
five supported encoding variants.

Open a book, scroll, use the searchable TOC, or drag reading progress. Reading
settings include Dynamic Type-aware font size, line spacing and light/warm/dark
themes. TXT TOCs use detected chapter headings; files without detected chapters
retain continuous reading with progress navigation.

Listening has separate saved progress. Use play/pause, previous/next text block
or chapter, voice selection and rate. **从当前阅读位置开始朗读** explicitly moves
listening to the reading anchor. Apple speech stays local; install/download a
Mandarin voice through iOS accessibility settings if none is present. Choose
**苏心** in 阅读设置 for native Mandarin synthesis and its separate
0.5–2.0× rate. English or unsupported-character spans explicitly use Apple speech;
the playback panel displays that fallback. Model/resource failures show an error
and let the user select system speech. No book
body is sent by this application to a cloud TTS service.

## Storage, safety and limits

- User-selected files are security-scoped, copied and parsed off the main actor.
  Failed imports leave no partial book. Removing a book deletes only its app copy.
- Text is indexed in `content.utf8` and read by byte range in blocks of at most
  1,600 UTF-16 units. A moving window of at most 12 native rows bounds both
  rendering and the accessibility tree; scrolling shifts that window while
  preserving the absolute reading anchor. Import may
  transiently decode the bounded source file; the reader does not keep the full
  novel in a Text view or decoded-text cache.
- TXT limit: 32 MiB. EPUB compressed limit: 64 MiB, total declared expansion:
  96 MiB, maximum 4,096 entries; XML/image resource limit: 8 MiB.
  Raster illustrations are checked before decoding (40 MP / 16,384 pixels per
  dimension) and displayed as thumbnails of at most 1,600 pixels.
- EPUB 2 NCX and EPUB 3 nav/spine, fragment navigation, inline text and local
  PNG/JPEG/GIF illustrations are supported. Rendering is reflowed native text,
  not CSS/browser layout; tables, complex typography, SVG, audio/video and
  fixed-layout books have reduced fidelity. Encrypted resources/DRM, ZIP64,
  multi-volume archives, traversal, entities and unsupported spine formats are
  rejected. There is no general ZIP import.
- Reading saves a text-block/fraction anchor; restoring after a typography or
  Dynamic Type change is approximate within that block. Listening saves UTF-16
  position. Apple may repeat a word; Suxin commits completed short audio clauses
  only, so process termination can repeat the current clause. Pausing/resuming
  within the same process retains the audio player's frame position.
- Audio background mode, spoken-audio session, interruption/route handling and
  lock-screen play/pause/chapter commands are implemented. Physical lock-screen,
  calls and Bluetooth behavior require device validation; simulator state tests
  cannot establish those results. Audio has no trustworthy precomputed duration,
  so the lock-screen time-seek command is disabled; text/chapter seeking is in-app.
- Suxin uses one background ORT session, a queue of at most three PCM buffers,
  at most two prefetched clauses from one next text window, and a 64 MiB
  App-private cache. Identities contain model/frontend hashes, text digest, voice
  and rate. Cache files contain derived book audio and are excluded from backup;
  deleting App data removes them. There is no cloud provider or vendor credential.
- Resource hashes and author/pypinyin license declarations are bundled. Full
  model/data/static-runtime distribution clearance is incomplete; see
  [the notice status](tools/suxin/NOTICE.md).47.1's limited owner trial was approved;
  full public-distribution clearance remains separate from that internal approval.

## Evidence and review

See `STATUS.md`, `reports/S00_DELIVERY.md`, `reports/S00_TEST_RESULTS.md` and the
S00 native iOS Actions run. Build/test evidence is tied to the run's exact commit.
Never infer device success from simulator results. S02B requires independent
audit before a new internal TestFlight build; do not self-merge.

## Product boundary

- iOS only; native SwiftUI application.
- User-imported books only. No built-in catalog, scraping, redistribution, or bundled copyrighted books.
- Initial formats: EPUB and TXT, including common Chinese encodings.
- Reading and listening are the only primary workflows.

## Codex handoff

The currently authorized task is [S02B — Suxin iOS integration](tasks/S02B_SUXIN_IOS_INTEGRATION.md).
Use [the current handoff](tasks/CODEX_HANDOFF_S02B.md) and [workstream boundaries](docs/TTS_WORKSTREAMS.md).
S00 reports remain historical evidence for the reader baseline.

## Test data

Read [docs/TEST_DATA.md](docs/TEST_DATA.md). Generate the large original GB18030 test book locally with:

```bash
python3 scripts/generate_long_gb18030_fixture.py
```

The generated file is written under `.local-test-data/`, which is ignored by Git. Do not commit full copyrighted novels or user-imported commercial books.
