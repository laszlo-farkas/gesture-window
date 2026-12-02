# Proposal

## Why

The README gallery shows individual settings pages, but a short visual walkthrough can explain how a swipe maps to a window action at a glance.

## What Changes

- Add a full-screen looping macOS desktop demo near the top of the README, showing side-by-side windows for left and right snaps.
- Show three-finger left, right, up, and down swipes with their default window actions.
- Include a floating touch preview that visualizes three contacts and the swipe direction while keeping them within the trackpad bounds.
- Crop the menu bar screenshot to retain only Gesture Window's own icon and menu, and isolate the settings windows from surrounding desktop content.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This is a documentation and visual asset change.

## Impact

- `README.md`
- `docs/gesture-demo.gif`
- `docs/screenshots/`
- `Scripts/generate-readme-gesture-demo.py`
