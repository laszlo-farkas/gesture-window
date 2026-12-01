# Tasks

## 1. Update preference behavior

- [x] 1.1 Set automatic update checks enabled for fresh preferences; verify the default is true while persisted preferences still decode and override it.
- [x] 1.2 Preserve opt-out, daily throttling, and manual Check Now; verify the updated Settings and controller behavior.

## 2. OpenSpec record

- [x] 2.1 Update the `software-updates` requirement and validate the full delta with `openspec validate automatic-update-checks-by-default --strict`.

## Workflow follow-up

- Sync the modified requirement into `openspec/specs/software-updates/spec.md` and archive the completed change.
