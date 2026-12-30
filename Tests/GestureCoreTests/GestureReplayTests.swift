import XCTest
@testable import GestureCore

final class GestureReplayTests: XCTestCase {
    let rules = BindingRule.defaults

    func testEveryClearSupportedGestureForAllProfiles() {
        for tuning in RecognitionTuning.allCases {
            for trigger in Trigger.all {
                let selection = DesignerSelection(fingers: trigger.fingers, gesture: trigger.kind == .tap ? .tap : .swipe,
                                                  direction: trigger.direction ?? .right)
                let result = GestureReplay.run(selection: selection, tuning: tuning, sample: .clear,
                                               bindings: rules, diagonalSwipes: true)
                XCTAssertEqual(result.recognized, trigger, "\(tuning): \(trigger.label)")
                XCTAssertEqual(result.frameCount, 4)
                XCTAssertNil(result.cancellation)
            }
        }
    }

    func testShortSwipeSensitivityMonotonicAndDefaultUnchanged() {
        for fingers in 3...5 {
            for direction in Direction.allCases {
                let s = DesignerSelection(fingers: fingers, direction: direction)
                let results = RecognitionTuning.allCases.map {
                    GestureReplay.run(selection: s, tuning: $0, sample: .short, bindings: rules, diagonalSwipes: true)
                }
                XCTAssertNil(results[0].recognized)
                XCTAssertNil(results[1].recognized)
                XCTAssertEqual(results[2].recognized, s.legacyTrigger, "\(direction)")
                XCTAssertEqual(results[2], GestureReplay.run(selection: s, tuning: .responsive, sample: .short, bindings: rules, diagonalSwipes: true))
            }
        }
        XCTAssertEqual(RecognitionTuning.balanced.cardinalDistance, 10)
    }

    func testCancellationAndNoLiftNeverRecognize() {
        let cases: [(GestureReplaySample, RecognitionCancellation?)] = [
            (.typing, .typing), (.lateContact, .changedCohort), (.interruption, .discontinuity),
            (.reversedTime, .discontinuity), (.duplicateContact, .invalidFrame), (.held, nil)]
        for fingers in 3...5 {
            for gesture in [DesignerGesture.tap, .swipe] {
                for (sample, reason) in cases {
                    let result = GestureReplay.run(selection: .init(fingers: fingers, gesture: gesture),
                                                   tuning: .balanced, sample: sample, bindings: rules, diagonalSwipes: true)
                    XCTAssertNil(result.recognized, "\(fingers) \(gesture) \(sample)")
                    XCTAssertEqual(result.cancellation, reason)
                }
            }
        }
    }

    func testUnsupportedAndPlannedNeverGenerateFrames() {
        for selection in [DesignerSelection(fingers: 2), .init(gesture: .pinch), .init(context: .dock)] {
            let result = GestureReplay.run(selection: selection, tuning: .balanced, sample: .clear, bindings: rules, diagonalSwipes: true)
            XCTAssertNil(result.recognized)
            XCTAssertNil(result.expected)
            XCTAssertEqual(result.frameCount, 0)
        }
    }

    func testConflictsAndDiagnosticParity() throws {
        let selection = DesignerSelection()
        let trigger = try XCTUnwrap(selection.legacyTrigger)
        let rule = try XCTUnwrap(rules.first { $0.trigger == trigger })
        var disabled = rule
        disabled.enabled = false
        var noAction = rule
        noAction.action = .none
        let absent = rules.filter { $0.trigger != trigger }
        let variants: [([BindingRule], BindingDiagnostic, Action?)] = [
            (rules, .mapped(.rightHalf), .rightHalf),
            (absent + [disabled], .disabled, nil),
            (absent + [noAction], .noAction, nil),
            (absent, .missing, nil),
            (rules + [disabled], .duplicate, nil)]
        for (bindings, diagnostic, action) in variants {
            let result = GestureReplay.run(selection: selection, tuning: .balanced, sample: .clear, bindings: bindings, diagonalSwipes: false)
            XCTAssertEqual(result.diagnostic, diagnostic)
            XCTAssertEqual(GestureBindingResolution.action(for: trigger, in: bindings, diagonalSwipes: false), action)
        }
        let diagonal = DesignerSelection(direction: .upRight)
        let result = GestureReplay.run(selection: diagonal, tuning: .balanced, sample: .clear, bindings: rules, diagonalSwipes: false)
        XCTAssertNil(result.recognized)
        XCTAssertEqual(result.diagnostic, .diagonalOff)
    }

    private func row(_ distance: Double = 0, ids: [Int32] = [1,2,3]) -> [Contact] {
        ids.enumerated().map { Contact(id: $0.element, point: Point(0.3 + Double($0.offset) * 0.06 + distance / 120, 0.55), major: 5) }
    }
    private func frame(_ r: inout Recognizer, _ row: [Contact], _ time: Double, width: Double = 120, left: Double = 0) -> FrameResult {
        row.withUnsafeBufferPointer { r.consume($0, at: time, width: width, height: 75, leftZone: left, rightZone: 0) }
    }

    func testInterruptedHeldContactsNeedActualLiftAndFreshGesture() {
        for interruption in [0.8, 0.10] {
            var r = Recognizer()
            _ = frame(&r, row(), 0)
            _ = frame(&r, row(20), 0.15)
            XCTAssertEqual(frame(&r, row(20), interruption).cancellation, .discontinuity)
            XCTAssertTrue(frame(&r, row(35), interruption + 0.08).signals.isEmpty)
            XCTAssertTrue(frame(&r, [], interruption + 0.15).signals.isEmpty)
            _ = frame(&r, row(), interruption + 0.20)
            XCTAssertEqual(frame(&r, [], interruption + 0.30).signals, [.gesture(.init(.tap, fingers: 3))])
        }
    }

    func testMalformedFramesQuarantineAndRecover() {
        let badRows: [[Contact]] = [row() + [row()[0]], [.init(id: 1, point: Point(.nan, 0.5), major: 5)],
                                   [.init(id: 1, point: Point(0.2, 0.5), major: .infinity)]]
        for bad in badRows {
            var r = Recognizer()
            _ = frame(&r, row(), 0)
            _ = frame(&r, row(18), 0.15)
            XCTAssertEqual(frame(&r, bad, 0.17).cancellation, .invalidFrame)
            XCTAssertTrue(frame(&r, row(), 0.18).signals.isEmpty)
            XCTAssertTrue(frame(&r, [], 0.20).signals.isEmpty)
            _ = frame(&r, row(), 0.30)
            XCTAssertEqual(frame(&r, [], 0.40).signals, [.gesture(.init(.tap, fingers: 3))])
        }
        var r = Recognizer()
        XCTAssertEqual(frame(&r, row(), .nan).cancellation, .invalidFrame)
        XCTAssertEqual(frame(&r, row(), 0, width: 0).cancellation, .invalidFrame)
    }

    func testAllContactsReplacedAndReusedIdentityCancel() {
        var r = Recognizer()
        _ = frame(&r, row(), 0)
        _ = frame(&r, row(18), 0.15)
        XCTAssertEqual(frame(&r, row(18, ids: [4,5,6]), 0.17).cancellation, .changedCohort)
        XCTAssertTrue(frame(&r, [], 0.20).signals.isEmpty)
        _ = frame(&r, row(), 0.30)
        _ = frame(&r, row(18), 0.45)
        _ = frame(&r, row(18, ids: [1,2]), 0.47)
        XCTAssertEqual(frame(&r, row(18), 0.49).cancellation, .changedCohort)
        XCTAssertTrue(frame(&r, [], 0.52).signals.isEmpty)
    }

    func testSequentialContactsCannotAccumulateIntoThreeFingerTap() {
        var r = Recognizer()
        _ = frame(&r, row(ids: [1]), 0)
        // No simultaneous three-finger cohort occurred: old contact was lost.
        XCTAssertEqual(frame(&r, row(ids: [2,3]), 0.08).cancellation, .changedCohort)
        XCTAssertTrue(frame(&r, [], 0.13).signals.isEmpty)
        _ = frame(&r, row(ids: [1,2]), 0.20)
        XCTAssertEqual(frame(&r, row(ids: [2,3]), 0.27).cancellation, .changedCohort)
        XCTAssertTrue(frame(&r, [], 0.32).signals.isEmpty)
        // Ordinary staggered arrival with all earlier contacts still present remains supported.
        _ = frame(&r, row(ids: [1]), 0.40)
        _ = frame(&r, row(ids: [1,2]), 0.43)
        _ = frame(&r, row(ids: [1,2,3]), 0.46)
        XCTAssertEqual(frame(&r, [], 0.52).signals, [.gesture(.init(.tap, fingers: 3))])
    }

    func testStallCancellationAndIdleTimeoutFreshSequence() {
        var r = Recognizer()
        _ = frame(&r, row(), 0)
        r.cancelUntilLift()
        XCTAssertTrue(frame(&r, row(18), 0.80).signals.isEmpty)
        XCTAssertTrue(frame(&r, [], 0.90).signals.isEmpty)
        _ = frame(&r, row(), 5)
        XCTAssertEqual(frame(&r, [], 5.1).signals, [.gesture(.init(.tap, fingers: 3))])
    }

    func testRestartQuarantineDoesNotReuseIdentityAcrossGenerations() {
        var gate = RestartLiftGate()
        gate.restarted(hadUnresolvedContacts: false, deviceCount: 2)
        XCTAssertTrue(gate.allowsFrame(device: 1, validEmpty: false))
        gate.restarted(hadUnresolvedContacts: true, deviceCount: 2)
        XCTAssertFalse(gate.allowsFrame(device: 1, validEmpty: false))
        XCTAssertFalse(gate.allowsFrame(device: 1, validEmpty: true))
        XCTAssertTrue(gate.allowsFrame(device: 1, validEmpty: false))
        XCTAssertFalse(gate.allowsFrame(device: 2, validEmpty: false))
        gate.restarted(hadUnresolvedContacts: false, deviceCount: 1)
        XCTAssertFalse(gate.allowsFrame(device: 1, validEmpty: false))
        XCTAssertFalse(gate.allowsFrame(device: 1, validEmpty: true))
        XCTAssertFalse(gate.isQuarantined)
        XCTAssertTrue(gate.allowsFrame(device: 1, validEmpty: false))
        gate.restarted(hadUnresolvedContacts: false, deviceCount: 2)
        XCTAssertTrue(gate.allowsFrame(device: 2, validEmpty: false))
    }

    func testEdgeEndsOneTimeOnInvalidFrame() {
        var r = Recognizer()
        _ = frame(&r, [.init(id: 1, point: Point(0.05, 0.2), major: 5)], 0, left: 0.1)
        XCTAssertTrue(frame(&r, [.init(id: 1, point: Point(0.05, 0.4), major: 5)], 0.2, left: 0.1).signals.contains(.edgeStarted(.left)))
        XCTAssertEqual(frame(&r, row(), .nan, left: 0.1).signals, [.edgeEnded])
        XCTAssertTrue(frame(&r, row(), 0.3, left: 0.1).signals.isEmpty)
        XCTAssertTrue(frame(&r, [], 0.4, left: 0.1).signals.isEmpty)
    }
}
