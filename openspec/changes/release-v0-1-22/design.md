# Design

## Context

See `proposal.md` for motivation. The repository already has a protected release workflow that checks tags against `Scripts/Info.plist`, runs the project checks, and signs, notarizes, and publishes versioned assets.

## Goals / Non-Goals

**Goals:**
- Release the current main branch as version 0.1.22 through the established CI workflow.

**Non-Goals:**
- Change release credentials, packaging steps, or application behavior.

## Decisions

- Keep the release process unchanged and bump only the bundle version. This preserves the existing signed and notarized CI path and avoids introducing a second packaging process.

## Risks / Trade-offs

- A version/tag mismatch or CI signing/notarization failure will block publication; the release workflow checks these conditions before publishing.
