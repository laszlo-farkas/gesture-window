# Proposal

## Why

Users should learn about published fixes without needing to discover the update control first. The existing daily limit and manual override remain useful controls while making automatic checking available by default.

## What Changes

- Enable daily automatic release checks in the default preference state.
- Preserve the user's ability to turn automatic checks off and retain Check Now.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `software-updates`: Automatic checks are enabled by default while remaining user-controlled and daily-limited.

## Impact

Changes the initial value for the existing update preference and the corresponding Settings behavior. Existing saved preferences continue to take precedence.
