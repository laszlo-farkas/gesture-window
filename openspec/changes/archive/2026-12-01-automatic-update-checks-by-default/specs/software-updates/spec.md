# Spec Delta

## MODIFIED Requirements

### Requirement: Offer optional automatic checks
The app SHALL allow the user to enable or disable automatic update checks, SHALL enable them by default for a fresh preference state, and SHALL run them no more than once per day.

#### Scenario: Automatic checks are disabled
- **WHEN** the user turns automatic checks off and the app launches
- **THEN** the app SHALL NOT contact the release feed automatically

#### Scenario: Automatic checks use the default preference
- **WHEN** the app launches with no saved automatic-check preference
- **THEN** automatic update checks SHALL be enabled

#### Scenario: Automatic checks are enabled
- **WHEN** the app launches and at least one day has passed since the previous check
- **THEN** it SHALL check the release feed
