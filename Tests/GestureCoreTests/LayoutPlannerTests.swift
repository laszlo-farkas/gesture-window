import XCTest
@testable import GestureCore

final class LayoutPlannerTests: XCTestCase {
    let a = LayoutDisplay(id: "A", frame: .init(x: 0,y: 0,width: 101,height: 101),
                          visible: .init(x: 0,y: 3,width: 101,height: 95), scale: 1)
    let b = LayoutDisplay(id: "B", frame: .init(x: -99,y: 0,width: 99,height: 101),
                          visible: .init(x: -98.8,y: 2.2,width: 98.6,height: 94.6), scale: 2)
    let grid = LayoutGrid(columns: [1,1], rows: [1,1], gap: 1)

    func testOddRemainderAndGapPreserveVisibleBounds() throws {
        let x = try LayoutPlanner.frame(on: a, grid: grid, cell: .init(column: 0,row: 0))
        let y = try LayoutPlanner.frame(on: a, grid: grid, cell: .init(column: 1,row: 1))
        XCTAssertEqual(x, .init(x: 0,y: 3,width: 50,height: 47))
        XCTAssertEqual(y, .init(x: 51,y: 51,width: 50,height: 47))
        let span = try LayoutPlanner.frame(on: a, grid: grid, cell: .init(column: 0,row: 0,columnSpan: 2,rowSpan: 2))
        XCTAssertEqual(span, a.visible)
    }

    func testNegativeFractionalOriginAndRetinaPixelAlignment() throws {
        let all = try LayoutPlanner.frame(on: b, grid: grid, cell: .init(column: 0,row: 0,columnSpan: 2,rowSpan: 2))
        XCTAssertEqual(all, .init(x: -98.5,y: 2.5,width: 98,height: 94))
        let c = try LayoutPlanner.frame(on: b, grid: grid, cell: .init(column: 0,row: 0))
        let d = try LayoutPlanner.frame(on: b, grid: grid, cell: .init(column: 1,row: 0))
        XCTAssertEqual(c.maxX + 1, d.x)
        for value in [c.x,c.y,c.width,c.height,d.x,d.y,d.width,d.height] {
            XCTAssertEqual(value * 2, (value * 2).rounded())
        }
    }

    func testWeightedCustomGridAndColumnSpans() throws {
        let display = LayoutDisplay(id: "Wide", frame: .init(x: 0,y: 0,width: 1200,height: 600),
                                    visible: .init(x: 0,y: 0,width: 1200,height: 600), scale: 1)
        let custom = LayoutGrid(columns: [1,2,1], rows: [1,2], gap: 0)
        XCTAssertEqual(try LayoutPlanner.frame(on: display, grid: custom, cell: .init(column: 1,row: 1)),
                       .init(x: 300,y: 200,width: 600,height: 400))
        XCTAssertEqual(try LayoutPlanner.frame(on: display, grid: custom, cell: .init(column: 1,row: 0,columnSpan: 2,rowSpan: 2)),
                       .init(x: 300,y: 0,width: 900,height: 600))
    }

    func testAllUniformGridPresetsCoverNoGapDisplay() throws {
        for (columns, rows) in [(2,2),(3,2),(3,3),(6,6)] {
            let g = LayoutGrid(columns: Array(repeating: 1,count: columns), rows: Array(repeating: 1,count: rows))
            var area: Double = 0
            for row in 0..<rows {
                for col in 0..<columns {
                    let r = try LayoutPlanner.frame(on: a, grid: g, cell: .init(column: col,row: row))
                    area += r.width * r.height
                    XCTAssertGreaterThan(r.width, 0)
                    XCTAssertGreaterThan(r.height, 0)
                }
            }
            XCTAssertEqual(area, a.visible.width * a.visible.height)
        }
    }

    func testInvalidGridAndCellAreBounded() {
        for g in [LayoutGrid(columns: [], rows: [1]), .init(columns: [0],rows: [1]),
                  .init(columns: Array(repeating: 1,count: 7), rows: [1]),
                  .init(columns: [Int.max],rows: [1]), .init(columns: [1],rows: [1],gap: 65)] {
            XCTAssertThrowsError(try LayoutPlanner.frame(on: a, grid: g, cell: .init(column: 0,row: 0))) {
                XCTAssertEqual($0 as? LayoutIssue, .invalidGrid)
            }
        }
        for cell in [LayoutCell(column: -1,row: 0), .init(column: Int.max,row: 0),
                     .init(column: 0,row: 0,columnSpan: Int.max), .init(column: 1,row: 1,rowSpan: 2)] {
            XCTAssertThrowsError(try LayoutPlanner.frame(on: a, grid: grid, cell: cell)) {
                XCTAssertEqual($0 as? LayoutIssue, .invalidCell)
            }
        }
        XCTAssertThrowsError(try LayoutPlanner.frame(on: a, grid: .init(columns: [1,100,1], rows: [1],gap: 40),
                                                      cell: .init(column: 0,row: 0))) {
            XCTAssertEqual($0 as? LayoutIssue, .insufficientSpace)
        }
    }

    func testInvalidDisplayAndOverlapReject() {
        let malformed = [
            LayoutDisplay(id: "nan", frame: .init(x: .nan,y: 0,width: 100,height: 100), visible: a.visible, scale: 1),
            .init(id: "outside", frame: a.frame, visible: .init(x: -1,y: 0,width: 100,height: 100), scale: 1),
            .init(id: "scale", frame: a.frame, visible: a.visible, scale: 3),
            .init(id: "huge", frame: .init(x: 0,y: 0,width: .infinity,height: 100), visible: a.visible, scale: 2)
        ]
        for d in malformed {
            XCTAssertThrowsError(try LayoutPlanner.frame(on: d, grid: grid, cell: .init(column: 0,row: 0))) {
                XCTAssertEqual($0 as? LayoutIssue, .invalidDisplay)
            }
        }
        let overlapping = LayoutDisplay(id: "other",frame: a.frame,visible: a.visible,scale: 2)
        XCTAssertThrowsError(try LayoutPlanner.display(containing: a.frame, in: [a,overlapping])) {
            XCTAssertEqual($0 as? LayoutIssue, .overlappingDisplays)
        }
        XCTAssertThrowsError(try LayoutPlanner.display(containing: a.frame, in: [a,a])) {
            XCTAssertEqual($0 as? LayoutIssue, .invalidDisplay)
        }
    }

    func testDisplaySelectionUsesOverlapAndRejectsTieOrOffscreen() throws {
        let cross = LayoutRect(x: -20,y: 20,width: 50,height: 40)
        XCTAssertEqual(try LayoutPlanner.display(containing: cross, in: [a,b]), "A")
        XCTAssertEqual(try LayoutPlanner.display(containing: cross, in: [b,a]), "A")
        for r in [LayoutRect(x: -20,y: 20,width: 40,height: 30), .init(x: 300,y: 0,width: 40,height: 30)] {
            XCTAssertThrowsError(try LayoutPlanner.display(containing: r, in: [a,b])) {
                XCTAssertEqual($0 as? LayoutIssue, .ambiguousDisplay)
            }
        }
    }

    private func member(_ id: String, on display: String = "A", column: Int = 0,
                        constraint: LayoutConstraint = .init()) -> LayoutMember {
        .init(id: id, displayID: display, original: .init(x: 5,y: 5,width: 30,height: 30),
              cell: .init(column: column,row: 0), constraint: constraint)
    }

    func testMultiDisplayPlanAndOrderIndependentRestore() throws {
        let members = [member("one",column: 0), member("two",column: 1), member("three",on: "B")]
        let plan = try LayoutPlanner.plan(displays: [a,b], grid: grid, members: members)
        XCTAssertEqual(plan, try LayoutPlanner.plan(displays: [b,a],grid: grid,members: Array(members.reversed())))
        XCTAssertEqual(plan.targets.count, 3)
        XCTAssertEqual(try plan.restore(current: Array(plan.targets.reversed()), displays: [b,a]).get(), plan.original)
    }

    func testWholeGroupFailsForConstraintAndOverlap() {
        for c in [LayoutConstraint(minWidth: 51), .init(maxWidth: 49), .init(minHeight: 48), .init(maxHeight: 46)] {
            XCTAssertThrowsError(try LayoutPlanner.plan(displays: [a,b], grid: grid,
                                                         members: [member("one"),member("two",column: 1,constraint: c)])) {
                XCTAssertEqual($0 as? LayoutIssue, .constraint("two"))
            }
        }
        XCTAssertThrowsError(try LayoutPlanner.plan(displays: [a,b],grid: grid,members: [member("one"),member("two")])) {
            XCTAssertEqual($0 as? LayoutIssue, .overlap("one","two"))
        }
        XCTAssertThrowsError(try LayoutPlanner.plan(displays: [a,b],grid: grid,members: [member("one"),member("two",on: "missing")])) {
            XCTAssertEqual($0 as? LayoutIssue, .unknownDisplay)
        }
    }

    func testGroupWeightChangeRevalidatesEveryConstraint() throws {
        let members = [member("one",constraint: .init(minWidth: 49)),member("two",column: 1)]
        let originalPlan = try LayoutPlanner.plan(displays: [a],grid: grid,members: members)
        XCTAssertEqual(originalPlan.targets.count, 2)
        XCTAssertThrowsError(try LayoutPlanner.plan(displays: [a],grid: .init(columns: [1,3],rows: [1,1],gap: 1),members: members)) {
            XCTAssertEqual($0 as? LayoutIssue, .constraint("one"))
        }
        XCTAssertEqual(originalPlan.targets[0].frame.width, 50)
        let adjusted = try LayoutPlanner.plan(displays: [a],grid: .init(columns: [3,1],rows: [1,1],gap: 1),members: members)
        XCTAssertEqual(adjusted.targets[0].frame.width, 75)
        XCTAssertEqual(adjusted.targets[1].frame.width, 25)
    }

    func testRestoreRejectsChangedGroupAndTopologyWithoutPartialPlan() throws {
        let plan = try LayoutPlanner.plan(displays: [a,b],grid: grid,members: [member("one"),member("two",on: "B")])
        XCTAssertEqual(plan.restore(current: [plan.targets[0]], displays: [a,b]), .failure(.staleGroup))
        let changed = LayoutPosition(id: plan.targets[0].id, frame: .init(x: 1,y: 1,width: 10,height: 10))
        XCTAssertEqual(plan.restore(current: [changed,plan.targets[1]], displays: [a,b]), .failure(.staleGroup))
        XCTAssertEqual(plan.restore(current: plan.targets, displays: [a]), .failure(.staleTopology))
        let scaleChanged = LayoutDisplay(id: b.id,frame: b.frame,visible: b.visible,scale: 1)
        XCTAssertEqual(plan.restore(current: plan.targets, displays: [a,scaleChanged]), .failure(.staleTopology))
    }

    func testInvalidMemberAndZeroGapAdjacentTargets() throws {
        let noGap = LayoutGrid(columns: [1,1], rows: [1])
        XCTAssertEqual(try LayoutPlanner.plan(displays: [a],grid: noGap,members: [member("one"),member("two",column: 1)]).targets.count, 2)
        for members in [[member("one"),member("one",column: 1)], [member("bad!",column: 0)],
                        [member("one",constraint: .init(minWidth: .nan))],
                        [member("one",constraint: .init(minWidth: 20,maxWidth: 10))]] {
            XCTAssertThrowsError(try LayoutPlanner.plan(displays: [a],grid: grid,members: members)) {
                XCTAssertEqual($0 as? LayoutIssue, .invalidMember)
            }
        }
    }
}
