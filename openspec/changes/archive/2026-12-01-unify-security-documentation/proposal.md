# Proposal

## Why

Gesture Window needs consistent security and privacy guidance and updated three-finger vertical swipe defaults to match the intended window-management workflow.

## What Changes

- Keep the security document's section structure and release-credential guidance consistent, while accurately describing Gesture Window's data handling, network behavior, and macOS permissions.
- Change the default three-finger swipe up action to maximize the window under the pointer and swipe down to minimize it.
- Migrate the previous shipped volume defaults once for existing installations while retaining other saved gesture assignments.
- Update the Gesture Window README default-gesture table.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `gesture-bindings`: specify the default actions for vertical three-finger swipes and their upgrade migration.

## Impact

- `SECURITY.md`
- Gesture Window binding defaults, preference loading, README, and the `gesture-bindings` spec.
- No APIs or dependencies change.
