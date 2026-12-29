# Proposal

## Why

The Settings detail panel currently looks lighter than the desired darker native Settings surface, and the General page lacks a compact About section with app identity and version details. Aligning these details makes the Settings window feel more cohesive and gives users an easy way to identify their installed build.

## What Changes

- Use the darker native document background for the Settings detail panel while retaining the translucent sidebar.
- Add an About card to General with the app icon, version and build number, copyright, and license.
- Increment the app version and build for the notarized release.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `settings-and-health`: specify the Settings detail surface and About information.

## Impact

- `Sources/GestureWindow/SettingsView.swift`
- `Scripts/Info.plist`
- Settings and health OpenSpec capability
- Versioned GitHub release workflow

## Release

Published as signed and notarized version `v0.1.21` (build `22`).
