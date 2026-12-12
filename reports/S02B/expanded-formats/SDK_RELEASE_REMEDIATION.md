# eBOOK SDK release remediation

The owner accepted the signed iPhone build `1.0 (55.1)` from reader SHA
`401ff88fbb2a905e1a296aec071bb2b27629c2d4`. See
[the 55.1 delivery](VOICE_PLAYBACK_REPAIR.md). The compressed iPhone recording
is 3,122,052 bytes and 68.33 seconds, SHA-256
`2b1ea6788ec63ed66f76a415d605f3c938eff7ac1d244c60e77db1d96c466fb0`.
It is in the ignored local review-video directory. App Review attachment upload
is pending.

## Runtime and privacy materials

The 55.1 XCFramework lacks an Apple SDK code signature and a Protobuf privacy
manifest. The same-version source candidate uses ORT 1.28.2 at
`33ca9628233dc8f002435e868d4c2e9f82766ca1` from the source fork and the fixed
CMake dependencies. The candidate build requests the full ONNX CPU runtime
with telemetry disabled and Protobuf lite. It retains the original `.onnx`
model SHA-256 `5dbe3500e7d36835e073dad4f3502a579ae497f62c0a6574c736345237e1e7aa`.

- The [source-variant privacy audit](../../../tools/suxin/privacy/source/README.md)
  records ORT's internal file metadata use under `C617.1`, the patched Protobuf
  lite scope, and the exact upstream Abseil manifest. The ORT and Protobuf
  declarations are maintained by this project for this build configuration.
- The [Apple SDK requirements](https://developer.apple.com/support/third-party-SDK-requirements/)
  cover repackaged Abseil and Protobuf. Apple documents verification of an
  [XCFramework built and signed by the integrator](https://developer.apple.com/documentation/xcode/verifying-the-origin-of-your-xcframeworks).
  The new XCFramework and final app still require signing and package evidence.

## Tests

| Scope | Result | Evidence |
|---|---|---|
| Local build, privacy, and packaging scripts | 10/10 source build contracts, 18/18 privacy tests, 13/13 packaging tests. Default Xcode project check passed. | Windows, existing Python 3 environment |
| Existing runtime compatibility | Real Suxin audio generated. iOS 18.5 and 26.5 each ran 91/91 with zero failures or skips. Both unsigned arm64 Release archives passed. | [a05bad0 build and test run](https://github.com/Zhangsfish/eBOOK/actions/runs/46376432650) |
| First source-runtime build | Native checkout and dependency declaration verification passed. Device framework build failed before simulator or App tests. | [a05bad0](https://github.com/Zhangsfish/eBOOK/actions/runs/46376432785) |
| Source-runtime build with compiler diagnostics | Upstream Apple framework packaging attaches build actions to `onnxruntime`, which was an `INTERFACE` target when `onnxruntime_BUILD_SHARED_LIB=OFF`. CMake rejected those actions. | [c012b23](https://github.com/Zhangsfish/eBOOK/actions/runs/46377417094) |
| Source-runtime retry | Device and simulator static frameworks, patched-lite source verification, C API link and the iOS 26.5 App build passed. Actual simulator audio matched the existing runtime's WAV SHA-256 `4f02c4cb2ec727fbfae4f5645c8024c2136bed93059454ae4c34fef6244a2c88`. The original voice menu assertion failed, resulting in 90/91. The workflow did not run its device archive or package audit after the test failure. | [ef3d2a0](https://github.com/Zhangsfish/eBOOK/actions/runs/46378147632) |
| Existing runtime repeat | Both simulators generated real Suxin audio and passed 90/91. The same voice-switching UI method failed in two different assertions. The run was retried at the identical SHA. | [ef3d2a0 default-runtime run](https://github.com/Zhangsfish/eBOOK/actions/runs/46378147735) |
| Voice test correction | The previous large TXT includes six-digit record numbers that correctly route to Apple voice. The no-fallback test now uses a separate original Mandarin fixture and waits for a distinct on-screen menu row. With the existing runtime, both iOS 18.5 and 26.5 passed 91/91 with real Suxin audio and unsigned arm64 Release archives. | [e727208 default-runtime run](https://github.com/Zhangsfish/eBOOK/actions/runs/46382522059) |
| Source runtime with corrected fixture | Both XCFramework slices and the App built. Actual Suxin audio had the same WAV hash as above. iOS 26.5 passed 89/91, with failures in Apple's system-speech callback test and the voice-menu accessibility test. The archive was skipped by the workflow after those failures. | [e727208 source-runtime run](https://github.com/Zhangsfish/eBOOK/actions/runs/46382521936) |
| Source runtime with independent device audit | iOS 26.5 passed 90/91 and generated the same Suxin WAV. The voice-menu test passed. Apple's warmup produced start, range and finish events. A second synthesizer received no callbacks in the allotted time. The independent unsigned arm64 archive passed. Its SDK audit proved the live ONNX Runtime link, 2,844 Abseil and 1,963 Protobuf link-map symbols and all three SDK privacy materials in the app bundle. | [79b4ab1 source-runtime run](https://github.com/Zhangsfish/eBOOK/actions/runs/46467327288) |
| Existing runtime comparison | iOS 18.5 and 26.5 each passed the 91-method suite. | [79b4ab1 default-runtime run](https://github.com/Zhangsfish/eBOOK/actions/runs/46467327174) |
| Final callback test with the existing runtime | Reader `ba82ecf9f1a435af48d4d85aeacc35e55cfb3a5a` passed 91/91 on both iOS 18.5 and 26.5. Both runs generated real Suxin audio and passed unsigned Release archive checks. | [ba82ecf default-runtime run](https://github.com/Zhangsfish/eBOOK/actions/runs/46482050009) |

## Signing

After the owner's authorization on December 1, Apple issued and read back one
new Apple Distribution certificate. The returned DER, the original CSR public
key and the Apple WWDR G3 issuer were verified. The leaf SHA-256 is
`fc3b5307cee5affbf26a7ddc210dafc5ab4bdc36e5d3fdaaabd8969df1bbf7f8`.
The local recovery material uses Windows DPAPI. The existing signing bridge
holds the protected identity for temporary keychain use during its signing step.
The [certificate run](https://github.com/Zhangsfish/lecture-asset/actions/runs/46479872058)
records issuance and Apple readback.

The Apple callback test now checks a full formal probe on the first utterance.
It records and tries a second genuine utterance only if the first misses the
callback contract. The signing bridge runs the actual regression against the
owner-signed SDK before exporting or uploading the app. Certificate issuance,
SDK and IPA signatures, and Apple processing each have separate receipts.

The [first signed-package attempt](https://github.com/Zhangsfish/lecture-asset/actions/runs/46482150622)
built the pinned SDK and resolved the exact new identity in a temporary macOS
keychain. `codesign` returned a failure before the SDK signing receipt, App
export, or TestFlight upload. The legacy successful iPhone trial is still 55.1.

The macOS signing probe reproduced that failure as `no identity found` despite
the valid keychain identity. Registering the temporary keychain in the user
search list and selecting the exact certificate fingerprint succeeded. The
[completed diagnostic](https://github.com/Zhangsfish/lecture-asset/actions/runs/46498249112)
verified the Apple anchor, team, leaf certificate, secure timestamp and intact
sample contents. The search list was restored and the keychain deleted. These
receipt fields correspond to the small diagnostic XCFramework.

## Signed candidate 1.0 (63.1)

- Reader `ba82ecf9f1a435af48d4d85aeacc35e55cfb3a5a`, bridge
  `a7c20dd7c42486e254970cf9b8a5ba5eb9884d12`. The full XCFramework was signed
  and independently read back with the new Apple Distribution leaf, a secure
  timestamp, the Apple anchor and exact team match. The SDK's original files
  retained their SHA-256 digests. The temporary keychain was removed.
- The signed SDK ran on iOS 26.5 with Xcode 26.6 (`17F113`). All 91 tests
  passed, with zero failures or skips. The real Suxin test WAV matched the prior
  sample checksum. The Device Release archive and the signed IPA passed their
  audits. The signed app carries the host, ORT, Protobuf and Abseil manifests.
  Its executable UUID and code sections matched the audited archive.
- Apple validation and upload passed on the same 68,273,812-byte IPA,
  SHA-256 `1cbbd3e216fddfc5606457516abb0ede07a729e96b584f9f73aeb6af84452009`.
  Apple accepted the upload at 05:45:28 Beijing time on December 1. The
  [upload run](https://github.com/Zhangsfish/lecture-asset/actions/runs/46499024158)
  reached the runner time limit during the processing poll. A separate
  [owner-group readback](https://github.com/Zhangsfish/lecture-asset/actions/runs/46525207095)
  confirmed `VALID`, `APP_STORE_ELIGIBLE` and `IN_BETA_TESTING` in the existing
  internal group at 06:16:26 Beijing time. That run checks the exact 63.1 build
  already accepted by Apple. It did not upload a second copy.

## App Review submission, December 2

- The owner approved 1.0 (63.1) for submission. The documented phone recording
  and detailed acceptance evidence apply to the earlier build 55.1. Reviewer
  notes identify both builds and describe the 63.1 SDK changes.
- The attachment contains the owner's compressed 55.1 iPhone demo and the four
  original review books in English and Simplified Chinese. The ZIP CRC, original
  sample contents and contained video SHA-256 were verified locally. App Store
  Connect displayed the uploaded attachment and retained it in the saved
  draft. The recording and review ZIP are kept out of Git.
- The saved 1.0 draft linked 63.1 and retained manual release. The availability
  summary listed the United States as the sole selected storefront. App Store
  Connect showed one item in the draft, iOS 1.0 (63.1). After submission at
  about 20:52 Beijing time, it showed **1 item submitted** and
  **Waiting for Review**. The private submission identifier is stored locally.
  No public release occurred.
- The 63.1 delivery email reported only ITMS-90725, a future iOS 27 SDK
  requirement starting in April 2027. The existing build was accepted
  and submitted. The supported Xcode and SDK must be checked before a
  future distribution build.
- Apple separately requested an account-holder-signed letter for this app's
  China mainland ICP exception request. The owner signed the letter, and
  Apple Support received it through the case's secure upload link.

## Public App Store release, December 6

- App Review accepted the same **1.0 (63.1)** on December 3. Apple Developer
  Support separately approved this app's China mainland ICP exception that day.
- On December 6 the China mainland storefront was added alongside the United
  States. The security assessment field was saved as **No** for the tested
  on-device playback app. App Store Connect showed that declaration as **Active**.
- The owner authorized manual publication with both storefronts selected.
  The version changed to **Ready for Distribution**. The United States and
  China mainland each moved from **Processing to Available** to **Available**.
  The public App Store pages each returned HTTP 200 for the exact app ID,
  and the regional Apple lookup returned version 1.0 for that ID in both stores.
  [United States](https://apps.apple.com/us/app/ebook-reader-lab/id6838578846) ·
  [China mainland](https://apps.apple.com/cn/app/ebook-reader-lab/id6838578846).
- The AIGC declaration showed **Missing Info** beforehand, and Apple's version
  page still displayed the AIGC notice after release. The actual public
  availability is recorded separately from that open declaration. No new
  software build was needed for the release.
