# Source runtime privacy resources

This subtask is authorized by `tasks/OWNER_SDK_RELEASE_REMEDIATION.md` and the
November 30 owner direction. Parent context is `../AGENTS.md`.

- `ONNXRuntimePrivacy.bundle/`: project-authored declaration for the pinned
  source-built ORT iOS variant; resource metadata only, no executable.
- `ProtobufPrivacy.bundle/`: project-authored declaration for the pinned,
  ORT-patched Protobuf lite subset; not an upstream v21.12 manifest.
- `README.md`: canonical exact-version rationale, primary sources and build gates.
- `../AbseilPrivacy.bundle/`: existing exact upstream Abseil declaration; keep its
  bytes and identity separate from these project-authored resources.

Each new bundle contains only `Info.plist` and `PrivacyInfo.xcprivacy`. Do not
copy this directory wholesale into the App. The builder owns framework resource
placement; the project generator owns final App resource inclusion; final audit
must verify both. Do not edit those scripts as part of this resource-only task.

These are candidate declarations subject to actual patched-source, selected
object, link, archive, privacy-report and signing evidence. They do not establish
public compliance, a supplier signature, native inference success or App Review
approval. No commit, push or dispatch is authorized for this subtask.
