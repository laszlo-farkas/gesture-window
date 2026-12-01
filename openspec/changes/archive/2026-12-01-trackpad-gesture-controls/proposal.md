# Proposal

## Why

Gesture Window turns direct trackpad contact into configurable system actions while keeping raw touch data on the Mac. A stable capability contract makes gesture behavior and edge controls easier to maintain as macOS and trackpad hardware evolve.

## What Changes

- Record the supported raw-touch input, finger counting, gesture recognition, and configurable action bindings.
- Record the edge slider behavior, including touch-entry rules, precision, acceleration, inversion, and per-edge configuration.
- Preserve local processing and low-overhead touch handling as product requirements.

## Capabilities

### New Capabilities

- `trackpad-input`: Local raw touch acquisition, device availability, and touch-stream handling.
- `gesture-bindings`: Configurable three-, four-, and five-finger taps and swipes mapped to supported actions.
- `edge-sliders`: Independent left and right edge controls for brightness, volume, or off.

### Modified Capabilities

None.

## Impact

`Sources/TrackpadBridge`, `Sources/GestureCore`, `Sources/GestureWindow/Input.swift`, `Controller.swift`, `Preferences.swift`, `SettingsView.swift`, and `SystemControls.swift`.
