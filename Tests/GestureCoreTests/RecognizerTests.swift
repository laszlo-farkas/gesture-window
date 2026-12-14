import GestureCore
import XCTest

final class RecognizerTests: XCTestCase {
    private func point(_ id: Int32, _ x: Double, _ y: Double, major: Double = 5) -> Contact {
        Contact(id: id, point: Point(x, y), major: major)
    }

    private func row(_ count: Int, x: Double = 0.28, y: Double = 0.55) -> [Contact] {
        (1...count).map { point(Int32($0), x + Double($0) * 0.06, y) }
    }

    private func frame(_ recognizer: inout Recognizer, _ points: [Contact], _ time: Double,
                       left: Double = 0, right: Double = 0, typing: Bool = false, diagonals: Bool = false) -> FrameResult {
        points.withUnsafeBufferPointer {
            recognizer.consume($0, at: time, width: 120, height: 75,
                               leftZone: left, rightZone: right, typing: typing, diagonalSwipes: diagonals)
        }
    }

    func testDefaultsMatchReference() {
        let actions = Dictionary(uniqueKeysWithValues: BindingRule.defaults.filter { $0.enabled && $0.trigger.direction?.isDiagonal != true }.map { ($0.trigger, $0.action) })
        XCTAssertEqual(actions, [
            Trigger(.tap, fingers: 3): .maximize,
            Trigger(.swipe, fingers: 3, direction: .left): .leftHalf,
            Trigger(.swipe, fingers: 3, direction: .right): .rightHalf,
            Trigger(.swipe, fingers: 3, direction: .up): .maximize,
            Trigger(.swipe, fingers: 3, direction: .down): .minimize,
            Trigger(.tap, fingers: 4): .screenshotRegion,
            Trigger(.tap, fingers: 5): .screenshot
        ])
        XCTAssertEqual(BindingRule.defaults.count, 27)
    }

    func testTapsWaitForEveryFingerToLift() {
        for count in 3...5 {
            var recognizer = Recognizer()
            XCTAssertEqual(frame(&recognizer, row(count), 0).fingerCount, count)
            XCTAssertTrue(frame(&recognizer, row(count - 1), 0.08).signals.isEmpty)
            XCTAssertEqual(frame(&recognizer, [], 0.11).signals, [.gesture(Trigger(.tap, fingers: count))])
        }
    }

    func testSwipesInAllDirections() {
        for count in 3...5 {
            for (direction, x, y) in [(Direction.left, 0.12, 0.55), (.right, 0.44, 0.55),
                                       (.up, 0.28, 0.78), (.down, 0.28, 0.32)] {
                var recognizer = Recognizer()
                _ = frame(&recognizer, row(count), 0)
                XCTAssertTrue(frame(&recognizer, row(count, x: x, y: y), 0.13).signals.isEmpty)
                XCTAssertEqual(frame(&recognizer, [], 0.19).signals,
                               [.gesture(Trigger(.swipe, fingers: count, direction: direction))])
            }
        }
    }

    func testCornerDefaultsAreOnlyAssignedForThreeFingers() {
        let map: [Direction: Action] = [.upLeft: .topLeft, .upRight: .topRight,
                                       .downLeft: .bottomLeft, .downRight: .bottomRight]
        for (direction, action) in map {
            for fingers in 3...5 {
                let trigger = Trigger(.swipe, fingers: fingers, direction: direction)
                let rule = BindingRule.defaults.first { $0.trigger == trigger }
                XCTAssertEqual(rule?.action, fingers == 3 ? action : Action.none)
                XCTAssertEqual(rule?.enabled, fingers == 3)
            }
        }
        XCTAssertEqual(Trigger(.swipe, fingers: 3, direction: .upRight).label, "3-finger swipe up-right")
    }

    private func move(_ row: [Contact], x: Double, y: Double) -> [Contact] {
        row.map { point($0.id, $0.point.x + x / 120, $0.point.y + y / 75) }
    }

    func testAllDiagonalDirectionsAndFingerCountsRequireOptIn() {
        let directions: [(Direction, Double, Double)] = [
            (.upLeft, -15, 15), (.upRight, 15, 15), (.downLeft, -15, -15), (.downRight, 15, -15)
        ]
        for count in 3...5 {
            for (direction, x, y) in directions {
                for enabled in [false, true] {
                    var r = Recognizer()
                    let start = row(count)
                    _ = frame(&r, start, 0, diagonals: enabled)
                    XCTAssertTrue(frame(&r, move(start, x: x, y: y), 0.1, diagonals: enabled).signals.isEmpty)
                    _ = frame(&r, Array(move(start, x: x, y: y).dropLast()), 0.13, diagonals: enabled)
                    XCTAssertEqual(frame(&r, [], 0.16, diagonals: enabled).signals,
                                   enabled ? [.gesture(Trigger(.swipe, fingers: count, direction: direction))] : [])
                }
            }
        }
    }

    func testSlightAnglePreservesCardinalGestureButAmbiguityDoesNotSnap() {
        let cases: [(Double, Double, Direction?)] = [
            (20, 6, .right), (-21, 10, .left), (9, 20, .up), (-6, -20, .down),
            (17.7, 15, nil), (7, 7, nil)
        ]
        for (x, y, direction) in cases {
            var r = Recognizer()
            let start = row(3)
            _ = frame(&r, start, 0, diagonals: true)
            _ = frame(&r, move(start, x: x, y: y), 0.1, diagonals: true)
            XCTAssertEqual(frame(&r, [], 0.15, diagonals: true).signals,
                           direction.map { [.gesture(Trigger(.swipe, fingers: 3, direction: $0))] } ?? [])
        }
    }

    func testShortAndImperfectDiagonalsInEveryCornerAndFingerCount() {
        let cases: [(Direction, Double, Double)] = [
            (.upLeft, -1, 1), (.upRight, 1, 1), (.downLeft, -1, -1), (.downRight, 1, -1)
        ]
        for count in 3...5 {
            for (direction, x, y) in cases {
                for (dx, dy) in [(8.4, 8.0), (15.0, 10.0), (10.0, 15.0)] {
                    var r = Recognizer()
                    let start = row(count)
                    _ = frame(&r, start, 0, diagonals: true)
                    _ = frame(&r, move(start, x: x * 4, y: y * 4), 0.045, diagonals: true)
                    _ = frame(&r, move(start, x: x * dx, y: y * dy), 0.11, diagonals: true)
                    _ = frame(&r, Array(move(start, x: x * dx, y: y * dy).dropLast()), 0.13, diagonals: true)
                    XCTAssertEqual(frame(&r, [], 0.18, diagonals: true).signals,
                                   [.gesture(Trigger(.swipe, fingers: count, direction: direction))])
                }
            }
        }
    }

    func testSimilarEndpointsDoNotOverrideACardinalStartOrDisabledSetting() {
        for enabled in [false, true] {
            var r = Recognizer()
            let start = row(3)
            _ = frame(&r, start, 0, diagonals: enabled)
            _ = frame(&r, move(start, x: 7, y: 1), 0.04, diagonals: enabled)
            _ = frame(&r, move(start, x: 15, y: 10), 0.1, diagonals: enabled)
            XCTAssertEqual(frame(&r, [], 0.15, diagonals: enabled).signals,
                           [.gesture(Trigger(.swipe, fingers: 3, direction: .right))])
        }
    }

    func testAStartedDiagonalCanStillResolveToAnAxis() {
        var r = Recognizer()
        let start = row(3)
        _ = frame(&r, start, 0, diagonals: true)
        _ = frame(&r, move(start, x: 4, y: 4), 0.04, diagonals: true)
        _ = frame(&r, move(start, x: 12, y: 9), 0.1, diagonals: true)
        _ = frame(&r, move(start, x: 22, y: 10), 0.12, diagonals: true)
        XCTAssertEqual(frame(&r, [], 0.15, diagonals: true).signals,
                       [.gesture(Trigger(.swipe, fingers: 3, direction: .right))])
    }

    func testSteeperAndShorterLowerCornersRequireMatchingEarlyMotion() {
        for count in 3...5 {
            for sign in [-1.0, 1.0] {
                for (earlyX, earlyY, x, y, expected) in [
                    (4.0, -4.0, 6.5, -8.0, sign < 0 ? Direction.downLeft : .downRight),
                    (4.0, -4.0, 7.0, -12.0, sign < 0 ? Direction.downLeft : .downRight),
                    (1.0, -7.0, 7.0, -12.0, .down),
                    (4.0, -4.0, 6.0, -14.0, .down),
                    (4.0, 4.0, 7.0, 12.0, .up)
                ] {
                    var r = Recognizer()
                    let start = row(count)
                    _ = frame(&r, start, 0, diagonals: true)
                    _ = frame(&r, move(start, x: sign * earlyX, y: earlyY), 0.04, diagonals: true)
                    _ = frame(&r, move(start, x: sign * x, y: y), 0.10, diagonals: true)
                    XCTAssertEqual(frame(&r, [], 0.15, diagonals: true).signals,
                                   [.gesture(Trigger(.swipe, fingers: count, direction: expected))])
                }
            }
        }
    }

    func testOneFingerLeavingTheLowerCornerPreventsTheExtraTolerance() {
        var r = Recognizer()
        let start = row(3)
        _ = frame(&r, start, 0, diagonals: true)
        _ = frame(&r, move(start, x: 4, y: -4), 0.04, diagonals: true)
        let split = move(Array(start.prefix(2)), x: 10, y: -12)
            + move(Array(start.suffix(1)), x: 1, y: -12)
        _ = frame(&r, split, 0.1, diagonals: true)
        XCTAssertEqual(frame(&r, [], 0.15, diagonals: true).signals,
                       [.gesture(Trigger(.swipe, fingers: 3, direction: .down))])
    }

    func testDivergentFingersAndTransientDiagonalDoNotSnap() {
        let start = row(3)
        var r = Recognizer()
        _ = frame(&r, start, 0, diagonals: true)
        let split = move(Array(start.prefix(2)), x: 21, y: 33)
            + move(Array(start.suffix(1)), x: 21, y: -3)
        _ = frame(&r, split, 0.12, diagonals: true)
        XCTAssertTrue(frame(&r, [], 0.16, diagonals: true).signals.isEmpty)

        _ = frame(&r, start, 0.25, diagonals: true)
        _ = frame(&r, move(start, x: 15, y: 15), 0.35, diagonals: true)
        _ = frame(&r, move(start, x: 17.7, y: 15), 0.37, diagonals: true)
        XCTAssertTrue(frame(&r, [], 0.42, diagonals: true).signals.isEmpty)

        _ = frame(&r, start, 0.5, diagonals: true)
        _ = frame(&r, move(start, x: 15, y: 15), 0.6, diagonals: true)
        XCTAssertTrue(frame(&r, [], 0.62, diagonals: false).signals.isEmpty)
    }

    func testRestingThumbAndPalmAreIgnored() {
        var recognizer = Recognizer()
        let thumb = point(11, 0.49, 0.09)
        let palm = point(12, 0.04, 0.1, major: 18)
        _ = frame(&recognizer, [thumb, palm], 0)
        XCTAssertEqual(frame(&recognizer, row(3) + [thumb, palm], 0.16).fingerCount, 3)
        _ = frame(&recognizer, row(3, x: 0.48) + [thumb, palm], 0.24)
        let release = frame(&recognizer, [thumb, palm], 0.29)
        XCTAssertEqual(release.fingerCount, 0)
        XCTAssertEqual(release.signals, [.gesture(Trigger(.swipe, fingers: 3, direction: .right))])
        _ = frame(&recognizer, row(3) + [thumb, palm], 0.34)
        XCTAssertEqual(frame(&recognizer, [thumb, palm], 0.42).signals, [.gesture(Trigger(.tap, fingers: 3))])
    }

    func testLateFingerOrTypingCancelsGesture() {
        for typing in [false, true] {
            var recognizer = Recognizer()
            _ = frame(&recognizer, row(3), 0)
            _ = frame(&recognizer, row(3, x: 0.49), 0.13)
            let contacts = typing ? row(3, x: 0.47) : row(4, x: 0.47)
            _ = frame(&recognizer, contacts, 0.16, typing: typing)
            XCTAssertTrue(frame(&recognizer, [], 0.19).signals.isEmpty)
        }
    }

    func testTwoFingersAndLongPressDoNotTrigger() {
        var recognizer = Recognizer()
        _ = frame(&recognizer, row(2), 0)
        _ = frame(&recognizer, row(2, y: 0.9), 0.10)
        XCTAssertTrue(frame(&recognizer, [], 0.15).signals.isEmpty)
        _ = frame(&recognizer, row(3), 0.30)
        XCTAssertTrue(frame(&recognizer, [], 0.62).signals.isEmpty)
    }

    func testSingleFingerEdgeRequiresVerticalMotionAndEndsOnSecondFinger() {
        var recognizer = Recognizer()
        XCTAssertTrue(frame(&recognizer, [point(1, 0.05, 0.2)], 0, left: 0.08).signals.isEmpty)
        let result = frame(&recognizer, [point(1, 0.06, 0.28)], 0.2, left: 0.08)
        XCTAssertEqual(result.signals.first, .edgeStarted(.left))
        XCTAssertTrue(result.sliderActive)
        XCTAssertEqual(result.signals.count, 2)
        XCTAssertEqual(frame(&recognizer, [point(1, 0.06, 0.29), point(2, 0.3, 0.3)],
                             0.22, left: 0.08).signals, [.edgeEnded])
    }

    func testDriftingIntoEdgeOrStartingWithTwoFingersNeverStartsSlider() {
        for start in [[point(1, 0.84, 0.25)], [point(1, 0.96, 0.25), point(2, 0.4, 0.5)]] {
            var recognizer = Recognizer()
            _ = frame(&recognizer, start, 0, right: 0.1)
            XCTAssertTrue(frame(&recognizer, [point(1, 0.96, 0.58)], 0.13, right: 0.1).signals.isEmpty)
        }
    }

    func testReleaseAndTimeoutEndSlider() {
        for release in [0.25, 0.90] {
            var recognizer = Recognizer()
            _ = frame(&recognizer, [point(1, 0.97, 0.20)], 0, right: 0.1)
            _ = frame(&recognizer, [point(1, 0.97, 0.40)], 0.2, right: 0.1)
            XCTAssertEqual(frame(&recognizer, [], release, right: 0.1).signals, [.edgeEnded])
        }
    }

    func testSliderAccelerationAndInversion() {
        var settings = EdgeSettings()
        XCTAssertEqual(settings.change(travel: 1, speed: 0.5), 0.25, accuracy: 0.001)
        XCTAssertGreaterThan(settings.change(travel: 1, speed: 3), 0.75)
        settings.inverted = true
        settings.acceleration = 0
        settings.sensitivity = 0.5
        XCTAssertEqual(settings.change(travel: 1, speed: 3), -0.125, accuracy: 0.001)
    }
}
