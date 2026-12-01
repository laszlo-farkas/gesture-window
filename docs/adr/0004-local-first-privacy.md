# ADR-0004: Local-first processing and minimal network use

- **Status:** Accepted
- **Date:** 2026-11-30
- **Decision area:** Privacy and connectivity

## Context

Gesture Window handles sensitive touch patterns and provides local system controls. Its core functions should continue to work without a network connection.

## Decision

Process touch data and perform system actions locally. Do not send analytics, telemetry, crash reports, or raw input. Network requests are limited to user-enabled update checks and the optional license validation flow; offline operation does not disable local controls.

## Alternatives considered

- Usage analytics or remote touch processing are not required for the app's local feature set.
- Requiring network access for licensing or startup would make local controls unavailable during outages.

## Consequences

- The product has no telemetry pipeline to operate or secure.
- Update and optional license behavior must fail without locking local functionality.
- Any future network feature must document its data and purpose explicitly.
