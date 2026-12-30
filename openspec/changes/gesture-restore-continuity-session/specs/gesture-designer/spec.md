## ADDED Requirements

### Requirement: Synthetic restore continuity seam
The model SHALL maintain one owner per attached fictional incarnation within a bounded explicitly sequenced session, without accessing or mutating real windows.

#### Scenario: Lifecycle or event uncertainty
- **WHEN** a lifecycle is ambiguous, an incarnation is reused, capacity is exhausted, a sequence gap/duplicate occurs or topology changes
- **THEN** the session SHALL retire and SHALL NOT issue a recoverable restore proposal.

#### Scenario: Verified fictional placement
- **WHEN** begin binds an exact planned original and an exact matching completion witness arrives in sequence
- **THEN** the ledger SHALL validate exact target and issue at most one owner-bound ticket without running an action.

#### Scenario: Independent change
- **WHEN** an independently observed change arrives for that owner, even with equal frame geometry
- **THEN** pending placement and active ticket SHALL be revoked; an unrelated properly sequenced owner event SHALL NOT replace the selected owner's ticket.

#### Scenario: Fresh readback
- **WHEN** exact current ticket, identity, frame, display and topology epoch/snapshot match a separate fictional read
- **THEN** one pure prior-frame proposal MAY be returned.
- **WHEN** the current read differs, the session SHALL retire; a foreign or obsolete ticket SHALL NOT consume the current ticket.

#### Scenario: Runtime boundary
- **WHEN** this seam is used in rehearsal
- **THEN** it SHALL NOT fabricate actual identity/event completeness, invoke actual restore, discover source windows or displays, request permissions, alter settings or add gesture features.
