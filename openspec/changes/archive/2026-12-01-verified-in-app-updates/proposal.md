# Proposal

## Why

Release discovery alone still makes users leave the app and manage replacement themselves. Gesture Window now offers a guided in-app update that verifies the downloaded release before replacing the running application.

## What Changes

- Replace the release-page link with an Install Update action in Settings.
- Download and verify the release archive and checksum, then validate app identity, version, and Developer ID signature.
- Stage the verified app beside the installed app and use a helper to replace and reopen it, restoring the prior app if launch fails.
- Keep update checks available from the menu bar and Settings, with automatic checks enabled by default and user-controlled.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `software-updates`: Install newer releases from the app only after integrity and signature verification, with safe replacement and rollback.

## Impact

Updates the macOS update interface and service, adds a bundled updater helper, and changes the app packaging to embed that helper. Uses the public GitHub release assets and existing Developer ID identity.
