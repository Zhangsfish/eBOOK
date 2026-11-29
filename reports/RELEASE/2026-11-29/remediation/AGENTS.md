# Task memory — release remedies and phone delivery

Owner2026-11-29 authorizes tasks/OWNER_RELEASE_REMEDIATION.md: complete agent-side
audit fixes and deliver installable phone candidate; owner tests and records video.
This is a new stage after ../RELEASE_READINESS_AUDIT.md, not an edit to its history.

Baseline cef52c0c3e5d1bb89e6c3d951489f3e645df63fd; existing PR12/branch. Preserve
books/model/reader behavior; don't modify other release apps, merge, release or
resubmit before owner feedback. No new local installs, paid runner or cloud TTS.

Files added here record actual implementation, free CI, SDK evidence, signing and
owner handoff. Keep draft/actual/failure states distinct and exact source/builds.
Original fixtures only. Sensitive bridge logs, IPA and account data stay ignored.
Current-build phone/video/long-listening remain NOT_RUN until owner supplies them.
Root owns cross-repo bridge/browser/account operations; workers own assigned files
and do not independently commit, trigger CI, upload or change shared status.
