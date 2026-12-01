# Proposal

## Why

Direct distribution requires a repeatable release path that users can trust and install on macOS. A versioned, tested, signed, notarized, and verifiable artifact makes published releases traceable to repository source.

## What Changes

- Record the GitHub Actions release workflow for tagged Apple Silicon builds.
- Require CI tests, Developer ID signing, Apple notarization and stapling, Gatekeeper validation, and a SHA-256 sidecar before publishing a release.
- Keep signing and notarization credentials in the protected GitHub release environment.

## Capabilities

### New Capabilities

- `release-engineering`: Reproducible CI packaging and publication of signed, notarized macOS release assets.

### Modified Capabilities

None.

## Impact

`.github/workflows/release.yml`, `Scripts/build-app.sh`, `Scripts/Info.plist`, GitHub Actions environment variables and secrets, Apple Developer ID signing and notarization services, and GitHub Releases.
