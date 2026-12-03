# Expanded import formats phone trial

**TESTFLIGHT_AVAILABLE / WAITING_OWNER_FEEDBACK.** App Store Connect displays
**1.0 (54.1)** as **正在测试** with 90 days remaining in the existing
Owner iPhone internal group. The group contains one tester.

## Candidate and signing

The owner requested TestFlight delivery for the expanded import formats. The
candidate is eBOOK 1.0 (54.1), compiled from
`f13754ce4cf2703f141851ef7566354a3b94fc17`. The existing signing bridge
`34a57fdf9a3e2a1234ae6f37a334e3168c4db0f6` ran on the standard public macOS runner.
[Signing and upload run](https://github.com/Zhangsfish/lecture-asset/actions/runs/46277970711).

The paired Release archives, resource and signature checks, Apple preflight
validation, and upload passed. The uploaded IPA was 69,234,500 bytes with
SHA-256 `579561391dcf92c5ce8bbfdc8d38501deb7347039ebd6eec6feff4ef3b3d57af`.
Apple reported `VALID / APP_STORE_ELIGIBLE` at 23:39 Beijing time on
November 29, 2026. The build was then added to the internal group.
The App Store preparation draft remains on 53.1.
[Signed upload and group evidence](PHONE_DELIVERY_EVIDENCE.json).

## Build and test evidence

The exact App source passed 56 tests on iOS 18.5 and 56 tests on iOS 26.5, with
zero failures or skips. Both lanes selected and opened original PDF and AZW3
files through the native Files picker, then verified the unsigned arm64 Release
archive. [Native test and archive evidence](KINDLE_DELIVERY.md).

## Owner phone checks

Update from TestFlight, open the bookshelf and confirm that existing books and
positions are still present. Tap **+** to import a PDF with a text layer and a
DRM-free MOBI, AZW or AZW3. Open the book, jump with its table of contents and
try narration. The owner later reported a voice-switching issue on this build.
[Voice playback diagnosis and repair](VOICE_PLAYBACK_REPAIR.md).
