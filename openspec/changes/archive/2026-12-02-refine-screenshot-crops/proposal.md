# Proposal

## Why

The existing masks left desktop slivers at some edges and misaligned the image with the rounded window boundaries.

## What Changes

- Rebuild all eight crops from the original captures with pixel-aligned, antialiased rounded masks.
- Preserve the full gesture action menu and Gesture Window menu bar icon.
- Remove exterior desktop content and add consistent transparent padding.
- Preserve source color profiles and provide a reproducible crop script.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. Documentation assets only.

## Impact

- `docs/screenshots/`
- `Scripts/prepare-readme-screenshots.py`
