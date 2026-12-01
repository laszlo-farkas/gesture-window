# Proposal

## Why

The latest main branch includes the new default three-finger window actions and aligned security guidance, but the latest public release predates those changes. A versioned release makes the behavior available to users and supports in-app updates.

## What Changes

- Bump the bundle version for the next release.
- Publish a signed, notarized Apple Silicon archive and checksum through the existing release workflow.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change only prepares and publishes a new version of already implemented behavior.

## Impact

- `Scripts/Info.plist` version metadata.
- Existing tagged-release workflow and GitHub Release assets.
