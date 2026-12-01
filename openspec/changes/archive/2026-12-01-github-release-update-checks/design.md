# Design

## Context

The app is a local macOS menu bar utility. Update discovery is a small, independent network path that reads a public release feed; see the requirements in `specs/software-updates/spec.md`.

## Goals / Non-Goals

**Goals:** Make release status visible in Settings and expose a reliable manual check. Throttle optional automatic checks to daily.

**Non-Goals:** Download or install updates automatically, or require an authenticated account.

## Decisions

- Read the public GitHub Releases API over HTTPS and validate the release version, expected archive, and URLs before presenting an update. This avoids a separate update service; a custom feed was an alternative but adds hosting and maintenance.
- Keep the check action available in both Settings and the menu bar, with a preference controlling only automatic checks. This makes manual control independent from the opt-in schedule.
- Store the last successful check locally and use an ephemeral URL session with bounded timeouts. This limits repeated requests and avoids persistent network cookies.

## Risks / Trade-offs

- GitHub availability or rate limits can prevent discovery → Show a recoverable status and keep normal app behavior available.
- Release metadata can be malformed → Validate version and release asset URLs before exposing a download action.

## Migration Plan

No migration is needed. The update preference defaults to off and is stored with existing app preferences.
