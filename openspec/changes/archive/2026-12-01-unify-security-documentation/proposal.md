# Proposal

## Why

The two macOS apps currently explain security and privacy in different formats, making the guidance harder to maintain consistently. Gesture Window also needs its shipped three-finger vertical swipe defaults updated to match the intended window-management workflow.

## What Changes

- Align both apps' security documents to the same section structure and shared release-credential guidance, while keeping each app's data handling, network behavior, and macOS permissions accurate.
- Change the default three-finger swipe up action to maximize the window under the pointer and swipe down to minimize it.
- Migrate the previous shipped volume defaults once for existing installations while retaining other saved gesture assignments.
- Update the Gesture Window README default-gesture table.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `gesture-bindings`: specify the default actions for vertical three-finger swipes and their upgrade migration.

## Impact

- `GestureWindow/SECURITY.md`, `Soundpane/docs/SECURITY.md`
- Gesture Window binding defaults, preference loading, README, and the `gesture-bindings` spec.
- No APIs or dependencies change.
