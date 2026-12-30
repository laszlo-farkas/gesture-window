# Gesture Designer foundation

## Why

Gesture Window already has configurable gestures, but a list of rules is not an intuitive way to discover, preview and safely edit them. A visual designer is the foundation for the product vision: Your trackpad. Your gestures. Your rules.

## What Changes

- Add a native Gesture Designer page alongside the existing settings. Select 3–5 fingers, gesture family, direction and context, with an illustrative motion preview, a draft action and explicit Apply.
- Permit only the existing 3–5 finger tap/swipe rules in the existing anywhere context; disable diagonal application if the existing toggle is off. Exclude all two-finger gestures from the designer and clearly label future pinch, hold, compound and context options as unavailable.
- Detect duplicate, missing or concurrently changed binding rules instead of guessing. Draft undo/reset must not write until Apply; apply exactly one existing rule without changing other preferences.
- Use the same exact unique-rule validation when routing a recognized trigger. Keep the existing recognizer, trackpad bridge, actions, defaults, storage format and legacy Gestures page.
- Establish phased roadmap and hardware/security acceptance gates. No new global input, permission, scripting, app profile, grid, import/export or distribution behavior in P0.

## Capabilities

### New Capabilities
- gesture-designer: safe visual drafts, illustrative preview and explicit validated commit.
### Modified Capabilities
- gesture-bindings: reject unsupported or ambiguous trigger mappings at action resolution.

## Impact

GestureCore pure policy and tests, native Settings page and controller lookup. No new dependency or preference schema change. Existing user assignments remain authoritative; current dirty diagonal and support work is preserved. No hardware capture, system settings changes, permissions, installation or publication in this checkpoint.
