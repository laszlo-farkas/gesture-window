# Tasks

## 1. Verified update install

- [x] 1.1 Add an in-app Install Update action and download release archive plus SHA-256 sidecar; verify Settings exposes installation only when a newer release is available.
- [x] 1.2 Validate checksum, bundle identifier, version, executable, code signature, and expected Team ID before staging; verify each rejection path leaves the installed app unchanged.
- [x] 1.3 Add a bundled helper for same-volume replacement and relaunch with rollback; verify helper argument/path validation and restoration path are present.
- [x] 1.4 Package the helper and document required release assets; verify build packaging and README update instructions match the release artifact names.

## 2. Architecture and specification

- [x] 2.1 Record the verified update trust boundary in ADR-0006 and link it from the ADR index; verify the indexed record exists.
- [x] 2.2 Update the `software-updates` spec and validate the delta with `openspec validate verified-in-app-updates --strict`.

## Workflow follow-up

- Sync the updated requirements into `openspec/specs/software-updates/spec.md` and archive the completed change.
