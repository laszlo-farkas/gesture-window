# P3 geometry rehearsal

## Isolation

The existing WindowManager uses AX window frames and NSScreen visible bounds for individual snapping. This new foundation deliberately does not call either, replace Placement or add runtime actions. A private layout rehearsal is independent of gesture binding Apply, existing 3–5 finger vocabulary and P1/P2. Two-finger gestures remain excluded; no additional gesture family is activated. Native illustrative controls only use fixed invented logical rectangles. No actual display IDs, user settings or real window frames; no live resize, movement, permission, scripting, or persistence.

## Geometry

Use explicit top-left global logical point rectangles, not CGRect auto-standardization. Validate finite positive geometry, coordinates and ends within ±100,000, dimensions at most 100,000, visible rectangle entirely inside display frame, synthetic identifiers bounded to ASCII 64 bytes, 1–8 distinct displays, independent backing scales 1 or 2. Negative origins and fractional visible bounds supported, non-overlapping display interiors only (mirrored/overlapping topologies fail closed). Largest positive overlap identifies an example display; exact ties, offscreen windows and malformed topology do not guess a destination.

Grid has 1–6 positive integer weight rows and columns (1–100 per weight), gap 0–64 logical points. For each axis: inward align visible frame to backing pixel bounds, subtract inter-cell pixel gaps, partition remaining integer pixels by cumulative weights and deterministic floor. Final edge equals inward-aligned visible edge and positive cells; impossible allocation fails without partial frame. Spans cover constituent cells and their internal gaps. Grid presets 2×2, 3×2, 3×3; custom 1:center:1 columns and 1:2 rows in the UI with bounded center adjustment. Core accepts more general bounded weights, not a released file schema. Scale 3 and arbitrary fractional backing scale deliberately not supported in this milestone.

## Group proposal and restore

Each of 1–36 distinct synthetic members has exact ID, explicit existing display ID, original finite frame that intersects some example display, target cell/span, positive min width/height and optional consistent max. A member must fit exactly. Do not silently clamp or claim actual app AX constraints; app size limits here are supplied invented values. No positive interior overlap between target rectangles, including on different display IDs. All members are validated before returning the value-only plan; any error returns no partial group. Sorting yields deterministic order regardless of input order. Changing grid weights is a new complete proposal; no actual native divider drag or group mutation.

Restore is a pure optimistic proposal, not rollback or execution: exact current member identities/target rectangles and exact topology snapshot (including visible frame and scale, order-independent) must match; otherwise reject whole restore. Original frames are retained exactly and may overlap as pre-existing state. No transaction claims for real windows or AX. Future live integration needs stable per-window/display identity, trustworthy fresh constraints, full preflight and revalidation, explicit user activation, cancellable grouped move/resize, observed actual frames, failure reporting and safe rollback/restore design. Never blindly force rollback after external changes. Spaces/Mission Control and native animation are separate feasibility/runtime gates.

## Verification and limitations

Run exact-source native XCTest, ARM64 build, owned synthetic offscreen states with valid custom mixed-scale group and rejected constraint/overlap. Test odd remainders, fractional negative coordinates, bounds, gap/span, custom weights, tie/offscreen, mirrored displays, malformed values, min/max and no-partial plan, stale restore. No physical trackpad, permissions, actual screenshots of user windows, mixed display hardware, ultrawide timing, real app constraints or release validation. P2 M4 acceptance plan remains unchanged.
