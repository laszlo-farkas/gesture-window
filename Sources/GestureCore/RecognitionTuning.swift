import Foundation

/// Bounded, non-persisted sensitivity profiles. The production recognizer
/// uses .balanced; other profiles are available only to synthetic replay.
public enum RecognitionTuning: String, CaseIterable, Identifiable {
    case deliberate, balanced, responsive
    public var id: Self { self }
    public var title: String { rawValue.capitalized }
    public var distanceMultiplier: Double {
        switch self {
        case .deliberate: 1.25
        case .balanced: 1
        case .responsive: 0.8
        }
    }
    public var cardinalDistance: Double { distance(10) }
    func distance(_ baseline: Double) -> Double { baseline * distanceMultiplier }
}

public enum RecognitionCancellation: String, Equatable {
    case invalidFrame = "Invalid frame"
    case discontinuity = "Interrupted or out-of-order frames"
    case typing = "Typing"
    case changedCohort = "Contact cohort changed"
    case unsupportedCohort = "Unsupported contact count"
}

/// The bridge's device tokens are generation-local. If a restart interrupts
/// an unresolved sequence, conservatively quarantine each newly registered
/// stream until a valid empty frame. Never match identity across generations.
public struct RestartLiftGate {
    private var quarantined = false
    private var ready = Set<UInt>()
    private var expectedDevices = 0
    public var isQuarantined: Bool { quarantined }
    public init() {}

    public mutating func restarted(hadUnresolvedContacts: Bool, deviceCount: Int) {
        quarantined = quarantined || hadUnresolvedContacts
        ready.removeAll(keepingCapacity: true)
        expectedDevices = max(0, min(32, deviceCount))
    }

    public mutating func allowsFrame(device: UInt, validEmpty: Bool) -> Bool {
        guard quarantined else { return true }
        if ready.contains(device) { return true }
        if validEmpty, ready.count < expectedDevices {
            ready.insert(device)
            if expectedDevices > 0 && ready.count == expectedDevices {
                quarantined = false
                ready.removeAll(keepingCapacity: true)
            }
        }
        // The empty frame is the quarantine boundary, not a recognizer event.
        return false
    }
}
