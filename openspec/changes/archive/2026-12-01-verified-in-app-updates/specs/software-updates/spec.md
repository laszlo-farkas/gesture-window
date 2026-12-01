# Spec Delta

## MODIFIED Requirements

### Requirement: Check the published release
The app SHALL provide an on-demand update check against the configured HTTPS release feed and SHALL report whether the installed version is current or a newer version is available.

#### Scenario: A newer release is available
- **WHEN** the user starts a check and the feed contains a valid newer release
- **THEN** the app SHALL show the available version and an Install Update action

#### Scenario: The installed version is current
- **WHEN** the user starts a check and the latest valid release is not newer
- **THEN** the app SHALL report that the app is up to date

#### Scenario: The release feed cannot be checked
- **WHEN** the request fails or the response is invalid
- **THEN** the app SHALL show a recoverable check error without preventing normal app use

## ADDED Requirements

### Requirement: Verify update downloads before installation
The app SHALL install an update only after verifying its checksum, application identity and version, and expected Developer ID signature.

#### Scenario: Valid release is downloaded
- **WHEN** the user installs an available release and the archive checksum and app validation succeed
- **THEN** the app SHALL stage the validated app for replacement

#### Scenario: Download or validation fails
- **WHEN** the archive is incomplete, its checksum is invalid, or the app identity, version, or signature is unexpected
- **THEN** the app SHALL reject the update and leave the installed app in place

### Requirement: Replace and reopen the app safely
The app SHALL replace itself using a helper that waits for the running app to exit, stages replacement on the same volume, reopens the updated app, and restores the previous app if replacement or launch fails.

#### Scenario: Update succeeds
- **WHEN** the staged update is valid and the updater helper replaces the app successfully
- **THEN** the helper SHALL open the updated app and remove the previous app after launch succeeds

#### Scenario: Updated app cannot be opened
- **WHEN** replacement completes but the updated app cannot be launched
- **THEN** the helper SHALL restore and reopen the previous app
