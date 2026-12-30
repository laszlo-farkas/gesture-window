import Foundation

/// Synthetic event-feed boundary. No event source/AX object or dispatch here.
/// A future real producer must prove completeness and incarnation identity;
/// this type must not be used to fabricate that proof from occasional reads.
public enum RestoreContinuityIssue: Error, Equatable {
    case unavailable, eventGap, lifecycleMismatch, capacity, stalePlacement, staleRead
    case topologyChanged, ledger(PreviousFrameIssue)
}

public struct RestorePlacementWitness: Equatable {
    fileprivate let session: UUID
    fileprivate let nonce: UUID
    fileprivate let identity: RehearsalWindowIdentity
}

/// One owner per attached fictional incarnation within a strictly sequenced
/// session. Gap/topology/lifecycle ambiguity permanently retires the session.
/// An actual app integration must establish a trustworthy producer first.
@MainActor
public final class RestoreContinuitySession {
    private struct Pending {
        let witness: RestorePlacementWitness
        let plan: GroupLayoutPlan
    }
    @MainActor private final class Entry {
        let identity: RehearsalWindowIdentity
        let ledger: WindowRestoreLedger
        var observation: RehearsalWindowObservation
        var pending: Pending?
        var ticket: PreviousFrameTicket?
        init(_ observation: RehearsalWindowObservation) {
            self.identity = observation.identity
            self.observation = observation
            self.ledger = WindowRestoreLedger(identity: observation.identity)
        }
    }

    private let session = UUID()
    private let topology: RehearsalTopology
    private var sequence: UInt64
    private var entries: [String: Entry] = [:]
    private var seen = Set<UUID>()
    public private(set) var available = true

    public init(topology: RehearsalTopology, sequence: UInt64) throws {
        guard let first = topology.displays.first,
              (try? LayoutPlanner.display(containing: first.frame,in: topology.displays)) != nil
        else { throw RestoreContinuityIssue.unavailable }
        self.topology = .init(epoch: topology.epoch,displays: topology.displays.sorted { $0.id < $1.id })
        self.sequence = sequence
    }

    private func retireSession() {
        available = false
        entries.removeAll()
    }

    private func event(_ next: UInt64) throws {
        guard available else { throw RestoreContinuityIssue.unavailable }
        guard sequence < UInt64.max, next == sequence + 1 else {
            retireSession(); throw RestoreContinuityIssue.eventGap
        }
        sequence = next
    }

    private func exact(_ identity: RehearsalWindowIdentity) -> Entry? {
        guard let entry = entries[identity.memberID], entry.identity == identity else { return nil }
        return entry
    }

    private func contains(_ frame: LayoutRect, displayID: String) -> Bool {
        guard let found = try? LayoutPlanner.display(containing: frame,in: topology.displays),
              found == displayID else { return false }
        let matches = topology.displays.filter {
            frame.x >= $0.frame.x && frame.y >= $0.frame.y &&
            frame.maxX <= $0.frame.maxX && frame.maxY <= $0.frame.maxY
        }
        return matches.count == 1 && matches[0].id == displayID
    }

    public func attach(identity: RehearsalWindowIdentity, frame: LayoutRect,
                       displayID: String, sequence next: UInt64) throws {
        try event(next)
        guard entries.count < 32, seen.count < 128 else {
            retireSession(); throw RestoreContinuityIssue.capacity
        }
        guard entries[identity.memberID] == nil, !seen.contains(identity.incarnation),
              !identity.memberID.isEmpty, identity.memberID.utf8.count <= 64,
              identity.memberID.utf8.allSatisfy({ (65...90).contains($0) || (97...122).contains($0) ||
                   (48...57).contains($0) || $0 == 45 || $0 == 95 }),
              contains(frame,displayID: displayID) else {
            retireSession(); throw RestoreContinuityIssue.lifecycleMismatch
        }
        seen.insert(identity.incarnation)
        entries[identity.memberID] = Entry(.init(identity: identity,displayID: displayID,frame: frame,revision: next))
    }

    public func detach(identity: RehearsalWindowIdentity, sequence next: UInt64) throws {
        try event(next)
        guard exact(identity) != nil else {
            retireSession(); throw RestoreContinuityIssue.lifecycleMismatch
        }
        entries.removeValue(forKey: identity.memberID)
    }

    /// Any independently reported change, even equal geometry, invalidates
    /// active ticket and pending placement. No read can reset the revision.
    public func changed(identity: RehearsalWindowIdentity, frame: LayoutRect,
                        displayID: String, sequence next: UInt64) throws {
        try event(next)
        guard let entry = exact(identity), contains(frame,displayID: displayID) else {
            retireSession(); throw RestoreContinuityIssue.lifecycleMismatch
        }
        entry.pending = nil
        entry.ticket = nil
        entry.observation = .init(identity: identity,displayID: displayID,frame: frame,revision: next)
    }

    /// Even identical geometry after a topology notification is not continuity.
    public func topologyChanged(sequence next: UInt64) throws {
        try event(next)
        retireSession()
    }

    public func begin(identity: RehearsalWindowIdentity, plan: GroupLayoutPlan) throws -> RestorePlacementWitness {
        guard available, let entry = exact(identity) else { throw RestoreContinuityIssue.unavailable }
        // One in-flight placement only. A second request cannot replace a witness.
        guard entry.pending == nil else { throw RestoreContinuityIssue.stalePlacement }
        entry.ticket = nil
        let originals = plan.original.filter { $0.id == identity.memberID }
        let targets = plan.targets.filter { $0.id == identity.memberID }
        guard plan.displays == topology.displays, originals.count == 1, targets.count == 1,
              originals[0].frame == entry.observation.frame else { throw RestoreContinuityIssue.stalePlacement }
        let witness = RestorePlacementWitness(session: session,nonce: UUID(),identity: identity)
        entry.pending = .init(witness: witness,plan: plan)
        return witness
    }

    /// Only a fictional verified placement-completion event can furnish this.
    /// Real asynchronous AX retry writes do not currently prove this contract.
    public func complete(_ witness: RestorePlacementWitness, frame: LayoutRect,
                         displayID: String, sequence next: UInt64) throws -> PreviousFrameTicket {
        try event(next)
        guard witness.session == session, let entry = exact(witness.identity),
              let pending = entry.pending, pending.witness == witness else {
            retireSession(); throw RestoreContinuityIssue.stalePlacement
        }
        entry.pending = nil
        entry.ticket = nil
        guard contains(frame,displayID: displayID) else {
            retireSession(); throw RestoreContinuityIssue.stalePlacement
        }
        let observed = RehearsalWindowObservation(identity: entry.identity,displayID: displayID,frame: frame,revision: next)
        entry.observation = observed
        do {
            let ticket = try entry.ledger.prepare(plan: pending.plan,observed: observed,topology: topology)
            entry.ticket = ticket
            return ticket
        } catch let error as PreviousFrameIssue {
            throw RestoreContinuityIssue.ledger(error)
        } catch {
            retireSession(); throw RestoreContinuityIssue.stalePlacement
        }
    }

    /// A separate fresh synthetic read must match the feed. A mismatch means
    /// the feed was incomplete, so retire the whole session, not just a ticket.
    public func take(_ ticket: PreviousFrameTicket, identity: RehearsalWindowIdentity,
                     frame: LayoutRect, displayID: String,
                     readTopology: RehearsalTopology) -> Result<PreviousFrameProposal, RestoreContinuityIssue> {
        guard available, let entry = entries.values.first(where: { $0.ticket == ticket }) else {
            return .failure(.unavailable)
        }
        entry.ticket = nil
        guard entry.identity == identity else {
            retireSession(); return .failure(.lifecycleMismatch)
        }
        guard readTopology.epoch == topology.epoch,
              readTopology.displays.count == topology.displays.count,
              readTopology.displays.sorted(by: { $0.id < $1.id }) == topology.displays else {
            retireSession(); return .failure(.topologyChanged)
        }
        guard frame == entry.observation.frame, displayID == entry.observation.displayID else {
            retireSession(); return .failure(.staleRead)
        }
        return entry.ledger.take(ticket,current: entry.observation,topology: topology).mapError(RestoreContinuityIssue.ledger)
    }
}
