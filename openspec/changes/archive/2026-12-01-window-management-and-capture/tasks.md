# Tasks

## 1. Window placement and snapping

- [x] 1.1 Resolve the window under the pointer and calculate half, quarter, and usable-area maximize targets; verify against the window placement actions and screen geometry in `WindowManager.swift`.
- [x] 1.2 Apply moves and resizes with frame read-back, bounded retries, and honest constrained-size outcomes; verify with `WindowFrameAdjustmentTests`.
- [x] 1.3 Add drag-zone preview and restore original geometry after dragging a snapped window away; verify the drag-state and restore paths in `Controller.swift` and `WindowManager.swift`.

## 2. Screenshot capture

- [x] 2.1 Invoke native region/window selection and whole-display capture with Space and Esc handling; verify the native capture arguments in `Capture.swift`.
- [x] 2.2 Persist Desktop or clipboard destination and shutter sound preferences; verify the Settings controls and capture-output branches.
- [x] 2.3 Detect missing screen capture permission and report the system setting required to continue; verify the permission preflight path.
