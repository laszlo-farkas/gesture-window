# Proposal

## Why

The `main` branch should accept changes only through pull requests, and every pull request should carry a reviewable OpenSpec change. This keeps implementation work traceable to an explicit proposal and specification.

## What Changes

- Protect `main` so changes require a pull request, including for repository administrators; block force pushes and branch deletion.
- Add pull request CI that requires a complete OpenSpec change and validates OpenSpec artifacts.
- Run Swift package tests as a required check before merge.

## Capabilities

### New Capabilities
- `contribution-policy`: Require an OpenSpec change and passing validation for pull requests to `main`.

### Modified Capabilities
None.

## Impact

Adds GitHub Actions pull request validation and configures GitHub branch protection for `main`. No application runtime behavior changes.
