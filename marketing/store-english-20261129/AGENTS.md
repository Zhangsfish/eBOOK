# Actual English store capture follow-up

Owner2026-11-29 requested a real English interface, a new build and English
promotional images whose native app UI is also English. The current task is
tasks/OWNER_ENGLISH_LOCALIZATION.md, on the existing S02B branch/PR12.

This folder contains only original English fixture books and capture tooling.
It never rewrites screenshot text or changes the shipping reader to make a scene.
The capture runner requires an explicit frozen reader SHA, verifies that checkout
is clean, builds1.0(53.1) unsigned Release with DEBUG disabled, and uses the actual
Files picker. The old52.1/Chinese capture remains separately identified for the
Chinese art and is never used as the English native interface.

Files:
- capture/make_fixtures.py and capture/fixtures/: four deterministic original
  English fiction books plus byte/SHA manifest; no commercial text.
- capture/StoreShowcaseCaptureTests.swift: six real English core scenes and one
  unused playback-sheet reference, with actual localized labels and current TOC.
- scripts/capture_english.py: one iPhone16Pro capture, fixed7 outputs, source tree,
  native language, version and actual XCTest result checks; bounded safe failures.
- scripts/prepare_inputs.py: matches actual tested source, version, language,
  fixture hashes and PNG hashes, then maps distinct native captures per locale.
- captures/: actual7 English Release PNGs and6 preserved Chinese originals,
  INPUTS.json and safe combined provenance with separate52.1/53.1 source versions.
- output/: ignored local delivery,24 PNGs/2 contact sheets/HTML/ZIP and validation.
  Parent showcase renderer is shared; no existing output is overwritten.

No signing, upload, App Review withdrawal, publication, merge, audio synthesis,
private content or model artifact is authorized by these scripts. Full logs and
simulator paths remain in the disposable runner's private temporary directory.
The old source59e/52.1 is explicitly rejected. A successful local syntax/fixture
check is not a real iOS result. Actual subsequent capture46233681449 isPASS:1/1,
7 English PNGs, frozen Appc0c0a3a, tooling0ce04b1, unsigned Release1.0(53.1).
The actual App regression46233559212 is21/21 on18.5 and26.5 plus arm64 archives.
Status: OWNER_REVIEW_PENDING / READY_FOR_AUDIT / NOT_UPLOADED. See
reports/S02B/english-localization/DELIVERY.md. Earlier TOOLING_VALIDATION.json
is the retained local pre-CI snapshot, not current Xcode evidence.

## Release remediation preparation

tasks/OWNER_RELEASE_REMEDIATION.md now authorizes the agent-side fixes and phone
delivery. The runner accepts exact --reader-sha plus --device iphone16pro,
ipad13m4 or both. It records the actual requested simulator/runtime, source tree,
English method result and7 original captures per device. No earlier success is
inherited by a new source/device. Its default53.1 is an unsigned simulator label,
not the eventual signed upload number.

The existing capture workflow adds dispatch and retains its own-file-only branch
push entry. Empty reader_sha pins the actual workflow github.sha, with strong
checkout/clean-source checks. Root alone commits/triggers/downloads/accepts actual
results. New iPad preparation is NOT_RUN until that execution is recorded.
Review sample generator and short phone/recording card are under
reports/RELEASE/2026-11-29/remediation/; generated media remains local or, for the
explicitly authorized original-book ZIP only, under docs/app/review/.
