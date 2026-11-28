# First App Store release —2026-11-28

State: **IN_PROGRESS / NOT_SUBMITTED / NOT_LIVE**. Owner now explicitly authorizes
public release preparation and submission in China mainland and US together.

## Actual Apple readback

- Existing app eBOOK Reader Lab, Apple ID6838578846, bundlecom.zhangsfish.ebook.
- Primary localezh-Hans, inflight version1.0, preparing for submission. No review
  build selected. Existing50.1 isVALID/INTERNAL_ONLY and is not a review build.
- Age questionnaire completed and saved; page readback4+ in172 regions and legacy
  global4+. Parental Controls/age assurance, public UGC/social/chat/web/ads absent.
  No runtime age SDK or entitlement is in the App. Other descriptors answered from
  the supplied App features/content, not from private books users may import.
- Most store metadata, review contacts, screenshots and public privacy/support URL
  are initially empty. App Review checkbox defaults to login required despite no
  login feature; this needs correction before submission. Release defaults auto;
  switch to manual to preserve owner's simultaneous-region intent while China is
  unresolved.
- New App Compliance page shows AIGC and security-assessment missing information.
  AIGC modal explicitly includes generated human voice. Inspected Yes reveals
  LLM/algorithm and third-party technology questions; no answer was saved. Do not
  infer offline processing automatically exempts the App or claim an approval.

## Work in progress

- Public bilingual metadata: store-metadata.json. Pages underdocs/app/ are draft,
  not yet hosted/verified. Do not put their URLs in ASC until actually reachable.
- Suxin author explicitly licenses weights/inference MIT; Swift frontend does not
  bundle Piper/eSpeak. LICENSE_REVIEW.md records exact sources and boundaries.
  Add accessible Eigen/MPL source-availability notice before public candidate.
- New public build/export/verifier/readback path is isolated from the internal
  bridge. Keep static-ORT pairing/unchanged executable, strict6+2 and actual signing
  validation. Actual public build/test/upload are pending.
- Private unsigned one-page technical declaration is generated locally with App
  identifiers and blanks for legal names, signature and date. No private signed
  material is committed. It requests assessment, not a false exemption certificate.
- CHINA_SUPPORT_REQUEST.md is the concrete per-App clarification/ICP application
  draft; no support case has yet been filed. Lecture Asset's case is precedent only.

## References checked2026-11-28

- [Apple age questionnaire](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating/)
- [Feature definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/)
- [Internal-only builds](https://developer.apple.com/tutorials/develop-in-swift/test-your-beta-app)
- [China compliance](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information)
- [ICP/content permits](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information)

China's newer declarations apply to new apps now. Apple states other regions may
release while China is unverified; this is why review approval must not be confused
with simultaneous US+China availability. No legal exemption is inferred here.
