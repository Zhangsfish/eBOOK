# eBOOK Reader Lab 1.1

The December 13 owner request covers a visual refresh and reliability review of
the live 1.0 (63.1) reader. Base cf5c33081404b08713a2cbbe403dc4ce884aa566.
The existing eBOOK branch and owner bridge are independent Git checkouts.

## Changes for readers

- The shelf gives the last successfully opened book a single highlighted row.
  Its pointer is a local book UUID. The other books retain their import order.
  The covers are generated landscapes keyed by the existing fingerprint, with
  no request for artwork or metadata. Search by title or author appears with
  five or more books. The bottom player links back to its book.
- The shelf and book retain separate themes. The book keeps its corner
  ellipsis. The bottom controls show the live chapter, a smaller thumb and a
  percentage. Internal storage block counts are only used in UI automation.
  The player adds direct access to voice and speed. The original settings path
  remains available. Voice changes no longer trigger text layout.
- Both layouts share a 700 pt text width limit on larger screens. Image-only
  books omit speech controls. Vertical comics use the viewport height.
- The existing on-device speech model and normal local document import remain
  unchanged in scope. No new framework, cloud operation, app permission,
  storefront change, public submission or model download in the app.

## Reliability review

| Failure mode | Remedy and verification target |
|---|---|
| Seeking within a short book or returning to listening position landed at the start of a storage block | Restore by UTF-16 position, respect grapheme boundaries and apply the slider change on release. Verify one-block text, emoji and final pages. |
| A short last chapter could snap back to an earlier chapter | Keep vertical scroll space for a direct seek and the next virtual window. Verify by selecting the last chapter and checking its name and progress. |
| End-of-book progress and the first visible character conflict | Store optional end visibility independently. Older records decode with this field absent. Preserve the source character on reopening. |
| A stale interruption event could resume playback on speaker or in another book | Tie automatic resume to the interrupted playback. Invalidate it on route loss, pause, seek, close or switch. Deferred system utterances wait for an explicit resume. |
| Reading ahead could stop the current utterance | Treat only a foreground read failure as fatal. Skip illustration ranges before opening text. Exercise a run of 1,024 placeholders. |
| Per-word EPUB IDs fragmented prose, repeated artwork consumed space, repeated spine entries multiplied decompression | Preserve actual TOC fragment targets. Reuse the first decoded archive resource by path and budget total spine reads. Existing user imports remain intact without reindexing. |
| A damaged saved offset or inconsistent index could reach a renderer | Clamp saved progress, validate ranges, paths and text lengths, and decode the index away from the main actor. |

## Build and verification

The final reader source is [132049b1da5b526af13f57b887b25322826db67e](https://github.com/Zhangsfish/eBOOK/commit/132049b1da5b526af13f57b887b25322826db67e).
A first pass at 98f83a9 was superseded by the short-chapter and illustration
corrections. Cancelled duplicate runs are excluded from the results.

| [Full suite](https://github.com/Zhangsfish/eBOOK/actions/runs/48998227130) | Simulator, Xcode | XCTest | Long-book peak RSS | Cold WAV | Normal RTF |
|---|---|---|---|---|---|
| [iOS 18.5](https://github.com/Zhangsfish/eBOOK/actions/runs/48998227130/job/150708424027) | iPhone 16 Pro, 16.4 (16F6) | 141/141 | 363.9 MiB | 2.071 s | 0.0422 |
| [iOS 26.5](https://github.com/Zhangsfish/eBOOK/actions/runs/48998227130/job/150708424280) | iPhone 17 Pro, 26.6 (17F113) | 141/141 | 412.6 MiB | 2.506 s | 0.0472 |

Each simulator ran the exact 119 core and 22 UI methods with zero failures
or skips. Both unsigned arm64 Release archives passed. The 2,301,482-character
synthetic GB18030 book had 1,875 blocks. Both runs recorded five process sessions,
a maximum 12-block window and 1,599 UTF-16 units per rendered text block,
ending as far into the book as block 1,869. Peak RSS includes the debug process,
not just the book. The cold timing covers native generation of a complete short
sample, not time to first audible output on a phone. The normal real-time factor
is generation time divided by audio length. The three-buffer 1.5x probe had
zero within-request underflows on both simulators. The real native Suxin WAV
digest matched 1.0 at
`4f02c4cb2ec727fbfae4f5645c8024c2136bed93059454ae4c34fef6244a2c88`.

The local visual review covered 44 original-fixture screenshots from each OS.
The standalone preview embeds 9 per OS, with image hashes checked against CI.
Screenshots of the Debug controls include a diagnostic block count absent in
Release. Large-library search, physical iPad layout, and actual VoiceOver
navigation were not separately exercised by the 22 iPhone simulator UI tests.

Reproduction uses the following commands from the eBOOK checkout.

```sh
python scripts/generate_long_gb18030_fixture.py
python scripts/generate_xcode_project.py --check
python scripts/generate_localizations.py --check
python -m unittest discover -s Tests/Packaging
python -m unittest discover -s tools/suxin/scripts
python tools/suxin/scripts/build_source_runtime.py --self-test
node tools/kindle/test_decoder.cjs
# On the prepared macOS runners
python3 tools/suxin/scripts/ci_integration.py --scope all
```

Windows checks passed for the deterministic project, 234 strings per language,
13 packaging tests, 18 SDK privacy tests, 10 runtime contracts and 28 Kindle
decoder checks. The actual bridge ran its own 10 release contracts. Changed-file
extension and token-pattern checks found no secrets, book text files or models
in the code changes. No app network client was introduced.

## TestFlight

[Signed build and Apple acceptance](https://github.com/Zhangsfish/lecture-asset/actions/runs/48998411812)
used bridge `fabeab1a354ad2886baf374582173f4a42f0e877`.
Build 1.1 (67.1) used the same reader SHA above. The pinned SDK was rebuilt,
signed and verified before a second iOS 26.5 regression with the signed SDK.
All 111 selected methods passed, with no failures or skips, and the real WAV
digest matched the full runs. The unsigned baseline and mapped archives, SDK
privacy audit, distribution export, and signed IPA audit passed. Apple validation
and upload used the same 68,314,134-byte IPA with SHA-256
`7bf234e3a09161a47961853b212af362cb4d3ae3e57d2240aebe002ff28c0f31`.
Apple accepted it on December 13, 2026 at 02:39:25 Beijing time and returned
`VALID` and `APP_STORE_ELIGIBLE` at 02:42:04.

[Owner TestFlight verification](https://github.com/Zhangsfish/lecture-asset/actions/runs/49011783463)
checked the same 67.1 build, confirmed the existing group association and read
back **IN_BETA_TESTING** at 02:45:19 Beijing time. No second upload occurred.
**TESTFLIGHT_AVAILABLE / WAITING_OWNER_FEEDBACK**.

## Owner verification

Update over the existing version. Open a book with saved progress, switch
reading direction, seek into a short chapter, and relaunch. Change voice and
speed during playback, then test lock-screen controls and a headphone disconnect.
Physical iPhone playback, actual calls, Bluetooth, sustained battery and
thermal behavior remain unverified for this release. Interruption recovery
can replay part of the last phrase from the most recent confirmed position.

China mainland AIGC applicability and proof remain a separate open release
item. No declaration was changed in this task. App Review and public release
are separate from the internal update.
