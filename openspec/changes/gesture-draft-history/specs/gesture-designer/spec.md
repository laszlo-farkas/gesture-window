## ADDED Requirements

### Requirement: Bounded local assignment history

The designer SHALL maintain a bounded, draft-only history for meaningful action and enabled-state edits, without saving settings or running any gesture or action.

#### Scenario: Undo, redo and branching
- **WHEN** a draft has local meaningful edits
- **THEN** Undo and Redo SHALL traverse up to the 32 retained snapshots.
- **WHEN** a meaningful edit occurs after Undo
- **THEN** Redo SHALL be discarded; a no-op edit SHALL preserve the existing branch.

#### Scenario: Reset captured baseline
- **WHEN** Reset Draft is chosen
- **THEN** the captured original assignment SHALL be restored and undo/redo history cleared.
- **WHEN** the current saved binding differs from the captured binding
- **THEN** Reset SHALL NOT rebase or authorize Apply.

#### Scenario: Explicit saved reload
- **WHEN** the current rule is stale, missing or duplicated
- **THEN** Apply SHALL remain blocked and Reload Saved MAY re-read current rules.
- **WHEN** Reload Saved establishes exactly one valid current rule
- **THEN** the new baseline SHALL have empty local history; a missing or duplicated rule SHALL remain blocked.

#### Scenario: Exact Apply and scope
- **WHEN** Apply is explicitly invoked on a valid ready draft
- **THEN** only the selected unchanged rule MAY be replaced; all other rules and wire format SHALL remain unchanged.
- **WHEN** draft history or its controls are used
- **THEN** actual actions, trackpad capture, AX permissions and new gesture types/counts SHALL NOT be introduced.
