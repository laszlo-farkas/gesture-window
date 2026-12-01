# Tasks

## 1. Release discovery

- [x] 1.1 Add a manual release check in Settings and the menu bar; verify both entry points report current, available, and recoverable error states.
- [x] 1.2 Add optional daily automatic checks defaulting off; verify the preference gates launch checks and manual checks remain available.
- [x] 1.3 Validate release metadata and expose the published release link; verify only a newer valid version is offered.

## 2. OpenSpec record

- [x] 2.1 Add the `software-updates` capability spec and validate its scenarios using `openspec validate github-release-update-checks --strict`.

## Workflow follow-up

- Sync the new capability into `openspec/specs/` and archive the completed change.
