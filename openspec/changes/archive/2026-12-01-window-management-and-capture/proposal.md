# Proposal

## Why

Window placement and screenshots are central trackpad actions and need clear, testable behavior across applications and screen geometries. Recording their contracts makes restoration, app size limits, capture cancellation, and destination choices predictable.

## What Changes

- Specify window placement by gesture or drag, including half, quarter, maximize, preview, and restoration behavior.
- Specify screenshot selection and full-display capture, keyboard controls, destination, and shutter sound.

## Capabilities

### New Capabilities

- `window-management`: Gesture window actions and drag-to-edge snapping, frame verification, preview, and restore.
- `screenshots`: Selected-area and whole-display capture with output preferences.

### Modified Capabilities

None.

## Impact

`Sources/GestureWindow/WindowManager.swift`, `Capture.swift`, `Controller.swift`, `SettingsView.swift`, and `Sources/GestureCore/WindowFrameAdjustment.swift`; macOS Accessibility and Screen Recording permissions.
