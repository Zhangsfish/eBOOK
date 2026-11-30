# Voice playback follow-up after 54.1

## Owner report and diagnosis

On the installed 54.1 build, the owner reported that some voice choices did
not take effect and that playback announced system speech with Suxin selected.
The 53.1 and 54.1 archives contain the same validated Suxin ONNX model
(`5dbe3500e7d36835e073dad4f3502a579ae497f62c0a6574c736345237e1e7aa`). The 54.1
router sent the complete outer request to Apple when any unit was unsupported.
A word such as `Play` could therefore change the voice for the Mandarin around it.
An unresolvable explicit Apple voice ID also fell through to automatic selection.

## Repair

- Switching voice or the active rate while playing restarts at the latest
  listening offset. Changing either while paused preserves the pause. The
  generation guard rejects callbacks from the previous request.
- Suxin retains supported Mandarin. Apple receives the unsupported spans,
  with offsets mapped back to the same source text. The next supported span
  returns to Suxin. Context still supplies pronunciations for aligned segments.
- The voice picker refreshes from the iOS catalog and distinguishes language
  and quality. An unavailable saved voice is marked and produces a selection
  error when requested. Playback shows the voice started by the active provider.
- The settings sheet keeps its editable preferences separate from live
  listening progress so playback callbacks do not refresh the open picker.

## Verification

Local Windows checks passed for Xcode project generation, 230 bilingual strings,
13 packaging tests, and 28 Kindle decoder checks. The
[first iOS run](https://github.com/Zhangsfish/eBOOK/actions/runs/46353254186)
at `b8321cde1b07633a65311cbd5bdcdf874508c8b1` passed 91/91 on iOS 18.5.
iOS 26.5 passed 90/91. It produced real Suxin audio, but XCTest could
not compute the activation point of the default-voice option during playback.
The settings isolation and a tap on the actual visible option frame address
that path in the follow-up run.
The [follow-up iOS run](https://github.com/Zhangsfish/eBOOK/actions/runs/46355284784)
tested `401ff88fbb2a905e1a296aec071bb2b27629c2d4`.

| Simulator | Xcode | XCTest | Unsigned Release | Artifact |
| --- | --- | --- | --- | --- |
| iPhone 16 Pro, iOS 18.5 | 16.4 (16F6) | 91 passed, 0 failed, 0 skipped | arm64 verified | 15348149303 |
| iPhone 17 Pro, iOS 26.5 | 26.6 (17F113) | 91 passed, 0 failed, 0 skipped | arm64 verified | 15347944479 |

Each run actually switched from Suxin to Apple and back with playback active,
changed rates twice, and checked the separate reading anchor. Native tests
produced Suxin waveforms and confirmed nonzero PCM playback before routing the
English fragment and resuming Suxin. The mixed-span test uses a recording stub
for the English request. Separate tests verify real Apple voice callbacks and
the Apple leg of the UI switch. Both archives verified the same model hash
reported above, Kindle resources, and bilingual strings.

The input text in regression tests is original. Physical-phone audio and the
owner's imported book remain device checks. The existing
[signing bridge run](https://github.com/Zhangsfish/lecture-asset/actions/runs/46356869164)
uses the exact tested revision.

## Signed candidate

Apple accepted **1.0 (55.1)** and reported `VALID / APP_STORE_ELIGIBLE` at
13:15 Beijing time on November 30, 2026. Release archives, signed export,
resource verification and Apple preflight passed. The verified IPA was
69,251,278 bytes and had SHA-256
`749979a71d5d69d23a8cc494eda67140dacdc5413cf611f90b1e2f4182a17582`.
The [owner group delivery run](https://github.com/Zhangsfish/lecture-asset/actions/runs/46359487400)
used bridge `015071031d9760343a445485462aed6f2749b785`. Apple confirmed the
existing internal group relationship and `IN_BETA_TESTING` at 13:26 Beijing
time on November 30. Build **55.1** is available in TestFlight. On November 30,
the owner reported that their 55.1 iPhone trial had no issues and authorized
submission of this build. The provided iPhone recording shows PDF import,
reading settings and Suxin narration. This is owner acceptance and a short
recorded demonstration. Long-duration, thermal and every-voice checks were
outside the evidence provided.
