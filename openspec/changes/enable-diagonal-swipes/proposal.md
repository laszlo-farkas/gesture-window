## Why

Window quarters already exist as actions. The swipe list only has four cardinal directions, so a direct diagonal motion cannot place a window in a quarter.

## What Changes

- Add up-left, up-right, down-left and down-right bindings to the three-, four- and five-finger swipe lists.
- Add an off-by-default setting; its three-finger defaults move the window under the pointer to the corresponding quarter.
- Keep established cardinal sectors and old preferences unchanged. Only clear multi-finger movement in the same diagonal direction qualifies.

## Capabilities

### Modified Capabilities

- `gesture-bindings`: opt-in diagonal triggers and quarter defaults.
