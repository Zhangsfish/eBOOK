# Actual English store capture follow-up

Owner2026-11-29 requested a real English interface, a new build and English
promotional images whose native app UI is also English. The current task is
tasks/OWNER_ENGLISH_LOCALIZATION.md, on the existing S02B branch/PR12.

This folder contains only original English fixture books and capture tooling.
It never rewrites screenshot text or changes the shipping reader to make a scene.
The capture runner requires an explicit frozen reader SHA, verifies that checkout
is clean, builds1.0(53.1) unsigned Release with DEBUG disabled, and uses the actual
Files picker. The old52.1/Chinese capture remains separate and is not reused.

Files:
- capture/make_fixtures.py and capture/fixtures/: four deterministic original
  English fiction books plus byte/SHA manifest; no commercial text.
- capture/StoreShowcaseCaptureTests.swift: six real English core scenes and one
  unused playback-sheet reference, with actual localized labels and current TOC.
- scripts/capture_english.py: one iPhone16Pro capture, fixed7 outputs, source tree,
  native language, version and actual XCTest result checks; bounded safe failures.

No signing, upload, App Review withdrawal, publication, merge, audio synthesis,
private content or model artifact is authorized by these scripts. Full logs and
simulator paths remain in the disposable runner's private temporary directory.
The old source59e/52.1 is explicitly rejected. A successful local syntax/fixture
check is not a real iOS result. Status: TOOLING_PREPARED / ACTUAL_CAPTURE_NOT_RUN.
