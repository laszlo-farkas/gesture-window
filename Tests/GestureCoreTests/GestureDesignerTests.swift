import XCTest
@testable import GestureCore

final class GestureDesignerTests: XCTestCase {
    let rules = BindingRule.defaults
    let selection = DesignerSelection()
    func testSupportedFingerCountsAndRuntimeRejection() {
        XCTAssertEqual(DesignerSelection.fingerChoices, [3,4,5])
        for count in [0,1,2,6,9] {
            let s = DesignerSelection(fingers: count)
            XCTAssertNil(s.legacyTrigger)
            XCTAssertEqual(GestureDesignerDraft(selection: s, bindings: rules).status(bindings: rules, diagonalSwipes: true), .reservedFingerCount)
            let trigger = Trigger(.swipe, fingers: count, direction: .right)
            XCTAssertNil(GestureBindingResolution.action(for: trigger, in: [.init(trigger: trigger, action: .maximize, enabled: true)], diagonalSwipes: true))
            XCTAssertTrue(GestureIllustration.points(for: s, progress: 0.5).isEmpty)
        }
    }

    func testExistingBindingsAndDiagonalGate() {
        for rule in rules {
            let expected: Action? = rule.enabled && rule.action != .none ? rule.action : nil
            XCTAssertEqual(GestureBindingResolution.action(for: rule.trigger, in: rules, diagonalSwipes: true), expected)
            XCTAssertEqual(GestureBindingResolution.action(for: rule.trigger, in: rules, diagonalSwipes: false), rule.trigger.direction?.isDiagonal == true ? nil : expected)
        }
        let d = GestureDesignerDraft(selection: .init(direction: .upRight), bindings: rules)
        XCTAssertEqual(d.status(bindings: rules, diagonalSwipes: false), .diagonalDisabled)
    }

    func testPlannedVocabularyNeverRoutes() {
        for g in [DesignerGesture.pinch, .hold, .compound] {
            let s = DesignerSelection(gesture: g)
            XCTAssertNil(s.legacyTrigger)
            var d = GestureDesignerDraft(selection: s, bindings: rules)
            d.setAction(.maximize)
            XCTAssertEqual(d.applying(to: rules, diagonalSwipes: true), .failure(.plannedGesture))
        }
        for c in DesignerContext.allCases where c != .anywhere {
            let s = DesignerSelection(context: c)
            XCTAssertNil(s.legacyTrigger)
            XCTAssertEqual(GestureDesignerDraft(selection: s, bindings: rules).applying(to: rules, diagonalSwipes: true), .failure(.plannedContext))
        }
    }

    func testExactMutationAndUnrelatedConcurrentEdit() throws {
        var d = GestureDesignerDraft(selection: selection, bindings: rules)
        XCTAssertEqual(d.status(bindings: rules, diagonalSwipes: false), .unchanged)
        d.setAction(.restore)
        var current = rules
        let index = try XCTUnwrap(current.firstIndex { $0.trigger == selection.legacyTrigger })
        let other = (index + 1) % current.count
        current[other].enabled.toggle()
        let result = try d.applying(to: current, diagonalSwipes: false).get()
        var expected = current
        expected[index].action = .restore
        expected[index].enabled = true
        XCTAssertEqual(result, expected)
        XCTAssertEqual(d.status(bindings: result, diagonalSwipes: false), .staleBinding)
    }

    func testMissingDuplicateConflictAndStale() throws {
        var d = GestureDesignerDraft(selection: selection, bindings: rules)
        d.setAction(.restore)
        let rule = try XCTUnwrap(d.original)
        let missing = rules.filter { $0.trigger != rule.trigger }
        XCTAssertEqual(d.applying(to: missing, diagonalSwipes: false), .failure(.missingBinding))
        var duplicate = rule
        duplicate.enabled = false
        XCTAssertEqual(d.applying(to: rules + [duplicate], diagonalSwipes: true), .failure(.duplicateBinding))
        XCTAssertNil(GestureBindingResolution.action(for: rule.trigger, in: rules + [duplicate], diagonalSwipes: true))
        var stale = rules
        let index = try XCTUnwrap(stale.firstIndex(of: rule))
        stale[index].action = .minimize
        XCTAssertEqual(d.applying(to: stale, diagonalSwipes: true), .failure(.staleBinding))
    }

    func testUndoResetAndInvalidAssignment() {
        var d = GestureDesignerDraft(selection: selection, bindings: rules)
        let original = d.assignment
        d.setAction(.restore)
        XCTAssertTrue(d.canUndo)
        d.undo()
        XCTAssertEqual(d.assignment, original)
        XCTAssertFalse(d.canUndo)
        d.setAction(.none)
        d.setEnabled(true)
        XCTAssertEqual(d.status(bindings: rules, diagonalSwipes: true), .invalidAssignment)
        d.reset()
        XCTAssertEqual(d.assignment, original)
        XCTAssertFalse(d.canUndo)
    }

    func testIllustrationBoundsAndMovement() {
        for count in [3,4,5] {
            for g in DesignerGesture.allCases {
                for dir in Direction.allCases {
                    let s = DesignerSelection(fingers: count, gesture: g, direction: dir)
                    for progress in [-1,0,0.5,1,2,Double.nan] {
                        let pts = GestureIllustration.points(for: s, progress: progress)
                        XCTAssertEqual(pts.count, count)
                        XCTAssertTrue(pts.allSatisfy{ (0...1).contains($0.x) && (0...1).contains($0.y) })
                    }
                }
            }
        }
        let s = DesignerSelection(direction: .right)
        XCTAssertGreaterThan(GestureIllustration.points(for: s, progress: 1)[0].x, GestureIllustration.points(for: s, progress: 0)[0].x)
    }

    func testDesignerGateWaitsForFullLift() {
        var gate = DesignerInputGate()
        XCTAssertTrue(gate.allowsFrame(designerVisible: false, hasContacts: true))
        gate.transitioned(hadContacts: true)
        XCTAssertFalse(gate.allowsFrame(designerVisible: true, hasContacts: true))
        gate.transitioned(hadContacts: false) // stalled bookkeeping is not an observed lift
        XCTAssertFalse(gate.allowsFrame(designerVisible: false, hasContacts: true))
        XCTAssertFalse(gate.allowsFrame(designerVisible: false, hasContacts: false))
        XCTAssertTrue(gate.allowsFrame(designerVisible: false, hasContacts: true))
        XCTAssertFalse(gate.allowsFrame(designerVisible: true, hasContacts: false))
        gate.transitioned(hadContacts: false)
        XCTAssertTrue(gate.allowsFrame(designerVisible: false, hasContacts: true))
    }

    func testTwoFingerTapAndSwipeNeverRecognized() {
        for shift in [0.0,0.35] {
            var recognizer = Recognizer()
            func frame(_ contacts: [Contact], _ time: Double) -> FrameResult {
                contacts.withUnsafeBufferPointer {
                    recognizer.consume($0, at: time, width: 120, height: 75, leftZone: 0, rightZone: 0, typing: false, diagonalSwipes: true)
                }
            }
            func row(_ dx: Double) -> [Contact] {
                [Contact(id: 1, point: Point(0.23+dx,0.5), major: 5), Contact(id: 2, point: Point(0.30+dx,0.5), major: 5)]
            }
            XCTAssertTrue(frame(row(0),0).signals.isEmpty)
            XCTAssertTrue(frame(row(shift),0.12).signals.isEmpty)
            XCTAssertTrue(frame([],0.2).signals.isEmpty)
        }
    }
}
