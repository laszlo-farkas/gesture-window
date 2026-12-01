# ADR-0006: Verified in-app updates

- **Status:** Accepted
- **Date:** 2026-12-01

## Context

Gesture Window checks public release metadata and now supports installing a newer release without asking the user to replace the application manually. An update installer can modify the running product, so it must validate both downloaded bytes and the app bundle before replacement, and it must recover from a failed launch.

## Decision

The updater downloads the release archive and SHA-256 sidecar over HTTPS using bounded requests. It verifies the archive digest, extracts into a temporary directory, validates the bundle identifier, version, executable, code signature, and expected Developer Team identifier, then copies the validated app to a staging path beside the installed bundle.

A bundled helper validates its paths, waits for the main process to exit, moves the existing app to a backup, and moves the staged app into place. It opens the new app and removes the backup only after launch succeeds. If replacement or launch fails, it restores and reopens the prior app. The installer refuses a non-writable destination and reports that the user should move the app to Applications.

## Consequences

- A release without a valid matching checksum asset cannot be installed in-app.
- Updates require a writable install location and the expected signing identity.
- Users receive a recoverable failure instead of an unverified replacement.
- The backup and same-volume staging add implementation complexity but allow rollback when launching the new app fails.

## Alternatives considered

- **Open the release page and ask the user to replace the app:** simpler, but interrupts the update flow and provides no integrated verification feedback.
- **Replace the bundle in place:** fewer file operations, but partial replacement can leave the app unusable.
- **Trust HTTPS alone:** transport security does not validate that the downloaded archive matches the published digest or expected signed product.
