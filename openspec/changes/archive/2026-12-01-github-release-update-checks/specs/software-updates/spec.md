# software-updates Specification

## Purpose

Describe how Gesture Window discovers published versions and communicates update availability to the user.

## ADDED Requirements

### Requirement: Check the published release
The app SHALL provide an on-demand update check against the configured HTTPS release feed and SHALL report whether the installed version is current or a newer version is available.

#### Scenario: A newer release is available
- **WHEN** the user starts a check and the feed contains a valid newer release
- **THEN** the app SHALL show the available version and a link to its published release

#### Scenario: The installed version is current
- **WHEN** the user starts a check and the latest valid release is not newer
- **THEN** the app SHALL report that the app is up to date

#### Scenario: The release feed cannot be checked
- **WHEN** the request fails or the response is invalid
- **THEN** the app SHALL show a recoverable check error without preventing normal app use

### Requirement: Offer optional automatic checks
The app SHALL allow the user to enable automatic update checks, which SHALL be disabled by default and SHALL run no more than once per day.

#### Scenario: Automatic checks are disabled
- **WHEN** the app launches while automatic checks are disabled
- **THEN** it SHALL NOT contact the release feed automatically

#### Scenario: Automatic checks are enabled
- **WHEN** the app launches and at least one day has passed since the previous check
- **THEN** it SHALL check the release feed

### Requirement: Keep manual checks available
The app SHALL keep a manual Check Now action available regardless of the automatic-check preference.

#### Scenario: Manual check with automatic checks disabled
- **WHEN** the user selects Check Now
- **THEN** the app SHALL perform a release check
