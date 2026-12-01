# Proposal

## Why

Users need a clear way to learn whether a newer Gesture Window build is available. Release discovery should work from the app and use the project's public release channel.

## What Changes

- Add update status and a manual check from Settings and the menu bar.
- Query the latest public GitHub release and report whether the installed version is current or a newer release is available.
- Add an optional, daily automatic check that users can enable.

## Capabilities

### New Capabilities
- `software-updates`: Discover and present published app releases.

### Modified Capabilities
None.

## Impact

Adds update preferences and a release-checking service in the macOS app. Uses the public GitHub Releases API and requires no authenticated user account.
