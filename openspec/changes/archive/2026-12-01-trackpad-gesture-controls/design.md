# Design

## Context

The app uses a small C bridge for macOS trackpad contact frames and brightness interfaces, while gesture recognition and user settings are implemented in Swift. The recognizer consumes frame data synchronously and emits semantic signals to the application controller.

## Goals / Non-Goals

**Goals:**
- Keep raw contact handling local, bounded, and responsive.
- Keep recognition rules independent from system actions and UI controls.
- Make gesture bindings and left/right edge settings independently configurable.

**Non-Goals:**
- Infer multi-touch gestures from pointer movement or remote keyboard/mouse sharing.
- Control brightness on external monitors.

## Decisions

- **Keep the low-level contact bridge narrow and the recognizer in Swift.** The bridge reads platform contact frames into fixed-capacity storage; the Swift recognizer applies thresholds and tracks gesture state. This keeps hardware-specific access isolated while keeping behavior testable. Alternatives considered: move recognition into the C bridge, which would couple gesture policy to undocumented input access; or use pointer-only APIs, which do not expose enough contacts.
- **Emit semantic triggers before invoking actions.** Bindings map recognized triggers to actions in the controller, so recognition can be previewed without running actions and action mappings can be changed independently. Alternatives considered: hard-code each default into recognizer branches, which would make reassignment and testing harder.
- **Require an edge-zone touch-down to begin a slider.** This avoids activating on a finger that drifts into the zone and allows a second contact to cancel a slide. Per-edge tuning is persisted with the rest of user preferences. Alternatives considered: continuously detect proximity to an edge, which can turn ordinary gestures into system-level adjustment.
- **Stop receiving frame work when all touch-driven features are disabled.** Avoids background processing when the user has turned off gestures and edge controls. The input state is reset when features change so stale contacts cannot trigger a later action.

See [ADR-0002](../../../../docs/adr/0002-local-trackpad-input.md) for the accepted input architecture and privacy rationale.

## Risks / Trade-offs

- [Raw trackpad interfaces are undocumented and can change with macOS] → Keep the bridge isolated, expose device health, retry reconnects, and re-check hardware behavior after OS upgrades.
- [A high finger threshold can confuse resting thumb or palm contacts] → Filter low/stationary contacts and exercise the recognizer through recorded deterministic scenarios.
- [Suppressing scroll depends on macOS event-filter permission] → Report when filtering is unavailable and continue gesture recognition without implying scroll suppression works.
- [Brightness interfaces vary by display] → Restrict brightness actions to the built-in display and report when no controllable display is available.
