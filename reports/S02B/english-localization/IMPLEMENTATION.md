# English reader implementation

Owner request2026-11-29; baseline1642a35. App implementation:
`c0c0a3aab58d0e7021b9a97a34c863ca9310ead9`.
Sources tree:`79ce063ad9452a2f815a5747ff000acffba6b229`.
Unsigned candidate1.0(53.1); submitted52.1/signing/review are separate.

## User-visible behavior

- Native English and Simplified Chinese UI follow the iOS app language. English
  is the development fallback for unsupported UI languages. Both real.lproj
  resources are native PBXVariantGroups, with183 interface keys and2 InfoPlist
  names per language. This follows Apple's [bundle fallback mechanism](https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundledevelopmentregion).
- Library, reading settings, chapter navigation, tutorial, feedback, operational
  errors, playback states and accessibility text are localized. Dynamic strings
  use ReaderLocalization; SwiftUI literal keys use the same Localizable table.
- Existing book metadata, body, original chapter titles, IDs, saved anchors,
  preference enum raw values and voice identifiers are preserved. Generated
  placeholder headings are localized only when importing new files.
- Existing system voice selection includes installed English and Chinese voices.
  Only the automatic default follows the current bounded text span: English uses
  en-US, Chinese/unrecognized input retains zh-CN; an available explicit selection
  always wins. This uses Apple's [NLLanguageRecognizer](https://developer.apple.com/documentation/naturallanguage/nllanguagerecognizer).
  Suxin remains the same Chinese model, labeled Suxin (Chinese) in English.
- TXT now recognizes conservative whole-line Chapter+Arabic/canonical Roman
  number headings, optional punctuated short subtitles, Prologue and Epilogue.
  Chinese rules remain. Ordinary numbered lists and sentences are rejected;
  arbitrary English heading formats are not claimed.

## Scope of validation

Local source checks passed:183x2 keys, format types, dynamic-key coverage,
deterministic project generation and11 Packaging tests. These are not Xcode results.

Real free-CI run:[46233559212](https://github.com/Zhangsfish/eBOOK/actions/runs/46233559212),
iOS18.5/Xcode16.4 and iOS26.5 matrix. The intended exact set is21 methods per runtime:
resources3, Apple language5, English TXT3, native pagination5, bilingual UI2,
existing EPUB/Suxin UI2 and independent shelf/reader appearance1. Actual completed
counts, failures and unsigned arm64 archives must be recorded in DELIVERY.md.

Real English Release capture is a separate one-method Files-import flow at
[46233681449](https://github.com/Zhangsfish/eBOOK/actions/runs/46233681449), tooling
0ce04b15a5e82980bb241adbec94efc680a891f2, frozen App implementationc0c0a3a.
English original books and safe source tools live under
marketing/store-english-20261129/. English artwork must use these actual English
pixels; Chinese artwork retains its separately identified52.1 originals.

No English speech audio, physical iPhone install/upgrade, thermal/battery result,
signed53.1 upload or new App Review submission is implied by these tests.
No new dependency, model, cloud TTS, paid runner or secret was introduced.
