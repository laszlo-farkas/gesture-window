# Tasks

## 1. Pull request validation

- [ ] 1.1 Add a validator that finds an OpenSpec change in the PR diff and requires changed proposal and task files plus specs or explicit `skip_specs: true`; verify it accepts valid active and archived changes and rejects a PR without one.
- [ ] 1.2 Add a least-privilege PR workflow with pinned actions and OpenSpec CLI; verify it runs strict OpenSpec and archived-task validation without exposing secrets to fork PRs.
- [ ] 1.3 Add a macOS Swift test check; verify `swift test` runs on PRs targeting `main` and the workflow exposes a stable required check name.

## 2. Branch protection and documentation

- [ ] 2.1 Configure `main` to require PRs, the OpenSpec and Swift checks, and up-to-date branches while blocking admin direct pushes, force pushes, and deletion; verify the GitHub API reports these settings.
- [ ] 2.2 Record the contribution requirements in the main `contribution-policy` spec and ADR; verify `openspec validate --all --strict` and `openspec validate --archived` pass.

## Workflow follow-up

- Open a pull request containing this OpenSpec change and the PR gate implementation.
- Merge only after all required checks pass.
- Archive this change in the same PR after marking every task complete.
