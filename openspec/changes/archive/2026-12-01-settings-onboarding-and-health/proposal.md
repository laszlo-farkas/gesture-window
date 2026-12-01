# Proposal

## Why

Gesture Window needs one understandable place to configure system-wide features and diagnose the macOS permissions or trackpad state they depend on. A brief first-run path and live preview reduce setup friction while keeping all action configuration available in Settings.

## What Changes

- Specify the native, sectioned Settings window and persistence of feature preferences.
- Specify the welcome flow, launch-at-login option, health checks, repair actions, and live contact preview.
- Capture the system-material appearance as an adaptive macOS interface requirement.

## Capabilities

### New Capabilities

- `settings-and-health`: Unified settings, persisted feature switches, permission/device health, and repair actions.
- `onboarding-and-preview`: First-run setup, launch-at-login guidance, and live trackpad contact preview.

### Modified Capabilities

None.

## Impact

`Sources/GestureWindow/App.swift`, `Preferences.swift`, `SettingsView.swift`, `Controller.swift`, and macOS Accessibility, Input Monitoring, Login Items, and trackpad status APIs.
