# ADR-0005: Signed and notarized GitHub releases

- **Status:** Accepted
- **Date:** 2026-11-30
- **Decision area:** Release engineering

## Context

Gesture Window is distributed directly as a macOS application. A locally reproducible app archive alone does not provide Gatekeeper trust, and manual release assembly is easy to mis-version or publish incompletely.

## Decision

Use a tag-triggered GitHub Actions workflow to verify the app version, run the Swift test suite, build for Apple Silicon, sign with Developer ID and Hardened Runtime, submit to Apple for notarization, staple the ticket, and verify the packaged app. Publish the ZIP and SHA-256 sidecar only after the package job succeeds. Keep certificate and Apple account credentials in the protected GitHub release environment.

## Alternatives considered

- Ad hoc signing is suitable for local development but does not establish a trusted direct-download release.
- Manual notarization outside CI would make versioned releases less repeatable and harder to audit.
- Checking signing credentials into the source repository would expose private release material.

## Consequences

- Release tags must match the bundle version.
- A release depends on valid Developer ID credentials and Apple notarization service availability.
- Release assets are traceable to a version tag and include a checksum for transport verification.
