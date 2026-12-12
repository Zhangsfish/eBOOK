# SDK privacy material remediation — 2026-11-29

The November 30 owner request authorizes the pinned-source runtime and privacy
work in `tasks/OWNER_SDK_RELEASE_REMEDIATION.md` on the expanded-formats branch.
The constraints below describe the earlier 55.1 packaging assessment.

Authorized by ../../../tasks/OWNER_RELEASE_REMEDIATION.md. Do not change SDK/model
binaries or dependencies. This directory contains small privacy materials only.

- AbseilPrivacy.bundle/: exact Abseil 20250814.0 upstream privacy manifest, plus
  local resource-only bundle metadata. No executable and no invented API reasons.
- upstream.json: immutable source URLs, commits and SHA-256; distinguishes missing
  exact-version Protobuf material from the Abseil material actually obtained.
- ort-deps-33ca962.txt: exact fixed ORT dependency declaration, not a build BOM.
- ../scripts/audit_sdk_privacy.py: bounded final App/IPA, static archive and map
  evidence. Only safe JSON is publishable; raw maps, IPA and keys stay private.

The bundle is supplemental. Apple privacy-report recognition, ORT's actual API
purposes, Protobuf material and supplier signature remain blocked. Empty Abseil
reasons do not describe the ORT aggregate or the host App. Do not label this a
complete public App Store compliance fix or infer it from Apple VALID.
