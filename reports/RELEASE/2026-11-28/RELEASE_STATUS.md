# First App Store release —2026-11-28

State: **SUBMITTED / WAITING_FOR_REVIEW / CHINA_PENDING / NOT_LIVE**.
Owner authorizes free China mainland+US preparation/submission together. Existing PR12/branch; no merge or model change.

## Latest actual submission —2026-11-28 23:48 Beijing

Owner now directs proceeding with review before China paperwork completes.
Temporarily excluded China mainland from the current availability selection,
retained USA/free and **MANUAL release**. This cleared the actual Add for Review
validation without changing the App, adding false declarations or inventing filings.
Then clicked Submit for Review. Apple's receipt states1 item submitted; the actual
iOS submission details show **1.0(52.1), Waiting for Review**, submission date
2026-11-28 23:48 Asia/Shanghai. Full private receipt/identifier remains local.

The App is **not approved or live**. Current review territory=USA; intended final
regions=China+US, held for coordinated release readiness. China remains excluded
pending app-specific applicability/real compliance documents and eligibility checks.
Do not re-add China during pending review without checking effects, claim China
approval, click Release This Version, withdraw review or upload a duplicate build.
Previously recorded two-field blockers below describe the earlier China-selected
attempt, not the new US review state.


## Saved App Store Connect configuration

- Existing eBOOK Reader Lab / Apple ID6838578846 / com.zhangsfish.ebook; store version1.0 preparing for submission.
- Books category; Chinese/US-English descriptions, promotional text, keywords, subtitles and support URL saved; copyright2026 Shuo Zhang. Login required=false.
- Review contact saved privately with owner-provided phone. Original project-made EPUB/TXT ZIP attached; import instructions saved in review notes.
- Age questionnaire saved/read back4+ in172 regions and legacy global4+. No age assurance/parental controls, public UGC/web/chat/ads or supplied objectionable content; no runtime age SDK/entitlement added.
- Privacy **PUBLISHED / No data collected** after explicit owner confirmation; privacy URL saved. Third-party content-rights Yes saved after separate explicit owner confirmation; no claim to rights in private novels.
- Previous China-selected setup: free USD0.00; China mainland+USA only; future-country opt-in=false. Both planned region rows show availability on release. Mac/Apple-silicon and Vision Pro unchecked. **MANUAL release** preserves simultaneous-region intent, not proof of China eligibility.
- Real iPhone1206×2622 second-chapter screenshot uploaded/processed1/10, original text only. Upload dialog states selected other iPhone sizes/locales inherit it. Real iPad2064×2752 second-chapter screenshot uploaded/processed1/10; inheritance dialog covers selected other iPad sizes/locales. Both privacy-policy locales saved.
- Exact review build **1.0(52.1)** selected and saved. Old50.1 remains internal-only.

Before temporarily excluding China, actual Add for Review validation reported **only two blockers**: China security-assessment proof/report and AIGC service declaration/filing. The initial missing iPad screenshot and en-US privacy URL errors are resolved. That earlier attempt did not enter review. The subsequent US-scoped attempt above actually submitted successfully.

## Actual build and test evidence

Compiled source **59e68cf42d7e0b42eb637e59cc6049281c24577d** adds accessible local licenses/Eigen source notice; reader/model preserved. Model SHA2565dbe3500…e7aa.

| Evidence | Actual result |
| --- | --- |
| [iOS18.5/Xcode16.4/run46157221972](https://github.com/Zhangsfish/eBOOK/actions/runs/46157221972) | 2PASS/0FAIL/0SKIP; exact licensing+EPUB methods; unsigned arm64/6+2 PASS |
| [iOS26.5/Xcode26.6/run46157218227](https://github.com/Zhangsfish/eBOOK/actions/runs/46157218227) | same2 methods PASS; unsigned arm64/6+2 and original device entry PASS |
| [iPad13/M4/iOS18.5/run46159218467](https://github.com/Zhangsfish/eBOOK/actions/runs/46159218467) | 2PASS/0FAIL/0SKIP, unsigned arm64/6+2 PASS; afc5fa8 is CI/fixture-only with Sources/runtime identical to59e68cf |
| [Public prepare51.1/run46158034911](https://github.com/Zhangsfish/lecture-asset/actions/runs/46158034911) | paired public1.0 unsigned archives/strict packaging PASS; no signing/upload |
| [Public upload52.1/run46158631882](https://github.com/Zhangsfish/lecture-asset/actions/runs/46158631882) | signed export/Apple validate PASS; upload ACCEPTED; VALID/APP_STORE_ELIGIBLE at2026-11-28T15:21:07Z |

Bridge79b4a4f12b720a96f9a5df137d2538d2d5e9e5b9. IPA69,154,423bytes/SHA256058bf3dd53b2b8f480245176718e891465abad45d5be5a47302b6ec4f0c1ca5b; three digest checks match. Paired no-map/map executables match; only proven-unused33798byte framework removed; executable unchanged/active static OrtGetApiBase verified. Actual Swift typecheck/8 negative selftests and6 Python contracts PASS. Raw signing logs/IPA remain private.

See public-upload.json, native-ios18.json, native-ios26.json, SCREENSHOT_EVIDENCE.md. These are focused licensing/import regressions, not a new full suite/neural/physical-device test. Unsigned UI archive version0.1.0 is recorded honestly, separately from actual signed marketing1.0.

Standalone workflow dispatch initially404 (not registered on main), no run. Narrow fallback in existing registered workflow preserves internal path; no merge. Auto all runs46157181330/46159179355 cancelled in favor of focused scopes, not PASS.

## Public pages and China application

GitHub Pages source=this branch/docs. support.html/privacy.html/open-source.html under https://zhangsfish.github.io/eBOOK/app/ anonymously HTTP200 before ASC use. Canonical metadata: store-metadata.json.

App-specific clarification/application **actually submitted** through Apple Developer Support, receipt verified, reply **PENDING**. Private case ID stays local. It asks ICP/publication-permit applicability and whether fixed on-device speech needs AIGC/algorithm filing/security assessment. No exemption, invented filing or cross-App approval claimed.

App Compliance still shows missing AIGC/security information. AIGC question explicitly includes generated human voices; no false No saved. Lecture Asset approval is precedent only. Simultaneous-region release remains on hold pending truthful classification.

Private unsigned one-page declaration is ready with App identifiers; owner Chinese/English legal names, handwritten signature/date remain blank. It requests assessment, not an exemption certificate; not submitted as signed and never public Git.

## Sources

- [Age questionnaire](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating/)
- [Feature definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/)
- [China compliance](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information)
- [ICP/content permits](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information)
- [Component license review](LICENSE_REVIEW.md)

License permission, Apple processing, review submission/approval, China eligibility and public availability are separate evidence states.

## Owner follow-up: reuse existing materials

The owner authorizes ordinary release actions and reuse of prior confirmed
materials. Current code signing/upload is already complete; no further owner click
or duplicate build is needed for that. At that earlier owner-follow-up, ASC still blocked the China-selected attempt on
security proof/report and AIGC declaration/filing; the latest US-scoped submission
above now entered review. A previous signed ICP
statement cannot replace either required record. No false No answer, old-case
approval reuse, new signing upload or purported review submission was performed.
The private declaration helper supports confirmed legal-name prefilling; any reused
material must retain accurate origin, App scope and signing status.

Read-only bounded lookup did not find the previous signed Apple declaration or
verified printed legal names. Only non-signature technical/App identifier materials
were reused; unknown legal names remain blank. The refreshed unsigned PDF passed
one-page identifier/text checks and visual rendering. No signature was extracted,
copied or uploaded. No new owner input is needed merely to click ordinary release
controls; missing China regulatory evidence remains the actual blocker.

## New-requirement and review-path check

[Apple release notes](https://developer.apple.com/help/app-store-connect/release-notes/)
record the App Compliance page migration/China declaration management update on
2026-11-16. This is a platform update date, not the effective date of Chinese law.
[Current compliance help](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information)
requires applicable declarations/supporting records; no empty-declaration pre-review
exception was found. The actual US-only route was verified in this task, not merely
inferred from the help. Manual release keeps approval separate from public launch.
