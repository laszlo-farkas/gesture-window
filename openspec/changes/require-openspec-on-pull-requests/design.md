# Design

## Context

The repository is a Swift Package and already uses OpenSpec. The GitHub Actions workflow currently packages releases but has no pull request validation workflow. GitHub branch protection can require PRs and named checks, but cannot inspect OpenSpec artifacts on its own.

## Goals / Non-Goals

**Goals:** Enforce a PR-only `main` branch and verify every PR carries a structurally complete OpenSpec change before allowing merge.

**Non-Goals:** Require an approving review, since there is one maintainer; prevent public forks or pull request submissions; change release signing or notarization.

## Decisions

- Use a pull request workflow with read-only repository permission. Fork PR workflows receive no repository secrets; the workflow does not use `pull_request_target` or checkout untrusted code in a privileged context.
- Require a change directory under `openspec/changes/` with changed `proposal.md` and `tasks.md`, plus either a spec delta or `.openspec.yaml` declaring `skip_specs: true`. Accept active changes or archived records so completed work can be archived in the same PR.
- Run `openspec validate --all --strict` and `openspec validate --archived` after checking the PR change artifacts. This checks active changes, durable specs, and completion of archived tasks with the project's OpenSpec rules.
- Pin the OpenSpec package version and GitHub Actions by commit SHA. This makes the PR gate repeatable and avoids floating third-party action references.
- Run `swift test` on a macOS runner as a separate required status check. OpenSpec validation runs on Ubuntu to avoid spending macOS minutes for documentation-only validation.
- Protect `main` with required pull requests and both required status checks; require the branch to be up to date; enforce the rule for administrators; disallow force pushes and deletion. Do not require review approvals, so the sole maintainer can merge their own reviewed PR.

## Risks / Trade-offs

- Requiring a proposal and tasks for every PR adds small planning overhead → Permit explicit `skip_specs: true` for work that has no behavior-level changes.
- GitHub Actions runner availability can delay merges → Checks are bounded to the PR workflow and can be rerun by maintainers.
- An OpenSpec change can still be poorly matched to implementation → The gate ensures the change exists and validates structurally; the maintainer remains responsible for reviewing whether it describes the PR.
- Requiring up-to-date branches may cause repeated CI runs during concurrent work → Keep this setting to ensure checks cover the current `main` base.

## Migration Plan

Add the PR workflow and validator, complete this OpenSpec change, and open a PR containing these artifacts. Configure the `main` branch protection to require the resulting check contexts. Merge the PR after the new checks pass; no application migration is required.
