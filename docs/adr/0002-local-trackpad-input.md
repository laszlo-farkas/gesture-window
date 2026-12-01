# ADR-0002: Local raw trackpad input and semantic gesture recognition

- **Status:** Accepted
- **Date:** 2026-11-30
- **Decision area:** Input architecture and privacy

## Context

Custom multi-finger gestures and edge sliders need individual contact positions. Standard pointer events do not expose enough information to distinguish these inputs, and remote pointer sharing does not provide the local contact stream.

## Decision

Isolate macOS raw trackpad access in a small C bridge that emits bounded contact frames. Process frames locally in a Swift recognizer and emit semantic gesture signals before the controller resolves them to user-configurable actions. Keep the hot path free of per-frame allocations and blocking locks, and stop frame processing when no touch-driven feature is enabled.

## Alternatives considered

- Pointer-only recognition cannot reliably identify contact count, stationary thumbs, or edge-zone entry.
- Putting gesture policy in the C bridge would couple macOS hardware access to product behavior and make deterministic recognition tests harder.
- Sending touch data to a service would add latency and expose sensitive interaction data without improving the local feature.

## Consequences

- Raw touch data stays on the Mac and is discarded after local processing.
- Undocumented trackpad interfaces may change across macOS versions, so the bridge is isolated and device health/reconnect behavior is explicit.
- Recognition rules can be tested independently from system actions and previewed without triggering those actions.
