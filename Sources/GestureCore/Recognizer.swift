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
    private var initialEdge: Edge?
    private var lastEdgePoint = 0.0
    private var lastEdgeTime = 0.0
    private var maxSingleTravel = 0.0

    public init() {
        fingers.reserveCapacity(12)
        cohort.reserveCapacity(8)
    }

    public mutating func consume(
        _ input: UnsafeBufferPointer<Contact>, at time: Double, width: Double, height: Double,
        leftZone: Double, rightZone: Double, typing: Bool = false, diagonalSwipes: Bool = false
    ) -> FrameResult {
        var result = FrameResult()
        if let lastTime, time < lastTime || time - lastTime > 0.5 {
            if case .sliding = phase { result.signals.append(.edgeEnded) }
            fingers.removeAll(keepingCapacity: true)
            reset()
        }
        lastTime = time
        if !diagonalSwipes, swipe?.isDiagonal == true { swipe = nil }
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
            result.signals.append(.edgeEnded)
        }
        if typing { phase = .cancelled }

        if case .cancelled = phase {
            if !fingers.contains(where: { $0.began >= start }) { reset() }
            return result
        }

        if !settled, time - start <= 0.115 {
            for finger in fingers where finger.began >= start && !cohort.contains(where: { $0.id == finger.id }) {
                cohort.append(finger)
                swipe = nil
            }
        }
        if fingers.count > 1 { initialEdge = nil }
        let count = cohort.count
        var living = 0
        for index in cohort.indices {
            if let finger = fingers.first(where: { $0.id == cohort[index].id }) {
                living += 1
                if !settled { cohort[index].point = finger.point }
            }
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
        if fingers.contains(where: { finger in
            guard !cohort.contains(where: { $0.id == finger.id }) else { return false }
            return finger.began >= start || finger.origin.y > height * 0.22 || (finger.point - finger.origin).length > 4
        }) {
            phase = .cancelled
            return result
        }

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
            if let direction = direction(average, allowDiagonal: diagonalSwipes), time - start <= 1 || swipe != nil,
               cohort.allSatisfy({ supports($0.point - $0.origin, direction: direction) }) {
                swipe = direction
            } else if swipe?.isDiagonal == true || average.length < 4 {
                // A corner requires a clear diagonal all the way to lift, not a transient curve.
                swipe = nil
            }
        }
        return result
    }

    private mutating func reset() {
        cohort.removeAll(keepingCapacity: true)
        phase = .waiting
        travel = 0
        settled = false
        swipe = nil
        initialEdge = nil
        maxSingleTravel = 0
    }

    private static func isFinger(_ contact: Contact) -> Bool { contact.major >= 0 && contact.major < 14 }

    private func direction(_ delta: Point, allowDiagonal: Bool) -> Direction? {
        let x = abs(delta.x), y = abs(delta.y)
        if x >= 10, x > y * 1.2 { return delta.x > 0 ? .right : .left }
        if y >= 10, y > x * 1.2 { return delta.y > 0 ? .up : .down }
        // Distances are physical, not normalized touch coordinates. Keep a small dead zone
        // between a corner and the pre-existing cardinal sectors.
        guard allowDiagonal, min(x, y) >= 10, max(x, y) <= min(x, y) * 1.15 else { return nil }
        switch (delta.x > 0, delta.y > 0) {
        case (false, true): return .upLeft
        case (true, true): return .upRight
        case (false, false): return .downLeft
        case (true, false): return .downRight
        }
    }

    private func supports(_ point: Point, direction: Direction) -> Bool {
        switch direction {
        case .left: -point.x >= 4
        case .right: point.x >= 4
        case .up: point.y >= 4
        case .down: -point.y >= 4
        case .upLeft: -point.x >= 4 && point.y >= 4
        case .upRight: point.x >= 4 && point.y >= 4
        case .downLeft: -point.x >= 4 && -point.y >= 4
        case .downRight: point.x >= 4 && -point.y >= 4
        }
    }
}
