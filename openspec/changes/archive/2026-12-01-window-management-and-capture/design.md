# Design

## Context

Window placement uses macOS Accessibility elements and verifies reported frames after each change. Drag snapping shares the same placement path and displays a non-interactive preview. Screenshot capture delegates selection UI and output encoding to the macOS `screencapture` utility.

## Goals / Non-Goals

**Goals:**
- Keep gesture placement and drag snapping consistent about target geometry.
- Preserve pre-snap geometry and report app-constrained dimensions honestly.
- Keep screenshot selection and keyboard handling native to macOS.

**Non-Goals:**
- Force a window beyond dimensions accepted by its application.
- Implement a custom screenshot selection interface or image encoder.

## Decisions

- **Use the Accessibility window element as the placement target.** This allows the same placement behavior across apps without app-specific integrations. Verify the resulting frame because some apps or macOS window managers replace requested geometry. See [ADR-0003](../../../../docs/adr/0003-accessibility-window-management.md).
- **Use one placement model for gesture actions and drag snapping.** A shared target frame, preview, and history reduce divergence between the two interactions. Restore a saved original frame only when the snapped window is dragged away and released outside a snap zone.
- **Delegate screenshot selection to the native capture utility.** It provides familiar region/window selection and Space/Esc behavior while keeping capture output in native PNG form. A custom selection UI was rejected because it would duplicate system behavior and permission handling.
- **Use preference-backed destination and sound values.** This keeps screenshot configuration independent of the trigger mapping and permits gesture actions to remain customizable.

## Risks / Trade-offs

- [Applications can constrain window geometry] → Verify both position and size and expose the limited-size result.
- [Screen capture requires macOS permission] → Preflight access and direct the user to the required permission when missing.
- [Native capture behavior varies by macOS release] → Keep the system utility boundary narrow and validate on supported macOS versions.
