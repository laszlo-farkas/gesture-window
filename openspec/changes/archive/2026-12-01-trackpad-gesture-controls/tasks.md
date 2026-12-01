# Tasks

## 1. Local trackpad input and recovery

- [x] 1.1 Add the bounded C contact-frame bridge and verify its API is consumed by the Swift input layer.
- [x] 1.2 Implement local finger tracking, thumb/palm filtering, stream timeout detection, and retry backoff; verify with `TrackpadRecoveryTests` and `RecognizerTests`.
- [x] 1.3 Stop frame processing when all touch features are off and verify the feature-state transition resets recognizer state.

## 2. Gesture recognition and bindings

- [x] 2.1 Recognize supported tap and directional swipe triggers; verify the gesture scenarios in `RecognizerTests`.
- [x] 2.2 Map triggers to configurable actions and persist enabled state; verify defaults and settings controls in `Bindings.swift` and `SettingsView.swift`.
- [x] 2.3 Suppress scrolling during active multi-finger gestures when permitted and expose permission health; verify the event-filter status through the Settings health check.

## 3. Edge sliders

- [x] 3.1 Implement per-edge action, zone width, sensitivity, acceleration, and inversion; verify sliders in `RecognizerTests` and the persisted preference model.
- [x] 3.2 Implement safe one-finger zone entry and cancel on a second finger; verify with the edge-slider recognition scenarios.
- [x] 3.3 Connect volume to the active output and brightness to the built-in display; verify the control paths in `SystemControls.swift`.
