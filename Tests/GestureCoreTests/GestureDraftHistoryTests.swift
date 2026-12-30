import XCTest
@testable import GestureCore

final class GestureDraftHistoryTests: XCTestCase {
    let rules = BindingRule.defaults

    func testMultiStepUndoRedoAndNoOpPreservesBranch() {
        var draft = GestureDesignerDraft(bindings: rules)
        let baseline = draft.assignment
        draft.setAction(.restore)
        let first = draft.assignment
        draft.setEnabled(false)
        let second = draft.assignment
        draft.setAction(.maximize)
        let third = draft.assignment
        XCTAssertTrue(draft.canUndo)
        XCTAssertFalse(draft.canRedo)
        draft.undo()
        XCTAssertEqual(draft.assignment, second)
        draft.undo()
        XCTAssertEqual(draft.assignment, first)
        draft.undo()
        XCTAssertEqual(draft.assignment, baseline)
        XCTAssertFalse(draft.canUndo)
        XCTAssertTrue(draft.canRedo)
        draft.setEnabled(baseline.enabled) // no-op must not discard redo
        XCTAssertTrue(draft.canRedo)
        draft.redo()
        XCTAssertEqual(draft.assignment, first)
        draft.redo()
        XCTAssertEqual(draft.assignment, second)
        draft.redo()
        XCTAssertEqual(draft.assignment, third)
        XCTAssertFalse(draft.canRedo)
    }

    func testNewBranchDiscardsRedoAndResetClearsAll() {
        var draft = GestureDesignerDraft(bindings: rules)
        let baseline = draft.assignment
        draft.setAction(.restore)
        draft.setEnabled(false)
        draft.undo()
        XCTAssertTrue(draft.canRedo)
        draft.setAction(.minimize)
        XCTAssertFalse(draft.canRedo)
        draft.undo()
        XCTAssertEqual(draft.assignment.action,.restore)
        XCTAssertTrue(draft.canReset)
        draft.reset()
        XCTAssertEqual(draft.assignment,baseline)
        XCTAssertFalse(draft.canUndo)
        XCTAssertFalse(draft.canRedo)
        XCTAssertFalse(draft.canReset)
        draft.undo(); draft.redo()
        XCTAssertEqual(draft.assignment,baseline)
    }

    func testHistoryRemainsBoundedInBothDirections() {
        var draft = GestureDesignerDraft(bindings: rules)
        for _ in 0..<100 { draft.setEnabled(!draft.assignment.enabled) }
        var undoCount = 0
        while draft.canUndo { draft.undo(); undoCount += 1 }
        XCTAssertEqual(undoCount,GestureDesignerDraft.historyLimit)
        var redoCount = 0
        while draft.canRedo { draft.redo(); redoCount += 1 }
        XCTAssertEqual(redoCount,GestureDesignerDraft.historyLimit)
        XCTAssertTrue(draft.canUndo)
    }

    func testResetDoesNotRebaseStaleRuleExplicitReloadDoes() throws {
        var draft = GestureDesignerDraft(bindings: rules)
        let original = draft.assignment
        draft.setAction(.restore)
        draft.setEnabled(false)
        var current = rules
        let index = try XCTUnwrap(current.firstIndex { $0.trigger == draft.selection.legacyTrigger })
        current[index].action = .minimize
        current[index].enabled = true
        draft.reset()
        XCTAssertEqual(draft.assignment,original)
        XCTAssertEqual(draft.status(bindings: current,diagonalSwipes: false),.staleBinding)
        XCTAssertEqual(draft.applying(to: current,diagonalSwipes: false),.failure(.staleBinding))
        draft.reload(bindings: current)
        XCTAssertEqual(draft.assignment,.init(action: .minimize,enabled: true))
        XCTAssertEqual(draft.status(bindings: current,diagonalSwipes: false),.unchanged)
        XCTAssertFalse(draft.canUndo)
        XCTAssertFalse(draft.canRedo)
    }

    func testReloadMissingDuplicateAndExactApplyRemainFailClosed() throws {
        var draft = GestureDesignerDraft(bindings: rules)
        let rule = try XCTUnwrap(draft.original)
        draft.setAction(.restore)
        let missing = rules.filter { $0.trigger != rule.trigger }
        draft.reload(bindings: missing)
        XCTAssertNil(draft.original)
        XCTAssertEqual(draft.status(bindings: missing,diagonalSwipes: false),.missingBinding)
        draft.reload(bindings: rules + [rule])
        XCTAssertNil(draft.original)
        XCTAssertEqual(draft.status(bindings: rules + [rule],diagonalSwipes: false),.duplicateBinding)
        draft.reload(bindings: rules)
        draft.setAction(.restore)
        draft.setEnabled(false)
        draft.undo()
        draft.redo()
        let result = try draft.applying(to: rules,diagonalSwipes: false).get()
        var expected = rules
        let index = try XCTUnwrap(expected.firstIndex { $0.trigger == rule.trigger })
        expected[index].action = .restore
        expected[index].enabled = false
        XCTAssertEqual(result,expected)
        XCTAssertEqual(rules[index],rule)
        draft.reload(bindings: result)
        XCTAssertEqual(draft.status(bindings: result,diagonalSwipes: false),.unchanged)
        XCTAssertFalse(draft.canUndo)
        XCTAssertFalse(draft.canRedo)
    }
}
