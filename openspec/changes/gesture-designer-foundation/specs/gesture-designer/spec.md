## ADDED Requirements

### Requirement: Safe visual gesture drafts
The system SHALL present a native designer with a 3–5 finger-count, gesture-family, direction and context selector, an illustrative motion preview, action selection, and draft undo/reset. Preview and editing SHALL NOT execute gestures or alter saved preferences until explicit Apply.

#### Scenario: Preview a draft
- **WHEN** a user selects a gesture and plays the illustrative preview or changes a draft action
- **THEN** the preview SHALL show synthetic contact positions and SHALL NOT start new input capture, dispatch system actions or save the draft.

#### Scenario: Apply a supported edit
- **WHEN** the current rule is uniquely present, unchanged since the draft began, and belongs to an existing supported trigger
- **THEN** explicit Apply SHALL replace only that rule, preserving its trigger and all other saved preferences.

#### Scenario: Existing live gestures while designer is visible
- **WHEN** the designer is visible or a contact sequence was held across its visibility transition
- **THEN** incoming frames SHALL NOT dispatch a gesture action until the designer closes and held contacts have lifted.

### Requirement: Reject unavailable and ambiguous draft activation
The designer SHALL distinguish existing runtime capabilities from future exploration and reject unsupported or stale commits.

#### Scenario: Reserved native two-finger gesture or planned gesture/context
- **WHEN** a draft has an invalid two-finger count (which SHALL NOT be offered in the UI), pinch, hold, compound, or a context not implemented by the existing engine
- **THEN** the designer SHALL explain the limitation and SHALL NOT permit Apply or add a new binding.

#### Scenario: Diagonal disabled
- **WHEN** a draft selects a diagonal swipe while diagonal swipes are disabled
- **THEN** Apply SHALL be unavailable without enabling the toggle or changing saved settings.

#### Scenario: Duplicate, missing or stale rule
- **WHEN** the target rule is duplicated, missing or has changed after draft creation
- **THEN** Apply SHALL fail closed with an explanation and SHALL NOT overwrite current settings.
