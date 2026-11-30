public struct TrackpadRecovery {
    private var nextAttempt = 0.0
    private var delay = 1.0

    public init() {}

    public mutating func reset(at time: Double) {
        nextAttempt = time + 1
        delay = 1
    }

    public mutating func takeAttempt(at time: Double, needsReconnect: Bool, hasActiveTouch: Bool) -> Bool {
        guard needsReconnect, !hasActiveTouch, time >= nextAttempt else { return false }
        nextAttempt = time + delay
        delay = min(delay * 2, 30)
        return true
    }
}
