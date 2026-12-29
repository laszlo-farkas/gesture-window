# Synthetic restore continuity session

## Why

The P4 ledger is one owner per fictional window incarnation but depends on a trustworthy observation producer. The current native AX window history has no verified complete, ordered lifecycle feed. Establish a strictly sequenced synthetic seam before designing any live adapter.

## What Changes

- MainActor session owns one persistent ledger per explicitly attached fictional incarnation. Bounded active/lifetime capacity and strict contiguous synthetic event sequence.
- Gap, identity reuse, detach mismatch, topology event, or unknown lifecycle retires session rather than reconstructing authority.
- Exact begin/verified placement-completion witness, independent change invalidation (even equal frame), one-use previous-frame proposal after fresh matching read.
- No actual window, display, process, AX, input monitoring, permission, gesture, action or preference integration; 3–5 only unchanged.

## Capabilities

### Modified Capabilities
- gesture-designer: pure continuity-session seam for future restore adapter.

## Impact

New pure Swift source and synthetic native tests, docs only. Existing runtime/history/gesture behavior stays byte-identical.
