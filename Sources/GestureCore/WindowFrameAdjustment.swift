import CoreGraphics

public enum WindowFrameAdjustment {
    public enum Outcome: Equatable {
        case placed
        case aligned
        case failed
    }

    public static func matches(_ actual: CGRect, _ target: CGRect) -> Bool {
        abs(actual.minX - target.minX) <= 1 && abs(actual.minY - target.minY) <= 1 &&
            abs(actual.width - target.width) <= 1 && abs(actual.height - target.height) <= 1
    }

    /// Some AX implementations acknowledge a request and still clamp or replace its frame.
    @MainActor
    public static func apply(
        target: CGRect,
        startingAt original: CGRect,
        edge: Edge? = nil,
        alignBottom: Bool = false,
        read: () -> CGRect?,
        move: (CGPoint) -> Void,
        resize: (CGSize) -> Void,
        settle: () async -> Void
    ) async -> Outcome {
        var actual = original
        for _ in 0..<3 {
            guard !Task.isCancelled else { return .failed }
            if !matches(actual, target) {
                let resizing = abs(actual.width - target.width) > 1 || abs(actual.height - target.height) > 1
                move(target.origin)
                // Move first: some apps (including video-call panels) animate or
                // re-apply their position after a resize request. Applying size last
                // prevents that follow-up from leaving the window at its old size.
                if resizing { resize(target.size) }
            }
            await settle()
            guard !Task.isCancelled, let updated = read() else { return .failed }
            actual = updated
            if matches(actual, target) {
                guard edge != nil else { return .placed }
                // Native tiling and some apps can replace the frame after the first read.
                await settle()
                guard !Task.isCancelled, let confirmed = read() else { return .failed }
                if matches(confirmed, target) { return .placed }
                actual = confirmed
            }
        }

        guard let edge, !Task.isCancelled else { return .failed }
        move(alignedOrigin(of: actual, to: target, edge: edge, bottom: alignBottom))
        await settle()
        guard !Task.isCancelled, let confirmed = read() else { return .failed }
        if matches(confirmed, target) { return .placed }
        let expected = alignedOrigin(of: confirmed, to: target, edge: edge, bottom: alignBottom)
        return abs(confirmed.minX - expected.x) <= 1 && abs(confirmed.minY - expected.y) <= 1 ? .aligned : .failed
    }

    private static func alignedOrigin(of frame: CGRect, to target: CGRect, edge: Edge, bottom: Bool) -> CGPoint {
        CGPoint(x: edge == .left ? target.minX : target.maxX - frame.width,
                y: bottom ? target.maxY - frame.height : target.minY)
    }
}
