import Foundation

/// Fictional identity only. Member names do not prove a window incarnation.
public struct RehearsalWindowIdentity: Equatable {
    public let memberID: String
    public let incarnation: UUID
    public init(memberID: String, incarnation: UUID) {
        self.memberID = memberID; self.incarnation = incarnation
    }
}

public struct RehearsalWindowObservation: Equatable {
    public let identity: RehearsalWindowIdentity
    public let displayID: String
    public let frame: LayoutRect
    /// Synthetic monotonic change revision, not a system observation.
    public let revision: UInt64
    public init(identity: RehearsalWindowIdentity, displayID: String,
                frame: LayoutRect, revision: UInt64) {
        self.identity = identity; self.displayID = displayID; self.frame = frame; self.revision = revision
    }
}

public struct RehearsalTopology: Equatable {
    public let epoch: UUID
    public let displays: [LayoutDisplay]
    public init(epoch: UUID, displays: [LayoutDisplay]) {
        self.epoch = epoch; self.displays = displays
    }
}

public struct PreviousFrameProposal: Equatable {
    public let identity: RehearsalWindowIdentity
    public let previousDisplayID: String
    public let previousFrame: LayoutRect
}

public enum PreviousFrameIssue: Error, Equatable {
    case usedOrSuperseded, missingMember, ambiguousDisplay, differentIdentity, differentDisplay
    case staleFrame, staleObservation, staleTopology
}

/// An opaque, copyable locator. Authority lives in one ledger, not the ticket.
/// The owner namespace prevents a ticket from a different ledger matching.
public struct PreviousFrameTicket: Equatable {
    fileprivate let owner: UUID
    fileprivate let revision: UInt64
}

/// Pure, bounded one-window-incarnation owner. No actual observation, AX,
/// dispatch, persisted permission, or runtime history. Main actor serializes
/// preparation/consumption; one active value and one high-water revision only.
@MainActor
public final class WindowRestoreLedger {
    public let identity: RehearsalWindowIdentity
    private let owner = UUID()
    private var lastRevision: UInt64?
    private struct Prepared {
        let ticket: PreviousFrameTicket
        let expected: RehearsalWindowObservation
        let baseline: RehearsalTopology
        let previous: PreviousFrameProposal
    }
    private var active: Prepared?

    public init(identity: RehearsalWindowIdentity) { self.identity = identity }

    /// Requires unique complete containment, not merely the largest overlap.
    /// A straddling or partly offscreen frame has no unambiguous restore scope.
    private static func containingDisplay(_ frame: LayoutRect, displays: [LayoutDisplay]) -> String? {
        guard let largest = try? LayoutPlanner.display(containing: frame,in: displays) else { return nil }
        let contained = displays.filter { d in
            frame.x >= d.frame.x && frame.y >= d.frame.y &&
            frame.maxX <= d.frame.maxX && frame.maxY <= d.frame.maxY
        }
        guard contained.count == 1, contained[0].id == largest else { return nil }
        return largest
    }

    /// A strictly newer witness supersedes old authority, even when the new
    /// witness is invalid. The same revision cannot create another ticket.
    public func prepare(plan: GroupLayoutPlan, observed: RehearsalWindowObservation,
                        topology: RehearsalTopology) throws -> PreviousFrameTicket {
        guard observed.identity == identity else { throw PreviousFrameIssue.differentIdentity }
        guard lastRevision.map({ observed.revision > $0 }) ?? true else { throw PreviousFrameIssue.staleObservation }
        lastRevision = observed.revision
        active = nil
        guard topology.displays.count == plan.displays.count,
              topology.displays.sorted(by: { $0.id < $1.id }) == plan.displays
        else { throw PreviousFrameIssue.staleTopology }
        let originals = plan.original.filter { $0.id == identity.memberID }
        let targets = plan.targets.filter { $0.id == identity.memberID }
        guard originals.count == 1, targets.count == 1,
              let original = originals.first, let target = targets.first
        else { throw PreviousFrameIssue.missingMember }
        guard observed.frame == target.frame else { throw PreviousFrameIssue.staleFrame }
        guard let targetDisplay = Self.containingDisplay(target.frame,displays: plan.displays),
              let previousDisplay = Self.containingDisplay(original.frame,displays: plan.displays)
        else { throw PreviousFrameIssue.ambiguousDisplay }
        guard observed.displayID == targetDisplay else { throw PreviousFrameIssue.differentDisplay }
        let ticket = PreviousFrameTicket(owner: owner,revision: observed.revision)
        active = .init(ticket: ticket,expected: observed,
                       baseline: .init(epoch: topology.epoch,displays: plan.displays),
                       previous: .init(identity: identity,previousDisplayID: previousDisplay,previousFrame: original.frame))
        return ticket
    }

    /// Exact current witness only. First attempt on the active ticket is
    /// terminal, including rejection. Old/foreign tickets do not consume
    /// a newer active ticket. No proposal is itself an executable action.
    public func take(_ ticket: PreviousFrameTicket, current: RehearsalWindowObservation,
                     topology: RehearsalTopology) -> Result<PreviousFrameProposal, PreviousFrameIssue> {
        guard let value = active, value.ticket == ticket else { return .failure(.usedOrSuperseded) }
        active = nil
        guard current.identity == value.expected.identity else { return .failure(.differentIdentity) }
        guard topology.epoch == value.baseline.epoch,
              topology.displays.count == value.baseline.displays.count,
              topology.displays.sorted(by: { $0.id < $1.id }) == value.baseline.displays
        else { return .failure(.staleTopology) }
        guard current.displayID == value.expected.displayID else { return .failure(.differentDisplay) }
        guard current.revision == value.expected.revision else { return .failure(.staleObservation) }
        guard current.frame == value.expected.frame else { return .failure(.staleFrame) }
        return .success(value.previous)
    }
}
