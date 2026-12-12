# Project Status

## Reader 1.1 · December 13, 2026

- **TESTFLIGHT_AVAILABLE / WAITING_OWNER_FEEDBACK**. The existing owner group
  has **1.1 (67.1)**, built from `132049b1da5b526af13f57b887b25322826db67e`.
  iOS 18.5 and 26.5 each passed 141/141. The signed SDK regression passed
  111/111. Apple returned VALID, APP_STORE_ELIGIBLE and IN_BETA_TESTING.
  [Review, evidence and remaining phone checks](reports/S02B/reader-1.1/DELIVERY.md).
- No App Review submission or public release of 1.1. The existing 1.0
  storefronts and open China mainland AIGC item are unchanged.

## Expanded imports branch

- **APP_STORE_LIVE_US_AND_CN / CHINA_AIGC_OPEN**. The owner authorized manual
  release of **1.0 (63.1)** on December 6. App Store Connect showed
  **Ready for Distribution** and both storefronts **Available**. Apple's
  public storefront pages returned HTTP 200 and regional lookup identified
  version 1.0 for Apple ID 6838578846 in both markets. The China mainland
  ICP exception was approved and the security assessment declaration is
  active. The AIGC declaration remains open.
  [Release evidence](reports/S02B/expanded-formats/SDK_RELEASE_REMEDIATION.md).
- **APP_REVIEW_SUBMISSION_HISTORY**.
  The owner approved **1.0 (63.1)** for App Review on December 2. App Store
  Connect reported one submitted iOS item and showed **Waiting for Review**.
  The existing US storefront and manual release settings were confirmed.
  The private reviewer attachment contains original Chinese and English test
  books and the owner's 55.1 iPhone demo.
- **SDK_SIGNATURE_VERIFIED / TESTFLIGHT_AVAILABLE**.
  Apple confirmed eBOOK **1.0 (63.1)** is `VALID`, `APP_STORE_ELIGIBLE` and
  `IN_BETA_TESTING` in the existing owner group on December 1 at 06:16 Beijing
  time. The owner-authorized Apple Distribution identity signed the source-built
  SDK. The signed build from `ba82ecf9f1a435af48d4d85aeacc35e55cfb3a5a` passed
  all 91 iOS 26.5 tests, Release export and signed-package privacy audits.
  [Release evidence](reports/S02B/expanded-formats/SDK_RELEASE_REMEDIATION.md).
- **OWNER_TRIAL_ACCEPTED / REVIEW_ATTACHMENT_PREPARED**. The owner confirmed
  the 55.1 phone trial and authorized App Review on November 30. The supplied
  iPhone video was compressed and verified locally. The recording and compressed
  attachment are kept in ignored local storage. The recording was later
  attached to the 63.1 App Review submission with its original build labeled.
  The actual signed 55.1 SDK audit reports `public_status: BLOCKED`, including
  the unavailable exact Protobuf privacy manifest and unverified supplier
  signature. The review submission uses the replacement build 63.1.
- **VOICE_REPAIR_VERIFIED / TESTFLIGHT_AVAILABLE**.
  Apple confirmed signed eBOOK **1.0 (55.1)** in the existing owner group and
  `IN_BETA_TESTING`. The owner's 54.1 phone report identified a
  live voice selection problem and excessive system-voice fallback. Tested
  repair `401ff88fbb2a905e1a296aec071bb2b27629c2d4` passed 91/91 on both
  simulators, including actual voice switching, PCM, and Release archives.
  [Repair and tests](reports/S02B/expanded-formats/VOICE_PLAYBACK_REPAIR.md).
- Previous **1.0 (54.1)** was delivered in the Owner iPhone internal group.
  The owner reported the voice behavior on this build.
  [Phone delivery](reports/S02B/expanded-formats/PHONE_DELIVERY.md).
- **READY_FOR_AUDIT**. MOBI/AZW/AZW3 tested at
  `f13754ce4cf2703f141851ef7566354a3b94fc17`. iOS 18.5 and 26.5 each passed
  56/56, including actual AZW3 and PDF selection in Files and unsigned Release
  archive verification. [Current evidence](reports/S02B/expanded-formats/KINDLE_DELIVERY.md).
- [Owner task](tasks/OWNER_EXPANDED_FORMATS.md) on
  `codex/expanded-book-formats` and [draft PR14](https://github.com/Zhangsfish/eBOOK/pull/14).
  Adds local ebook/document imports from the 53.1 reader source line. The
  App Store draft described below remains on 53.1.
  The pre-Kindle 49/49 proof remains in
  [initial format delivery](reports/S02B/expanded-formats/DELIVERY.md).

## Current owner task — phone candidate available (2026-11-29)

- **TESTFLIGHT_AVAILABLE / WAITING_OWNER_FEEDBACK / PUBLIC_READINESS_BLOCKED /
  NOT_RESUBMITTED / NOT_LIVE**. [Owner task](tasks/OWNER_RELEASE_REMEDIATION.md),
  [actual delivery and evidence](reports/RELEASE/2026-11-29/remediation/DELIVERY.md).
  **1.0(53.1)** is actually available to the existing owner group. Compiled/tested
  App `06c10399132e8bc82845345b22bc0e656baea417`; bridge
  `34a57fdf9a3e2a1234ae6f37a334e3168c4db0f6` / run46254895528 SUCCESS,
  Apple VALID / APP_STORE_ELIGIBLE and actual group row “正在测试”.
- Actual iOS18.5/Xcode16.4 and iOS26.5/Xcode26.6 each21PASS/0FAIL/0SKIP;
  arm64 archives/6 model resources/2 notices/3 privacy categories/4 localization
  tables PASS. Final IPA/reference consistency verified. New neural synthesis,
  physical upgrade/function/long listening/video are NOT_RUN, pending owner.
- App SystemBootTime declaration, package assertions and truthful privacy policy
  are repaired. SDK exact-source Abseil manifest is included; SDK public status
  stays BLOCKED for unverified supplier signature, exact Protobuf/ORT materials
  and Apple recognition. No substitute or model change.
- Actual ASC53.1 selected, bilingual original samples/accurate Review Notes and
  EN description saved; six iPhone screenshots accepted in each locale. English
  iPad complete capture remains BLOCKED_CAPTURE; actual final TXT selection/import
  outcome is unconfirmed. All capture failures are retained.
- Old52.1 review submission remains Removed; current version is Prepare for
  Submission with MANUAL selected, no new Add for Review. China applicability /
  AIGC/security materials remain unresolved; China+US target is not achieved.
- [Phone/real recording card](reports/RELEASE/2026-11-29/remediation/PHONE_TEST_AND_RECORDING.md).
  Stop feature development, duplicate uploads and resubmission pending owner
  feedback/video. Existing PR12; do not merge or claim public release. Release
  pitfalls skill remains deferred until actual public release/region verification.

## Retained English implementation step —2026-11-29

- READY_FOR_AUDIT / UNSIGNED_BUILD_VERIFIED / NOT_UPLOADED: [task](tasks/OWNER_ENGLISH_LOCALIZATION.md), existing PR12/branch.
  Owner requests actual English UI, rebuild and English-native store screenshots.
  Preserve Chinese and current book/model/state behavior. Actual c0c0a3a/1.0(53.1):
  iOS18.5/26.5 each21PASS/0FAIL/0SKIP, unsigned arm64/4 localized tables PASS;
  actual English Release capture1/1/7PNGs PASS. [Delivery](reports/S02B/english-localization/DELIVERY.md).
  English store art now uses real English UI; Chinese art hashes preserved.
  That implementation step left52.1 untouched; the later withdrawal is above.
  No English signed upload, merge or release.

## Historical first release — submitted2026-11-28, withdrawn2026-11-29

- **Historical SUBMITTED / WAITING_FOR_REVIEW / CHINA_PENDING / NOT_LIVE**. [Task](tasks/APP_STORE_FIRST_RELEASE.md), [actual record](reports/RELEASE/2026-11-28/RELEASE_STATUS.md). Later owner-authorized withdrawal is now current above. No App/model changes or merge.
- Actual Apple receipt and submission details verify **1.0(52.1), Waiting for Review**, submitted2026-11-28 23:48 Asia/Shanghai,1 item. Exact compiled source59e68cf42d7e0b42eb637e59cc6049281c24577d; existing public signed/upload evidence preserved.
- To enter review, China was temporarily excluded and USA retained. **MANUAL release** remains. Target final regions remainChina+US; no public release or China eligibility claimed. The old no-withdraw instruction was superseded only for the explicitNov29 withdrawal; no duplicate upload or release.
- Earlier China-selected Add for Review attempt was blocked by security proof/report andAIGC declaration/filing; removing China cleared validation and actual Submit for Review completed. No false declarations or invented numbers. Per-App Apple support case remains submitted/reply pending.
- Both phone/tablet original screenshots, Chinese/English metadata/privacy URLs, review contacts/original samples are saved; age4+ without runtime age mechanism. Suxin MIT weight/inference permission and accessible notices/source links preserved. Focused18.5/26.5/iPad each2/2 and strict6+2 archive evidence retained; no new full-suite/physical test claim.

## Current delivery — TestFlight50.1, waiting for EPUB phone retry (2026-11-28)

- **WAITING_OWNER_FEEDBACK — 0.1.0(50.1) available**. [Task](tasks/S02B_EPUB_COMPATIBILITY.md), existing PR12/branch. The EPUB import repair is delivered through the existing direct owner-internal path. [Phone update](reports/S02B/epub-compatibility/PHONE_DELIVERY.md).
- Local diagnosis: ZIP CRCs pass, but one spine page has an unclosed HTML `br` void tag. Generic bounded void-tag repair preserves content and the XML/entity/path/CRC/size limits. Private book/corrected copy stay local/ignored; only14 original fixtures enter Git/CI.
- Exact readerdfbcc0f9204a47960e16bb4a3270c9811a7da697: actual18.5/26.5 each11PASS/0FAIL/0SKIP, exact method sets and unsigned arm64/6+2 PASS. [Test report](reports/S02B/epub-compatibility/DELIVERY.md).
- Bridge8a27770/run46044956972: paired executable baseline/static-link/resource checks PASS; Apple accepted01:54:45Beijing and returnedVALID/INTERNAL_ONLY/existing-group/IN_BETA_TESTING at01:57:00 on2026-11-28. Prior49.1 retained.
- Owner must retry the original file on the phone; this private iPhone result remainsNOT_RUN. **Stop development/uploads and wait for feedback.** No merge/public release or other-workstream changes.

## Retained delivery — TestFlight49.1 (2026-11-27)

- **WAITING_OWNER_FEEDBACK**: [task](tasks/S02B_READER_HELP.md), existing PR12/branch. **0.1.0(49.1) is available** to the existing owner group. Bottom icon row/small progress dot, skippable/replayable tutorial and bookshelf feedback are delivered. [Phone update](reports/S02B/reader-help/PHONE_DELIVERY.md).
- Owner explicitly requests direct internal phone testing after focused real validation, without another web review for this scope. Preserve Suxin and existing privacy/progress; no merge/public release or other workstream changes.
- Exact reader1619c200ed7552be5687c4446240daefe676fb4c: actual18.5/26.5 each14PASS/0FAIL/0SKIP and unsigned arm64/6+2 PASS. Actual bridgeba2c441/run46017595137 verifies paired archives and AppleVALID/INTERNAL_ONLY/existing-group/IN_BETA_TESTING at22:43:46Beijing. [Test report](reports/S02B/reader-help/DELIVERY.md).
- Preserve48.1 and all earlier results/failures. New phone installation/upgrade, touch/VoiceOver and owner acceptance remain pending. **Stop development/uploads pending feedback.** [Current scope memory](reports/S02B/reader-help/AGENTS.md)

## Current delivery — TestFlight 48.1, waiting for phone feedback (2026-11-27)

- **APPROVED_FOR_OWNER_BETA** for owner-requested copy and side taps. [Independent review](reports/S02B/owner-polish/INDEPENDENT_REVIEW.md) · [Delivery evidence](reports/S02B/owner-polish/DELIVERY.md).
- Approved/tested `03fe0237462f0af0595d47c455c7e5756d6cbd97`; delivery2d3be5e has identical eight build inputs. Independent review verified actual18.5/26.5 logs and artifacts: each10PASS/0FAIL/0SKIP, unsigned arm64 and6+2 resources. No App blocker identified for owner trial.
- **WAITING_OWNER_FEEDBACK**. The approved reader is available as **0.1.0 (48.1)**. Apple read back `VALID`, `INTERNAL_ONLY`, unexpired, existing Owner iPhone linkage and `IN_BETA_TESTING` at 19:38:08 Beijing. [Phone delivery](reports/S02B/owner-polish/PHONE_DELIVERY.md)
- Bridge `e0a122b499ef417fba032e58cb1181594634a08a` verified matching executable digests with and without a link map, then the existing static-link and 6+2 resource checks. [Actual upload run 45991125943](https://github.com/Zhangsfish/lecture-asset/actions/runs/45991125943)
- App work is frozen pending actual 48.1 phone feedback. The owner liked the voice on 47.1. Device experience on 48.1 is pending.

## Delivered owner trial — retained evidence

- Decision: **APPROVED_FOR_OWNER_BETA**. R1–R3 CLOSED; reviewed reader `6469489062e6b91d743295cc2c08320334dbbf17`, delivery `ca640cd1f982b71927c7db2138150ff657cfdb11`. Actual iOS18.5 and26.5 each55/55; original device entry/6+2 resources verified.
- **WAITING_OWNER_FEEDBACK:** [owner trial delivery](reports/S02B/OWNER_PHONE_TRIAL.md), **0.1.0（47.1）**. [Independent review and stop rules](reports/S02B/REVIEW_AND_OWNER_TRIAL_20261127.md). Feature development remains frozen.
- Existing eBOOK-only bridge `a866cd83c342e3652555080de949ca47ac1349e0`, [actual run45933165856](https://github.com/Zhangsfish/lecture-asset/actions/runs/45933165856), delivered the approved reader. Bounded packaging removes only a proven-unused framework; the compiled executable and6+2 resources remain intact.
- `TESTFLIGHT_AVAILABLE=YES`: Apple read back47.1 VALID/INTERNAL_ONLY/unexpired, the existing Owner iPhone group and IN_BETA_TESTING at2026-11-27 11:21:56 Beijing.39.1 retained; owner installation/upgrade is still NOT_RUN, not inferred from availability.
- Owner's later qualitative voice feedback is positive. Latency/background/thermal/upgrade measurements remain unreported; do not promote the sound comment into those results.
- After owner accepts core use, end this MVP implementation round and freeze the usable version. Only actual owner-reported/core defects reopen fixes. No extra feature, model switch or generic optimization.
- PR #11 / #7 / Android remain separate. No self-merge or public App Store release.

## Previous delivery snapshot (retained; current READY task above supersedes its stop/freeze wording)

- Current owner decision (2026-11-25): two independent conversations share this repository; Suxin ships first and model training targets a later version.
- Current branch/task: `codex/s02b-suxin-ios-integration` / [S02B — Suxin integration](tasks/S02B_SUXIN_IOS_INTEGRATION.md).
- State: **READY_FOR_AUDIT — Files verified; remaining BLOCKED_QA / physical BLOCKED_ENV**.
  App Sources `6d9339b31da7acd614971037c2e9151e493bdc48`, frozen since16fe15d.
  Complete7ff918a results:18.5/45769244490 is42PASS/0FAIL/0SKIP;
  26.5/45769249483 is41PASS/1FAIL/0SKIP. Real TXT/EPUB selection/cancel, all six UI,
  native Suxin12 and long-reader checks pass in both complete runs. Actual unsigned
  arm64 Release archives verify6 model files and2 exact-source runtime notices.
  The26.5 failure is Apple speech sawRange at line184 after finished was observed.
  One clean recheck565bae0/45771793206 ended with6 UI PASS plus1 EBookTests
  startup error record (signal abrt before XCTest connection); unit/native methods
  and archive NOT_RUN in that attempt. This is not a completed42-method suite or
  a successful Apple-callback recheck. No further rerun; unique cause remains unknown.
  Preserve all prior failures and the18.5 partial timeout. Independent distribution
  review and physical first sound/p95/long listening/thermal/battery remain pending.
  No new signed/TestFlight build; old39.1 is unchanged. Stop for independent audit,
  do not self-merge, upload before review, or start another feature/model task.
  [Files follow-up](reports/S02B/FILES_IMPORT_FOLLOWUP.md) and
  [canonical report](reports/S02B_SUXIN_IOS_INTEGRATION.md).
- Coordination: [docs/TTS_WORKSTREAMS.md](docs/TTS_WORKSTREAMS.md). Later-version model work: [PR #11](https://github.com/Zhangsfish/eBOOK/pull/11), `codex/s02a4-teacher-student-tts`; first release does not wait for it.
- Reader baseline: main `83fa0d90fd4cd0dbcd791eeb4a3edd53ba985656`; Suxin experiment frozen at PR #7 `eeee1443c1aac561035cf30590ff323c30ccab8a`.
- Current executor: Windows without Xcode or attached iPhone. Existing approved Python tools,
  ordinary free macOS CI and the owner internal-TestFlight signing bridge are available;
  new native/device results are not claimed until actually observed.
- First delivery uses the existing owner internal-TestFlight path after real integration, validation and independent review. No App Store public release is claimed or newly scheduled.

## Historical S00 status (retained for evidence)

The following snapshot predates the current TTS authorization. PR #5 was subsequently merged at `83fa0d90fd4cd0dbcd791eeb4a3edd53ba985656`; its historical do-not-merge wording is not current PR state. S00 details and earlier test boundaries remain as recorded.

- Project: eBOOK — iOS ebook reader
- Current phase: S00 device preparation follow-up; S01 PR #4 remains READY_FOR_AUDIT.
- Current authorized task on this branch: `tasks/S00_DEVICE_VALIDATION.md`.
- GitHub issue: [#1 — S00 reader foundation](https://github.com/Zhangsfish/eBOOK/issues/1)
- Copy-ready handoff: [tasks/CODEX_HANDOFF_S00.md](tasks/CODEX_HANDOFF_S00.md)
- State: `READY_FOR_AUDIT` — owner feedback 2026-11-25: reopen the TOC at the current
  reading chapter with a selected marker, clear stale search and preserve the
  reading anchor. Follow-up: `reports/S00/toc-current-chapter/`.
  Internal `0.1.0 (39.1)`, implementation `7509547a0b62598097ff5f24ca6eb9611455109c`,
  is Apple VALID/INTERNAL_ONLY and available to the existing owner group. Final
  iOS26.5 and iOS18.5 directory scope each2/2 PASS,0skips; the18.5 first-attempt
  AX timeout remains recorded. These focused runs are not the full28-method suite.
  Previous immersive entry available in internal `0.1.0 (38.1)`,
  tested implementation `326c5438794c76a8978c3cdb049b905ace703f66`. iOS18.5:26/26 PASS;
  iOS26.5:25/26, native Files import UI still FAIL. PR #5 remains draft pending
  independent audit/compatibility triage; do not merge. Owner39.1 feedback pending.
- Implementation branch: `codex/s00-device-validation` (isolated from S01).
- Target: native iOS MVP; EPUB/TXT import, UTF-8/UTF-16/GBK/GB18030 decoding, comfortable reading, persistent positions, and local speech baseline.
- Not authorized: App Store submission, paid services, production backend deployment, account/subscription features, or cloud TTS in S00.

The owner requested parallel iPhone installation on 2026-11-24. This branch
prepares a tested device archive and the separately authorized owner-only
internal-TestFlight installation. Original S00's exclusion applied to that earlier
development task; this follow-up does not authorize public release. S01's review HEAD remains
`3bfb4429fe7a42e50df62f4857bcb9909bf00ab3`; S02A remains in its separate
frozen worktree, and this task does not start S02B.

## Measured compatibility profile

The ZIP attachment supplied in the planning conversation was inspected in place. It has not been added to this repository.

- ZIP size: 2,237,474 bytes.
- One inner file: `绝境黑夜.txt`.
- Inner TXT size: 4,439,158 bytes.
- Strict decoding succeeds with both GBK and GB18030.
- Decoded length: 2,301,482 Unicode characters including CRLF line endings; 73,176 lines.
- Header metadata identifies `绝境黑夜` by `滚开` and states progress through chapter 624 plus an afterword.
- Heading formats are heterogeneous; a single `^第N章` expression does not identify every chapter heading.
- ZIP is only a container. S00 supports EPUB/TXT; ZIP import is not required.

These measurements are recorded as a non-text compatibility profile only. The full archive and novel text must not be committed, uploaded, bundled, placed in CI, or copied into reports/logs. Use the reproducible synthetic fixture described in `docs/TEST_DATA.md` for automated and performance testing.

## Handoff protocol
Codex implements only S00, opens a PR to `main`, reports exact tested HEAD SHA and actual build/test results, and stops at `READY_FOR_AUDIT`. ChatGPT independently audits the diff and evidence before any merge or next-stage authorization.

## Owner checks still required
- Update the existing internal TestFlight app to39.1; verify the TOC reveals and
  marks the chapter after reading, closing/reopening and relaunch. Other physical checks
  remain separate in `reports/S00/device-01/DEVICE_CHECKLIST.md`.
- Evaluate premium Mandarin TTS samples and approve any paid API/service in a later phase.

## S00 audit handoff (2026-11-23)
- Complete-suite evidence snapshot: `5714f20c7fce3956b282d04ef10e47d11025b5ae`.
- [Snapshot Xcode run](https://github.com/Zhangsfish/eBOOK/actions/runs/45180857046): Debug/Release simulator builds and 26/26 tests, 0 failures, 0 skips.
- Delivery: [reports/S00_DELIVERY.md](reports/S00_DELIVERY.md); validation: [reports/S00_TEST_RESULTS.md](reports/S00_TEST_RESULTS.md).
- Final delivery HEAD and its own full CI run are recorded in the PR. Later chapter-top/test-navigation fixes are described in reports; do not substitute the snapshot SHA for the final HEAD.
- Physical-device audio/lock-screen/call/Bluetooth validation remains NOT_RUN.
- Repository made public under explicit owner authorization for standard free macOS Actions. No paid runner, merge, release or S01 action.
