## P0 private implementation

- [x] Add pure designer selection/draft eligibility, undo/reset, exact-rule commit and runtime binding resolution.
- [x] Integrate native Gesture Designer settings page with illustrative action-free motion preview, capability/conflict explanation and explicit apply.
- [x] Validate unsupported two-finger/planned choices, duplicate/stale/disabled mapping and preservation with focused core tests and native offscreen fixture.
- [x] Run exact-source ARM64 build and existing regressions; document private checkpoint and preserve all current dirty work.
- [ ] Authorized manual hardware/native gesture/permissions and release gate (not part of this private cycle).

Later phases are roadmap only; each requires its own OpenSpec acceptance change before implementation.

Private synthetic verification: 42 XCTest cases passed (39 core, 3 app); four native offscreen designer states inspected (supported dark, planned dark, diagonal-off light and compact dark). ARM64 SwiftPM debug executable built. No ordinary app launch, real trackpad or permission changes. The remaining hardware gate is deliberately unchecked.
