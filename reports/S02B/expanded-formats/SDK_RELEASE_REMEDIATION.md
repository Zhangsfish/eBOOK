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

The existing-runtime regression and the owner's 55.1 trial apply to those
versions. The source-built candidate has a separate test, signature, and Apple
processing record. The existing signing bridge exports signed apps through
Apple's cloud signing. It has no verified keychain identity for signing the
source XCFramework. The source-built candidate requires that identity or a
validated source integration that does not consume a separate binary SDK.
No replacement was selected for App Review in this round.
