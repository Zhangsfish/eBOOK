# eBOOK public SDK remediation

The owner accepted 1.0 (55.1) on iPhone and asked to complete the SDK privacy
and source-signing materials before App Review. Continue the expanded-formats
branch with 55.1 as the accepted behavior baseline. Keep the current Suxin
model weights, frontend, reading features, and on-device speech behavior.

Verify the exact release dependency and its source, privacy APIs, manifests,
and signing treatment. If the existing prebuilt SDK lacks what Apple requires,
test an iOS build from pinned source. Verify how the SDK is linked and which
manifests are delivered in the actual archive. Use the existing free macOS CI
and original fixtures. Preserve the 55.1 evidence and the owner's recording.

The revised binary requires its own native tests and signed-package evidence.
Deliver a verified replacement through the existing owner TestFlight group.
The owner's acceptance of 55.1 remains a separate result. Keep the review
video private and the existing App Store draft available for preparation.
