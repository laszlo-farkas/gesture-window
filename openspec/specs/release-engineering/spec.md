# Release Engineering Specification

## Purpose

Defines the repeatable release process for producing signed and notarized Gesture Window builds from versioned source and publishing verifiable artifacts.

## Requirements

### Requirement: Build and verify a release artifact from a matching version tag
The release workflow SHALL run the project checks, build for Apple Silicon, sign with Developer ID, obtain Apple notarization acceptance, staple the ticket, and verify the resulting app before publishing it.

#### Scenario: Release tag matches bundle version
- **WHEN** a `vMAJOR.MINOR.PATCH` tag is pushed and matches the bundle version
- **THEN** the workflow SHALL run checks and produce a signed, notarized Apple Silicon app archive

#### Scenario: Tag version does not match
- **WHEN** the pushed tag differs from the bundle version
- **THEN** the workflow SHALL fail before packaging the release

#### Scenario: Notarization or verification fails
- **WHEN** Apple rejects notarization or package verification fails
- **THEN** the workflow SHALL not publish the release artifact

### Requirement: Publish checksummed release assets only after packaging succeeds
The system SHALL publish the Apple Silicon ZIP and its SHA-256 sidecar as a GitHub Release only after the package job succeeds.

#### Scenario: Package job succeeds for a release tag
- **WHEN** CI has produced the verified archive and checksum for a tag
- **THEN** the workflow SHALL publish both assets under the matching release version

#### Scenario: Package job fails
- **WHEN** CI does not produce the required release artifacts
- **THEN** the publish job SHALL not create a release

### Requirement: Keep release credentials in protected CI configuration
Signing identity selection and Apple signing/notarization secrets SHALL be supplied through the protected GitHub release environment and SHALL NOT be embedded in the repository source.

#### Scenario: Release job receives credentials
- **WHEN** a release job runs in its protected environment
- **THEN** the signing and notarization tools SHALL receive credentials from configured environment values and secrets

#### Scenario: Required credential is missing
- **WHEN** a required release credential is absent or invalid
- **THEN** the release job SHALL fail before signing or publication
