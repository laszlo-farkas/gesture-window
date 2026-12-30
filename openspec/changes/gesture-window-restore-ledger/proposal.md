# Synthetic previous-frame restore ledger

## Why

P3 layout proposals validate group geometry and exact restore snapshots, but the group result is repeatable and member-string-only. Before any real per-window undo, establish a separate identity-and-observation-bound one-use previous-frame proposal.

## What Changes

- Pure one-incarnation owner with monotonic witness revision and at most one active previous-frame ticket.
- Exact synthetic identity, observed target, target display, topology epoch and complete geometry revalidation; reject ambiguous original/target containment.
- Duplicate, superseded, foreign and consumed tickets fail closed; an invalid newer witness revokes older authority. First attempted take is terminal even when rejected.
- No binding, actual window history or action integration. Existing gesture vocabulary remains 3–5 only.

## Capabilities

### Modified Capabilities
- gesture-designer: pure previous-frame restore ledger foundation.

## Impact

New pure Swift source and native test fixture. No change to layout planner, actual runtime, preference schema, gestures, GUI, permissions, window discovery, installation, signing or distribution.
