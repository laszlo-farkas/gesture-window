# Design

## Context

The app is built by Swift Package Manager and packaged as an `.app` bundle by `Scripts/build-app.sh`. Release CI runs on an Apple Silicon macOS runner and reads signing identity and notarization credentials from a protected GitHub environment.

## Goals / Non-Goals

**Goals:**
- Make the tag-to-release path repeatable and fail closed on version, signing, notarization, or verification errors.
- Keep private credentials outside version control.
- Make the exact release archive and its checksum available to users.

**Non-Goals:**
- Publish an App Store package or universal Intel/Apple Silicon binary.
- Store Apple credentials in the repository or release artifact.

## Decisions

- **Validate the tag against the bundle version before building.** Version equality keeps the published asset, update feed, and app metadata aligned. A mismatch fails early instead of publishing ambiguous version information.
- **Run tests and package with the same release workflow.** This ensures a tag cannot publish an artifact unless the source checks and build succeed.
- **Use Developer ID, Hardened Runtime, notarization, stapling, and Gatekeeper assessment.** Direct distribution relies on macOS trust checks; an ad hoc build is not sufficient. See [ADR-0005](../../../../docs/adr/0005-signed-notarized-releases.md).
- **Split package and publish jobs.** The publish job downloads only the artifact produced by a successful package job, then attaches the ZIP and sidecar checksum to the release.
- **Supply secrets only through the protected release environment.** Workflow variables select the signing identity while encrypted environment secrets provide the certificate and Apple notarization credentials. Missing values fail before the signing step.

## Risks / Trade-offs

- [Apple notarization or GitHub runner capacity can delay a release] → Keep workflow timeouts bounded and publish only after notarization and verification complete.
- [Certificate or app-specific password rotation can break CI] → Document secret names and rotation guidance in `SECURITY.md` and fail clearly when credentials are invalid.
- [A checksum does not authenticate the publisher by itself] → Keep the archive Apple-signed and notarized; the checksum detects transfer corruption and supports later in-app verification.
