# Tasks

## 1. Repository documentation

- [x] 1.1 Document the repository's English-language project and security guidance; verify `README.md` and `SECURITY.md` are present and contain no credential values.
- [x] 1.2 Add the ADR index and numbered architecture decision records; verify every indexed ADR file exists under `docs/adr/`.
- [x] 1.3 Record this as a docs-only OpenSpec change; verify `.openspec.yaml` sets `skip_specs: true` and no application specs are emitted.

## 2. Validation

- [x] 2.1 Validate the change and its checklist with `openspec validate project-security-and-documentation --strict` and confirm all tracked tasks are complete.

## Workflow follow-up

- Archive this completed retrospective change after its documentation artifacts validate.
