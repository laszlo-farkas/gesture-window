# Bounded draft undo, redo and explicit rebase

## Why

The Designer keeps just one undo value and Reset Draft currently reloads the latest binding, silently rebasing a stale editor. Make local reversal predictable, retain explicit Apply, and distinguish resetting to the captured baseline from rebasing on saved state.

## What changes

- Up to 32 meaningful assignment edits are undoable and redoable; no-op edits retain the redo branch, and new meaningful edits replace the future.
- Reset restores the opened assignment and discards draft history, without changing its captured baseline.
- Stale, duplicate and missing bindings remain fail-closed; explicit Reload Saved is available to recover only after the current binding becomes unique and valid.
- The native editor exposes Undo, Redo, Reset Draft and conditional Reload Saved in a compact control section. Apply remains the sole explicit persistence boundary.

## Capabilities

### Modified Capabilities
- gesture-designer: bounded draft-only history and explicit saved-state rebase.

## Impact

Two existing Swift source files, two focused synthetic test files, and this OpenSpec change. No new gesture count, binding wire format, runtime dispatch, preferences action, permission, AX, display or actual gesture code.
