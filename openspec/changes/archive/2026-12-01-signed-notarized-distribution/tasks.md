# Tasks

## 1. Release workflow

- [x] 1.1 Add tag version matching and run the Swift test suite before packaging; verify the workflow rejects a version/tag mismatch and runs checks.
- [x] 1.2 Import Developer ID credentials into an ephemeral CI keychain and validate Apple notarization credentials; verify required environment values fail closed.
- [x] 1.3 Build, sign, notarize, staple, and assess the Apple Silicon app archive; verify the packaging script's codesign, notarization, and Gatekeeper checks.
- [x] 1.4 Publish the ZIP and SHA-256 sidecar after successful packaging; verify release workflow job dependencies and uploaded asset names.

## 2. Distribution documentation

- [x] 2.1 Document direct installation, build, and release behavior in the English README; verify commands and asset names match the workflow.
- [x] 2.2 Document vulnerability reporting and credential rotation in `SECURITY.md`; verify credential values are not stored in tracked files.
