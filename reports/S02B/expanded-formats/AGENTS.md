# Expanded import formats

The owner subsequently authorized TestFlight delivery. **1.0 (54.1)** is
available to the existing internal group. See `PHONE_DELIVERY.md` and the
sanitized signed evidence in `PHONE_DELIVERY_EVIDENCE.json`. Wait for actual
iPhone results. The App Store preparation draft remains on 53.1.

The owner requested direct local import of more ebook formats after the 53.1
phone handoff. Work starts at `294a35d3d049b76895609b3d298dda3b595cb728` in a
separate `codex/expanded-book-formats` worktree. The release branch and Apple
records are outside this task. `tasks/OWNER_EXPANDED_FORMATS.md` defines scope.

- `translations.json` is the bilingual source catalog for new reader messages.
- `DELIVERY.md` records format boundaries, CI evidence and the next review gate.
- `NATIVE_EVIDENCE.json` records safe actual CI outputs from both verified job
  artifacts. The tested App source is `e4610b7981a1de1d85bb327a9ffb9f6d4d986ddd`.
  The draft PR is #14. Phone and release states remain in the previous worktree.
- Test inputs are original in-memory documents or `Tests/Fixtures/format_text_layer.pdf`.
  The owner's PDF is for local verification only and never enters the repo or CI.
- `KINDLE_FIXTURES.md` records the original MOBI6/KF8/dual fixture inputs and
  reproducibility. `KINDLE_DELIVERY.md` records Kindle implementation provenance
  and current CI separately from the initial format regression above.
- `VOICE_PLAYBACK_REPAIR.md` records iPhone acceptance of 1.0 (55.1).
  `SDK_RELEASE_REMEDIATION.md` is the current record for public SDK materials,
  Xcode source-runtime results and the remaining signing work. Keep evidence for
  the existing runtime separate from evidence for the source-built candidate.
  The owner's recording and downloaded CI artifacts are local ignored files.
