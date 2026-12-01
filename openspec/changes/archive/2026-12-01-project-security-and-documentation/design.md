# Design

## Context

The repository already contains user-facing setup and release documentation. This change records the documentation and repository security decisions as a retrospective, documentation-only OpenSpec change. The existing app behavior and release workflow are outside its scope.

## Goals / Non-Goals

**Goals:** Keep project guidance in English, make security reporting and support links easy to find, and preserve the repository's public source boundary.

**Non-Goals:** Change app code, add telemetry, change signing credentials, or introduce a new runtime capability.

## Decisions

- Keep product and contributor guidance in Markdown at the repository root, with security reporting details in `SECURITY.md`. This keeps instructions visible in the repository and GitHub's standard security entry point.
- Keep architectural decisions in numbered ADR documents under `docs/adr/`, with an index linking each decision. This separates rationale from operational instructions.
- Keep workflow credentials in GitHub Actions secrets and local signing credentials in Keychain; documentation describes secret names and handling without recording secret values.
- Use a docs-only OpenSpec change (`skip_specs: true`) because no application capability or behavior is changed.

## Risks / Trade-offs

- Historical records may not preserve every intermediate implementation detail → Use repository history and the current source behavior as the evidence boundary, and keep each change scoped to a coherent capability.
- Documentation can drift from implementation → Keep verification commands and feature descriptions tied to observable repository files and OpenSpec validation.

## Migration Plan

No runtime migration is required. Add and index the documentation, validate it, and archive this retrospective change after the repository documentation is reviewed.
