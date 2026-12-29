# Gesture recognition reliability and replay lab

## Why

The P0 designer provides an action-free motion illustration and exact-rule editing. It now needs deterministic evidence from the actual recognition engine before any new gesture family or user-configurable sensitivity can be introduced.

## What Changes

- Add bounded, replay-only swipe sensitivity presets that parameterize the existing distance thresholds; Balanced is the exact current baseline. No setting, default or preference schema change.
- Add a native Recognition lab in the designer that feeds short generated sequences into the real pure recognizer and reports recognition, cancellation, and saved mapping diagnostics. Inspect duplicate, missing, disabled and unsupported bindings without action execution.
- Cancel invalid, interrupted, replaced, or inconsistent cohorts rather than splicing contact sequences into gestures. Quarantine an unresolved stream across a bridge restart until a valid empty frame is observed. Preserve normal simultaneous 3–5 finger gestures and the existing diagonal tuning.
- Keep two-finger gestures permanently outside product scope. No new input hooks, live-test permission changes or actual hardware use.

## Capabilities

### Modified Capabilities
- gesture-designer: action-free recognition lab and bounded preview tuning.
- gesture-bindings: deterministic frame/cohort cancellation and shared mapping diagnostics.

## Impact

Pure GestureCore, existing native Designer leaf and conservative Controller recovery gating. No new dependencies, storage format, bridge APIs, actual capture, install, sign or release.
