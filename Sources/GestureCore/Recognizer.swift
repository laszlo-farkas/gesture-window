import Foundation

public struct Point: Codable, Equatable {
    public var x, y: Double
    public init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
    static func + (a: Self, b: Self) -> Self { Self(a.x + b.x, a.y + b.y) }
    static func - (a: Self, b: Self) -> Self { Self(a.x - b.x, a.y - b.y) }
    static func * (a: Self, scale: Double) -> Self { Self(a.x * scale, a.y * scale) }
    var length: Double { hypot(x, y) }
}

public struct Contact {
    public let id: Int32
    public let point: Point
    public let major: Double
    public init(id: Int32, point: Point, major: Double) { self.id = id; self.point = point; self.major = major }
}

public enum Signal: Equatable {
    case gesture(Trigger)
    case edgeStarted(Edge)
    case edgeMoved(Edge, travel: Double, speed: Double)
    case edgeEnded
}

public struct FrameResult {
    public var signals: [Signal] = []
    public var fingerCount = 0
    public var sliderActive = false
    public var cancellation: RecognitionCancellation?
}

public struct Recognizer {
    private struct Finger {
        let id: Int32
        let began: Double
        let origin: Point
        var point: Point
    }

    private enum Phase {
        case waiting, tracking, sliding(Edge), cancelled
    }

    private var fingers: [Finger] = []
    private var cohort: [Finger] = []
    private var lastTime: Double?
    private var phase = Phase.waiting
    private var start = 0.0
    private var travel = 0.0
    private var settled = false
    private var swipe: Direction?
    private enum Launch {
        case unknown, diagonal(Direction), other
    }
    private var launch = Launch.unknown
    private var initialEdge: Edge?
    private var lastEdgePoint = 0.0
    private var lastEdgeTime = 0.0
    private var maxSingleTravel = 0.0
    private let tuning: RecognitionTuning
    private var waitingForFullLift = false
    public var requiresFullLift: Bool { waitingForFullLift }

    public init(tuning: RecognitionTuning = .balanced) {
        self.tuning = tuning
        fingers.reserveCapacity(12)
        cohort.reserveCapacity(8)
    }

    public mutating func consume(
        _ input: UnsafeBufferPointer<Contact>, at time: Double, width: Double, height: Double,
        leftZone: Double, rightZone: Double, typing: Bool = false, diagonalSwipes: Bool = false
    ) -> FrameResult {
        var result = FrameResult()
        // Reject untrustworthy frames before coordinate conversion or contact
        // bookkeeping. A held sequence may not restart after a stream break.
        let valid = time.isFinite && width.isFinite && height.isFinite &&
            (1...1000).contains(width) && (1...1000).contains(height) && input.count <= 24 &&
            input.indices.allSatisfy { i in
                let contact = input[i]
                return contact.major.isFinite && (0...1).contains(contact.point.x) && (0...1).contains(contact.point.y) &&
                    (contact.point.x * width).isFinite && (contact.point.y * height).isFinite &&
                    !input[..<i].contains(where: { $0.id == contact.id })
            }
        if !valid {
            if case .sliding = phase { result.signals.append(.edgeEnded) }
            cancelUntilLift()
            lastTime = nil
            result.cancellation = .invalidFrame
            return result
        }
        if let lastTime, time < lastTime || time - lastTime > 0.5 {
            if case .sliding = phase { result.signals.append(.edgeEnded) }
            if !fingers.isEmpty || waitingForFullLift {
                cancelUntilLift()
                result.cancellation = .discontinuity
            } else {
                reset()
            }
        }
        lastTime = time
        if waitingForFullLift {
            if input.isEmpty { waitingForFullLift = false }
            return result
        }
        if !diagonalSwipes {
            if swipe?.isDiagonal == true { swipe = nil }
            launch = .unknown
        }
        fingers.removeAll { finger in !input.contains { $0.id == finger.id && Self.isFinger($0) } }
        for contact in input where Self.isFinger(contact) {
            let point = Point(contact.point.x * width, contact.point.y * height)
            if let index = fingers.firstIndex(where: { $0.id == contact.id }) {
                fingers[index].point = point
            } else {
                fingers.append(Finger(id: contact.id, began: time, origin: point, point: point))
            }
        }

        // A resting thumb from a previous contact must not own the next gesture.
        if case .tracking = phase, time - start > 0.115, cohort.count == 1,
           let thumb = cohort.first, thumb.origin.y < height * 0.22,
           fingers.contains(where: { $0.began == time }),
           (thumb.point - thumb.origin).length < 4 {
            reset()
        }
        if case .waiting = phase, let first = fingers.first(where: { $0.began == time }) {
            start = time
            phase = typing ? .cancelled : .tracking
            if typing { result.cancellation = .typing }
            if fingers.count == 1 {
                if first.origin.x <= width * leftZone && leftZone > 0 { initialEdge = .left }
                if first.origin.x >= width * (1 - rightZone) && rightZone > 0 { initialEdge = .right }
            }
        }
        if case .waiting = phase { return result }

        var movingCount = 0
        for finger in fingers where finger.began >= start || finger.origin.y > height * 0.22 ||
            (finger.point - finger.origin).length > 4 {
            movingCount += 1
        }
        result.fingerCount = movingCount

        if case .sliding = phase, fingers.count != 1 || typing {
            phase = .cancelled
            result.cancellation = typing ? .typing : .changedCohort
            result.signals.append(.edgeEnded)
        }
        if typing { phase = .cancelled; result.cancellation = .typing }

        if case .cancelled = phase {
            result.fingerCount = 0
            if !fingers.contains(where: { $0.began >= start }) { reset() }
            return result
        }

        if !settled, time - start <= 0.115 {
            // A sequence may grow while all existing participants are still
            // present. Do not accumulate a union of sequentially lifted fingers
            // into a gesture that never had its declared number concurrently.
            let hasNew = fingers.contains { finger in
                finger.began >= start && !cohort.contains(where: { $0.id == finger.id })
            }
            let lostOriginal = cohort.contains { original in
                !fingers.contains(where: { $0.id == original.id && $0.began == original.began })
            }
            if hasNew && lostOriginal {
                phase = .cancelled
                result.fingerCount = 0
                result.cancellation = .changedCohort
                return result
            }
            for finger in fingers where finger.began >= start && !cohort.contains(where: { $0.id == finger.id }) {
                cohort.append(finger)
                swipe = nil
                launch = .unknown
            }
        }
        if fingers.count > 1 { initialEdge = nil }
        let count = cohort.count
        if count > 5 {
            phase = .cancelled
            result.fingerCount = 0
            result.cancellation = .unsupportedCohort
            return result
        }
        var living = 0
        for index in cohort.indices {
            if let finger = fingers.first(where: { $0.id == cohort[index].id }) {
                living += 1
                if !settled { cohort[index].point = finger.point }
            }
        }
        if fingers.contains(where: { finger in
            if let original = cohort.first(where: { $0.id == finger.id }) {
                return finger.began != original.began
            }
            return finger.began >= start || finger.origin.y > height * 0.22 || (finger.point - finger.origin).length > 4
        }) {
            phase = .cancelled
            result.fingerCount = 0
            result.cancellation = .changedCohort
            return result
        }
        if living == 0 {
            switch phase {
            case .sliding:
                result.signals.append(.edgeEnded)
            case .tracking where (3...5).contains(count):
                if let swipe {
                    result.signals.append(.gesture(Trigger(.swipe, fingers: count, direction: swipe)))
                } else if travel < 4.2, time - start <= 0.27,
                          cohort.allSatisfy({ finger in finger.origin.y > height * 0.19 || time - finger.began < 0.21 }) {
                    result.signals.append(.gesture(Trigger(.tap, fingers: count)))
                }
            default: break
            }
            reset()
            return result
        }

        if living < count { settled = true }


        if !settled, count == 1, let finger = cohort.first {
            let delta = finger.point - finger.origin
            maxSingleTravel = max(maxSingleTravel, abs(delta.x))
            if case .tracking = phase, let edge = initialEdge, time - start >= 0.055,
               time - start <= 0.75, abs(delta.y) > 3.6, abs(delta.y) > abs(delta.x) * 1.8,
               maxSingleTravel < 4.5 {
                phase = .sliding(edge)
                lastEdgePoint = finger.origin.y
                lastEdgeTime = start
                result.signals.append(.edgeStarted(edge))
            }
            if case let .sliding(edge) = phase {
                result.sliderActive = true
                let distance = (finger.point.y - lastEdgePoint) / height
                let elapsed = max(0.008, time - lastEdgeTime)
                if abs(distance) >= 0.004 {
                    lastEdgePoint = finger.point.y
                    lastEdgeTime = time
                    result.signals.append(.edgeMoved(edge, travel: distance, speed: abs(distance) / elapsed))
                }
            }
        }

        if !settled, (3...5).contains(count) {
            var average = Point(0, 0)
            for finger in cohort {
                let delta = finger.point - finger.origin
                travel = max(travel, delta.length)
                average = average + delta
            }
            average = average * (1 / Double(count))
            if diagonalSwipes, case .unknown = launch, average.length >= tuning.distance(5.5) {
                // A slightly slanted endpoint can be a corner only when the early
                // path already showed the same diagonal before significant travel.
                if average.length <= tuning.distance(13), let corner = corner(average, minimumAxis: tuning.distance(2.5), maxRatio: 1.35),
                   cohort.allSatisfy({ supports($0.point - $0.origin, direction: corner, minimum: tuning.distance(1.5)) }) {
                    launch = .diagonal(corner)
                } else {
                    launch = .other
                }
            }

            var candidate: Direction?
            if diagonalSwipes, average.length >= tuning.distance(11),
               let corner = corner(average, minimumAxis: tuning.distance(7.5), maxRatio: 1.55),
               cohort.allSatisfy({ supports($0.point - $0.origin, direction: corner) }) {
                if case let .diagonal(earlyCorner) = launch, earlyCorner == corner {
                    candidate = corner
                } else if self.corner(average, minimumAxis: tuning.distance(7.5), maxRatio: 1.15) != nil {
                    candidate = corner
                }
            }
            // On a downward diagonal, the vertical component can dominate as
            // fingers approach the lower edge. Only extend that sector when the
            // launch already agreed on a lower corner and every finger still does.
            if candidate == nil, diagonalSwipes,
               case let .diagonal(earlyCorner) = launch,
               earlyCorner == .downLeft || earlyCorner == .downRight,
               abs(average.x) >= tuning.distance(6), average.y <= -tuning.distance(7.5),
               abs(average.x) <= -average.y * 1.55, -average.y <= abs(average.x) * 1.75,
               cohort.allSatisfy({ supports($0.point - $0.origin, direction: earlyCorner) }) {
                candidate = earlyCorner
            }
            if let direction = candidate ?? cardinalDirection(average), time - start <= 1 || swipe != nil,
               cohort.allSatisfy({ supports($0.point - $0.origin, direction: direction) }) {
                swipe = direction
            } else if swipe?.isDiagonal == true || average.length < tuning.distance(4) {
                // Never fire a corner after the path has drifted out of its sector.
                swipe = nil
            }
        }
        return result
    }

    /// Used when the host detects a stalled stream without a lift event.
    /// No new gesture may be inferred until an actual valid empty frame arrives.
    public mutating func cancelUntilLift() {
        fingers.removeAll(keepingCapacity: true)
        reset()
        waitingForFullLift = true
    }

    private mutating func reset() {
        cohort.removeAll(keepingCapacity: true)
        phase = .waiting
        travel = 0
        settled = false
        launch = .unknown
        swipe = nil
        initialEdge = nil
        maxSingleTravel = 0
    }

    private static func isFinger(_ contact: Contact) -> Bool { contact.major >= 0 && contact.major < 14 }

    private func cardinalDirection(_ delta: Point) -> Direction? {
        let x = abs(delta.x), y = abs(delta.y)
        if x >= tuning.cardinalDistance, x > y * 1.2 { return delta.x > 0 ? .right : .left }
        if y >= tuning.cardinalDistance, y > x * 1.2 { return delta.y > 0 ? .up : .down }
        return nil
    }

    private func corner(_ delta: Point, minimumAxis: Double, maxRatio: Double) -> Direction? {
        let x = abs(delta.x), y = abs(delta.y)
        guard min(x, y) >= minimumAxis, max(x, y) <= min(x, y) * maxRatio else { return nil }
        switch (delta.x > 0, delta.y > 0) {
        case (false, true): return .upLeft
        case (true, true): return .upRight
        case (false, false): return .downLeft
        case (true, false): return .downRight
        }
    }

    private func supports(_ point: Point, direction: Direction, minimum: Double? = nil) -> Bool {
        let minimum = minimum ?? tuning.distance(4)
        return switch direction {
        case .left: -point.x >= minimum
        case .right: point.x >= minimum
        case .up: point.y >= minimum
        case .down: -point.y >= minimum
        case .upLeft: -point.x >= minimum && point.y >= minimum
        case .upRight: point.x >= minimum && point.y >= minimum
        case .downLeft: -point.x >= minimum && -point.y >= minimum
        case .downRight: point.x >= minimum && -point.y >= minimum
        }
    }
}
