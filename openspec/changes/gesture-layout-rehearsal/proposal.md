# Gesture layout rehearsal

## Why

Custom grids and group window layouts need a mathematically safe foundation before live Accessibility placement or display discovery. Build a deterministic illustrative editor without changing current snapping.

## What Changes

- Pure top-left global logical geometry, custom weighted grid, per-display visible bounds and exact backing-pixel partition on invented 1×/2× layouts.
- Resolve display by largest positive overlap with explicit tie/offscreen failure; group members target explicit display IDs.
- Atomic group proposal with min/max size constraints, no target intersections; stale topology/group blocks pure restore proposal.
- Native illustrative 2×2, 3×2, 3×3 and adjustable custom weights/gap, invented mixed-scale group and failure examples.
- Existing 3–5 finger gesture vocabulary, runtime, actions, preference schema and physical test gates unchanged.

## Capabilities

### Modified Capabilities
- gesture-designer: synthetic layout rehearsal.

## Impact

New pure Swift and native leaf, tests, no actual window/display discovery or movement, no user settings, permissions, scripts or distribution changes.
