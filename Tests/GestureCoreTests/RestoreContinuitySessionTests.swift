import Foundation
import XCTest
@testable import GestureCore

final class RestoreContinuitySessionTests: XCTestCase {
    let a = LayoutDisplay(id: "A",frame: .init(x: 0,y: 0,width: 1000,height: 800),
                          visible: .init(x: 0,y: 20,width: 1000,height: 760),scale: 1)
    let b = LayoutDisplay(id: "B",frame: .init(x: -800,y: 40,width: 800,height: 600),
                          visible: .init(x: -800,y: 60,width: 800,height: 560),scale: 2)
    let id = RehearsalWindowIdentity(memberID: "One",incarnation: UUID())
    let original = LayoutRect(x: 50,y: 70,width: 320,height: 240)
    let epoch = UUID()
    private var topology: RehearsalTopology { .init(epoch: epoch,displays: [a,b]) }
    private func plan() throws -> GroupLayoutPlan {
        try LayoutPlanner.plan(displays: [a,b],grid: .init(columns: [1,1],rows: [1,1]),
            members: [.init(id: "One",displayID: "B",original: original,cell: .init(column: 0,row: 0))])
    }
    @MainActor private func attached() throws -> RestoreContinuitySession {
        let session = try RestoreContinuitySession(topology: topology,sequence: 0)
        try session.attach(identity: id,frame: original,displayID: "A",sequence: 1)
        return session
    }
    @MainActor func testExactPlacementAndOneUse() throws {
        let session = try attached(), p = try plan()
        let w = try session.begin(identity: id,plan: p)
        XCTAssertThrowsError(try session.begin(identity: id,plan: p))
        let t = try session.complete(w,frame: p.targets[0].frame,displayID: "B",sequence: 2)
        XCTAssertEqual(try session.take(t,identity: id,frame: p.targets[0].frame,displayID: "B",readTopology: topology).get().previousFrame, original)
        XCTAssertEqual(session.take(t,identity: id,frame: p.targets[0].frame,displayID: "B",readTopology: topology), .failure(.unavailable))
    }
    @MainActor func testInterveningChangeEvenEqualGeometryRevokes() throws {
        let session = try attached(), p = try plan()
        let w = try session.begin(identity: id,plan: p)
        let t = try session.complete(w,frame: p.targets[0].frame,displayID: "B",sequence: 2)
        try session.changed(identity: id,frame: p.targets[0].frame,displayID: "B",sequence: 3)
        XCTAssertEqual(session.take(t,identity: id,frame: p.targets[0].frame,displayID: "B",readTopology: topology), .failure(.unavailable))
        let pending = try session.begin(identity: id,plan: LayoutPlanner.plan(displays: [a,b],grid: .init(columns: [1,1],rows: [1,1]),members: [
            .init(id: "One",displayID: "A",original: p.targets[0].frame,cell: .init(column: 0,row: 0))
        ]))
        try session.changed(identity: id,frame: p.targets[0].frame,displayID: "B",sequence: 4)
        XCTAssertThrowsError(try session.complete(pending,frame: original,displayID: "A",sequence: 5))
        XCTAssertFalse(session.available)
    }
    @MainActor func testGapReuseAndTopologyRetire() throws {
        let gap = try attached()
        XCTAssertThrowsError(try gap.changed(identity: id,frame: original,displayID: "A",sequence: 3))
        XCTAssertFalse(gap.available)
        let reuse = try attached()
        try reuse.detach(identity: id,sequence: 2)
        XCTAssertThrowsError(try reuse.attach(identity: id,frame: original,displayID: "A",sequence: 3))
        XCTAssertFalse(reuse.available)
        let changed = try attached()
        try changed.topologyChanged(sequence: 2)
        XCTAssertFalse(changed.available)
        XCTAssertThrowsError(try changed.begin(identity: id,plan: plan()))
    }
    @MainActor func testFreshReadMismatchRetiresFeed() throws {
        let session = try attached(), p = try plan()
        let w = try session.begin(identity: id,plan: p)
        let t = try session.complete(w,frame: p.targets[0].frame,displayID: "B",sequence: 2)
        XCTAssertEqual(session.take(t,identity: id,frame: original,displayID: "A",readTopology: topology), .failure(.staleRead))
        XCTAssertFalse(session.available)
    }
    @MainActor func testStaleTopologyReadAndWrongIncarnation() throws {
        let session = try attached(), p = try plan()
        let w = try session.begin(identity: id,plan: p)
        let t = try session.complete(w,frame: p.targets[0].frame,displayID: "B",sequence: 2)
        let replacement = RehearsalWindowIdentity(memberID: "One",incarnation: UUID())
        XCTAssertEqual(session.take(t,identity: replacement,frame: p.targets[0].frame,displayID: "B",readTopology: topology), .failure(.lifecycleMismatch))
        XCTAssertFalse(session.available)
        let topologySession = try attached()
        let w2 = try topologySession.begin(identity: id,plan: p)
        let t2 = try topologySession.complete(w2,frame: p.targets[0].frame,displayID: "B",sequence: 2)
        XCTAssertEqual(topologySession.take(t2,identity: id,frame: p.targets[0].frame,displayID: "B",readTopology: .init(epoch: UUID(),displays: [a,b])), .failure(.topologyChanged))
        XCTAssertFalse(topologySession.available)
    }

    @MainActor func testDuplicateEventAndCounterExhaustionRetire() throws {
        let session = try attached()
        XCTAssertThrowsError(try session.changed(identity: id,frame: original,displayID: "A",sequence: 1)) {
            XCTAssertEqual($0 as? RestoreContinuityIssue,.eventGap)
        }
        XCTAssertFalse(session.available)
        let exhausted = try RestoreContinuitySession(topology: topology,sequence: UInt64.max-1)
        try exhausted.attach(identity: id,frame: original,displayID: "A",sequence: UInt64.max)
        XCTAssertThrowsError(try exhausted.changed(identity: id,frame: original,displayID: "A",sequence: 0)) {
            XCTAssertEqual($0 as? RestoreContinuityIssue,.eventGap)
        }
        XCTAssertFalse(exhausted.available)
    }

    @MainActor func testConcurrentAndLifetimeCapacityFailClosed() throws {
        let active = try RestoreContinuitySession(topology: topology,sequence: 0)
        for i in 1...32 {
            try active.attach(identity: .init(memberID: "Window-\(i)",incarnation: UUID()),
                              frame: original,displayID: "A",sequence: UInt64(i))
        }
        XCTAssertThrowsError(try active.attach(identity: .init(memberID: "Extra",incarnation: UUID()),
                                               frame: original,displayID: "A",sequence: 33)) {
            XCTAssertEqual($0 as? RestoreContinuityIssue,.capacity)
        }
        XCTAssertFalse(active.available)
        let lifetime = try RestoreContinuitySession(topology: topology,sequence: 0)
        for i in 0..<128 {
            let item = RehearsalWindowIdentity(memberID: "ReuseName",incarnation: UUID())
            try lifetime.attach(identity: item,frame: original,displayID: "A",sequence: UInt64(i*2+1))
            try lifetime.detach(identity: item,sequence: UInt64(i*2+2))
        }
        XCTAssertThrowsError(try lifetime.attach(identity: .init(memberID: "ReuseName",incarnation: UUID()),
                                                 frame: original,displayID: "A",sequence: 257)) {
            XCTAssertEqual($0 as? RestoreContinuityIssue,.capacity)
        }
        XCTAssertFalse(lifetime.available)
    }

    @MainActor func testForeignAndDuplicateCompletionCannotMintAuthority() throws {
        let session = try attached(), p = try plan()
        let w = try session.begin(identity: id,plan: p)
        let foreign = try attached()
        let foreignWitness = try foreign.begin(identity: id,plan: p)
        XCTAssertThrowsError(try session.complete(foreignWitness,frame: p.targets[0].frame,displayID: "B",sequence: 2)) {
            XCTAssertEqual($0 as? RestoreContinuityIssue,.stalePlacement)
        }
        XCTAssertFalse(session.available)
        let valid = try attached()
        let token = try valid.begin(identity: id,plan: p)
        let ticket = try valid.complete(token,frame: p.targets[0].frame,displayID: "B",sequence: 2)
        XCTAssertThrowsError(try valid.complete(token,frame: p.targets[0].frame,displayID: "B",sequence: 3)) {
            XCTAssertEqual($0 as? RestoreContinuityIssue,.stalePlacement)
        }
        XCTAssertFalse(valid.available)
        XCTAssertEqual(valid.take(ticket,identity: id,frame: p.targets[0].frame,displayID: "B",readTopology: topology), .failure(.unavailable))
        XCTAssertNotEqual(w,foreignWitness)
    }

    @MainActor func testUnrelatedSequencedChangeDoesNotReplaceOwnerTicket() throws {
        let session = try attached(), p = try plan()
        let other = RehearsalWindowIdentity(memberID: "Other",incarnation: UUID())
        try session.attach(identity: other,frame: original,displayID: "A",sequence: 2)
        let witness = try session.begin(identity: id,plan: p)
        let ticket = try session.complete(witness,frame: p.targets[0].frame,displayID: "B",sequence: 3)
        try session.changed(identity: other,frame: original,displayID: "A",sequence: 4)
        XCTAssertEqual(try session.take(ticket,identity: id,frame: p.targets[0].frame,displayID: "B",readTopology: topology).get().previousFrame, original)
        XCTAssertTrue(session.available)
    }

}
