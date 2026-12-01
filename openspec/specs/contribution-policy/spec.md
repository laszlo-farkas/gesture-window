# contribution-policy Specification

## Purpose

Defines the contribution requirements for changes proposed to the protected `main` branch. It keeps implementation work linked to a reviewable and validated OpenSpec change.

## Requirements

### Requirement: Pull requests include an OpenSpec change
Every pull request targeting `main` SHALL include a complete OpenSpec change with a proposal and task list, and SHALL include either a spec delta or an explicit `skip_specs: true` declaration.

#### Scenario: Pull request includes an active OpenSpec change
- **WHEN** a pull request targets `main` and adds or updates an active change with proposal, tasks, and required spec artifacts
- **THEN** the OpenSpec gate SHALL validate the change and allow its status check to pass when valid

#### Scenario: Pull request includes an archived OpenSpec change
- **WHEN** a pull request targets `main` and adds or updates an archived change with proposal, completed tasks, and required spec artifacts
- **THEN** the OpenSpec gate SHALL validate repository specs and archived task completion before passing

#### Scenario: Pull request has no complete OpenSpec change
- **WHEN** a pull request targets `main` without a qualifying OpenSpec change
- **THEN** the OpenSpec gate SHALL fail and explain the required artifact paths

### Requirement: Main branch accepts changes through pull requests only
The `main` branch SHALL require a pull request and passing OpenSpec and Swift test checks before changes can be merged, and SHALL reject direct pushes, force pushes, and deletion, including attempts by repository administrators.

#### Scenario: Pull request checks pass
- **WHEN** a pull request targets `main`, includes a valid OpenSpec change, and all required checks pass
- **THEN** the change SHALL be eligible for merge

#### Scenario: A direct push is attempted
- **WHEN** a user attempts to push a commit directly to `main`
- **THEN** GitHub SHALL reject the push

#### Scenario: A force push or branch deletion is attempted
- **WHEN** a user attempts to force-push to or delete `main`
- **THEN** GitHub SHALL reject the operation
