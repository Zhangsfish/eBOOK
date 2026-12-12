# Exact-version SDK privacy material

`AbseilPrivacy.bundle/PrivacyInfo.xcprivacy` is an unmodified 381-byte file from
Abseil 20250814.0, commit `987c57f325f7fa8472fa84e1f885f7534d391b0d`.
SHA-256: `f232217ae9edf2ab6a541a28eff50cfe05303c2b4756fff95cca72eccbc3b898`.
The resource-only bundle metadata is local integration metadata, not an upstream
SDK signature. The main Xcode generator explicitly copies this bundle.

Source: https://github.com/abseil/abseil-cpp/blob/987c57f325f7fa8472fa84e1f885f7534d391b0d/PrivacyInfo.xcprivacy

The pinned ORT `deps.txt` names this Abseil version and Protobuf v21.12. Matching
ORT binary symbols provide additional component evidence. These records are not a
reproducible-build proof. Protobuf v21.12 has no manifest at the checked upstream
root path; a newer version's manifest is deliberately not substituted. ORT API
purpose statements and binary supplier signatures have not been supplied.

This copies a real supplier statement only for Abseil. It does not cover ORT's
`stat`/`fstat` or other APIs, nor does it assert Apple recognizes the supplemental
bundle as satisfying all repackaged-SDK requirements. Those public-release gates
stay blocked until the final package and authoritative material are verified.
