# ADR-0007: Pull request and OpenSpec gates

- **Status:** Accepted
- **Date:** 2026-12-01

## Context

The `main` branch is the release source for Gesture Window. Direct pushes provide no required review point, and GitHub's built-in branch rules cannot check that a proposed change has an OpenSpec record.

## Decision

Require pull requests for `main`, including for repository administrators, and block force pushes and branch deletion. Every PR must include a complete OpenSpec change: proposal and task files plus either a spec delta or an explicit `skip_specs: true` marker. The required OpenSpec workflow validates active changes and specs strictly and checks archived task completion. A macOS Swift test workflow is also required. Approving reviews are not required while the repository has a single maintainer.

PR workflows use read-only repository permissions, avoid privileged pull request events, and do not receive release signing secrets. Third-party actions and the OpenSpec CLI version are pinned for repeatability.

## Consequences

- All changes to `main` have a pull request and a structurally validated OpenSpec record.
- The maintainer can still merge a PR after the required checks pass without a second reviewer.
- Open pull requests from forks can run validation without access to release credentials.
- The rule verifies the presence and structure of OpenSpec artifacts; maintainers still review whether the change accurately describes the proposed implementation.

## Alternatives considered

- **Rely on contributor convention:** less automation, but allows a PR to omit its change record.
- **Require an approving review:** stronger multi-person review, but blocks a sole maintainer from merging their own PR.
- **Use a privileged pull request event for validation:** unnecessary access to repository secrets and write permissions for a read-only gate.
