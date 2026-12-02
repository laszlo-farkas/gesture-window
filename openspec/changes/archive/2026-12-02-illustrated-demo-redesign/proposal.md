# Proposal

## Why

The colorful gradient background introduces visible GIF banding and distracts from the window gestures. The demo needs a consistent illustrative style.

## What Changes

- Use a transparent GIF canvas with graphite outlines, paper-colored surfaces, and a single blue accent.
- Give contours a stable pencil-like irregularity and use handwritten display lettering.
- Draw recognizable app content and simple Dock symbols in the same style.
- Render windows as complete surfaces when shrinking, increase animation frame rate, and keep pointer positions fixed during gestures.
- Preserve the gesture sequence, bounded contact dots, and equal left and bottom HUD margins.
- Remove the progress indicator. Show each swipe as a short movement and lift-off, followed by the window response.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. Documentation visuals only.

## Impact

- `Scripts/generate-readme-gesture-demo.py`
- `docs/gesture-demo.gif`
