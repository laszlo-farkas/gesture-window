import Foundation
import XCTest
@testable import GestureCore

final class WindowRestoreLedgerTests: XCTestCase {
    @MainActor func testExactWindowRestoreLedger() throws {
        let a = LayoutDisplay(id: "A",frame: .init(x: 0,y: 0,width: 1000,height: 800),
                              visible: .init(x: 0,y: 20,width: 1000,height: 760),scale: 1)
        let b = LayoutDisplay(id: "B",frame: .init(x: -800,y: 40,width: 800,height: 600),
                              visible: .init(x: -800,y: 60,width: 800,height: 560),scale: 2)
        let identity = RehearsalWindowIdentity(memberID: "One",incarnation: UUID())
        let oldFrame = LayoutRect(x: 50,y: 70,width: 320,height: 240)
        let epoch = UUID()
        let topology = RehearsalTopology(epoch: epoch,displays: [a,b])
        let grid = LayoutGrid(columns: [1,1],rows: [1,1])
        func plan(_ prior: LayoutRect = oldFrame) throws -> GroupLayoutPlan {
            try LayoutPlanner.plan(displays: [a,b],grid: grid,members: [
                .init(id: "One",displayID: "B",original: prior,cell: .init(column: 0,row: 0))
            ])
        }
        let normal = try plan()
        let target = normal.targets[0].frame
        func observation(_ rev: UInt64 = 7, id: RehearsalWindowIdentity = identity,
                         display: String = "B", frame: LayoutRect = target) -> RehearsalWindowObservation {
            .init(identity: id,displayID: display,frame: frame,revision: rev)
        }
        var count = 0
        func check(_ condition: Bool, _ label: String) {
            XCTAssertTrue(condition,label); count += 1
        }
        func rejects(_ expected: PreviousFrameIssue, _ body: () throws -> Void) {
            do { try body(); XCTFail("Expected \(expected)") }
            catch { check(error as? PreviousFrameIssue == expected,"Expected \(expected), got \(error)") }
        }
        let ledger = WindowRestoreLedger(identity: identity)
        let ticket = try ledger.prepare(plan: normal,observed: observation(),topology: topology)
        let copy = ticket
        rejects(.staleObservation) { _ = try ledger.prepare(plan: normal,observed: observation(),topology: topology) }
        let prior = try ledger.take(ticket,current: observation(),topology: .init(epoch: epoch,displays: [b,a])).get()
        check(prior.identity == identity && prior.previousDisplayID == "A" && prior.previousFrame == oldFrame,"exact cross-display prior")
        check(ledger.take(copy,current: observation(),topology: topology) == .failure(.usedOrSuperseded),"copy replay")
        rejects(.staleObservation) { _ = try ledger.prepare(plan: normal,observed: observation(),topology: topology) }

        let old = try ledger.prepare(plan: normal,observed: observation(8),topology: topology)
        let new = try ledger.prepare(plan: normal,observed: observation(9),topology: topology)
        check(ledger.take(old,current: observation(8),topology: topology) == .failure(.usedOrSuperseded),"superseded")
        let foreign = WindowRestoreLedger(identity: identity)
        let foreignTicket = try foreign.prepare(plan: normal,observed: observation(9),topology: topology)
        check(ledger.take(foreignTicket,current: observation(9),topology: topology) == .failure(.usedOrSuperseded),"foreign owner")
        check(try ledger.take(new,current: observation(9),topology: topology).get() == prior,"new authority unaffected")

        let revoked = try ledger.prepare(plan: normal,observed: observation(10),topology: topology)
        rejects(.staleFrame) { _ = try ledger.prepare(plan: normal,observed: observation(11,frame: oldFrame),topology: topology) }
        check(ledger.take(revoked,current: observation(10),topology: topology) == .failure(.usedOrSuperseded),"invalid newer revokes")
        rejects(.staleObservation) { _ = try ledger.prepare(plan: normal,observed: observation(11),topology: topology) }

        let other = RehearsalWindowIdentity(memberID: "One",incarnation: UUID())
        let changed = LayoutDisplay(id: b.id,frame: b.frame,visible: b.visible,scale: 1)
        let cases: [(RehearsalWindowObservation,RehearsalTopology,PreviousFrameIssue)] = [
            (observation(12,id: other),topology,.differentIdentity),
            (observation(12,display: "A"),topology,.differentDisplay),
            (observation(13),topology,.staleObservation),
            (observation(12,frame: oldFrame),topology,.staleFrame),
            (observation(12),.init(epoch: UUID(),displays: [a,b]),.staleTopology),
            (observation(12),.init(epoch: epoch,displays: [a,changed]),.staleTopology),
            (observation(12),.init(epoch: epoch,displays: [a]),.staleTopology)
        ]
        for (current,screens,error) in cases {
            let item = WindowRestoreLedger(identity: identity)
            let t = try item.prepare(plan: normal,observed: observation(12),topology: topology)
            check(item.take(t,current: current,topology: screens) == .failure(error),"reject \(error)")
            check(item.take(t,current: observation(12),topology: topology) == .failure(.usedOrSuperseded),"terminal \(error)")
        }
        for r in [LayoutRect(x: -10,y: 80,width: 70,height: 60),
                  .init(x: -30,y: 80,width: 60,height: 60),
                  .init(x: 990,y: 80,width: 100,height: 60)] {
            let crossing = try plan(r)
            let item = WindowRestoreLedger(identity: identity)
            rejects(.ambiguousDisplay) { _ = try item.prepare(plan: crossing,observed: observation(),topology: topology) }
        }
        let malformed = GroupLayoutPlan(displays: normal.displays,original: normal.original + normal.original,targets: normal.targets)
        rejects(.missingMember) { _ = try WindowRestoreLedger(identity: identity).prepare(plan: malformed,observed: observation(),topology: topology) }
        rejects(.differentDisplay) { _ = try WindowRestoreLedger(identity: identity).prepare(plan: normal,observed: observation(display: "A"),topology: topology) }
        rejects(.differentIdentity) { _ = try WindowRestoreLedger(identity: identity).prepare(plan: normal,observed: observation(id: other),topology: topology) }
        rejects(.staleTopology) { _ = try WindowRestoreLedger(identity: identity).prepare(plan: normal,observed: observation(),topology: .init(epoch: epoch,displays: [a])) }
        XCTAssertEqual(count,31)
    }
}
