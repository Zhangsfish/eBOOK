# Owner-requested English app and store preview

READY_FOR_AUDIT — owner request2026-11-29 completed; actual evidence and remaining
unsigned/physical limits in reports/S02B/english-localization/DELIVERY.md.
Original scope follows.
The English poster currently shows Chinese native UI. Complete real English app
localization, rebuild it, and replace the English poster's native captures with
actual English UI. Preserve Simplified Chinese, imported book content, identifiers,
reading/listening persistence, Suxin and all existing reader behavior.

Work in existing PR12/codex/s02b-suxin-ios-integration; base1642a35c03641104d939f168ba71d1253fa1dd31.
This owner request reopens code only for localization/English use and corresponding
real free-CI builds/captures. Existing1.0(52.1) review remains untouched: no withdrawal,
duplicate signed upload, automatic merge or public release is authorized here.

Use native en/zh-Hans resources following iOS language selection. Localize visible
UI, tutorial, feedback, accessibility, generated operational text and errors. Keep
third-party notices and user books intact. Existing Apple speech may select its
installed English voice for English text when no explicit voice was chosen;
Suxin remains a Chinese model, accurately labeled. No new model, cloud TTS or fees.

Produce real simulator tests/build evidence and an unsigned arm64 Release archive;
Windows syntax/project checks cannot stand in for Xcode. Use new original English
books for actual English screenshots. Retain earlier Chinese screenshots/history
and write new preview outputs without overwriting them. End with exact tested SHA,
build/version, actual results and owner-visible bilingual preview. No ASC changes.
