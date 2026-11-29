# English app follow-up —2026-11-29

Purpose: owner requested a real English interface, a new build and matching English
store artwork. Task: tasks/OWNER_ENGLISH_LOCALIZATION.md; base1642a35c03641104d939f168ba71d1253fa1dd31.
This is distinct from the already-submitted52.1 binary/review. No withdrawal/upload.

Files: ui-translations.json and core-translations.json are translation inventories;
native resources live in Sources/eBOOK/{en,zh-Hans}.lproj. Root owns UIKit wording,
shared ReaderLocalization, integrated catalogs, static checks and final evidence.
UI agent owns five SwiftUI view files; core agent owns errors/speech metadata;
build agent owns generator/Info.plist/focused XCTest and CI. Preserve identifiers,
enum raw values, stored books and models. No local tool installation or paid CI.

Current state: READY_FOR_AUDIT / UNSIGNED_BUILD_VERIFIED / NOT_UPLOADED.
Actual Appc0c0a3a:18.5/26.5 each21/21,0fail/0skip, unsigned arm64 Release and4
localized compiled tables pass. English Release1/1 capture/7PNG also pass.
DELIVERY.md / ACTUAL_RESULTS.json / evidence/ are current; IMPLEMENTATION.md
explains the implementation and exact method scope. Physical/signing/upload remain
NOT_RUN. New marketing/store-english-20261129/output has actual English native UI;
Chinese art remains its separate52.1 original with identical hashes.
