import CoreGraphics
import GestureCore
import XCTest

final class WindowFrameAdjustmentTests: XCTestCase {
    private let original = CGRect(x: 350, y: 90, width: 440, height: 310)
    private let leftHalf = CGRect(x: 0, y: 25, width: 720, height: 850)

    @MainActor
    func testMovingWithoutResizingIsNotSuccess() async {
        var actual = original
        var resizeRequests = 0
        let applied = await WindowFrameAdjustment.apply(
            target: leftHalf, startingAt: original,
            read: { actual }, move: { actual.origin = $0 },
            resize: {
                resizeRequests += 1
                if resizeRequests > 1 { actual.size = $0 }
            }, settle: {})
        XCTAssertEqual(applied, .placed)
        XCTAssertEqual(resizeRequests, 2)
        XCTAssertEqual(actual, leftHalf)
    }

    @MainActor
    func testAWindowThatClampsItsSizeDoesNotReportSuccess() async {
        var actual = original
        var resizeRequests = 0
        let applied = await WindowFrameAdjustment.apply(
            target: leftHalf, startingAt: original,
            read: { actual }, move: { actual.origin = $0 },
            resize: {
                resizeRequests += 1
                actual.size = CGSize(width: $0.width, height: 500)
            }, settle: {})
        XCTAssertEqual(applied, .failed)
        XCTAssertEqual(resizeRequests, 3)
        XCTAssertEqual(actual.height, 500)
    }

    @MainActor
    func testDisappearingWindowStopsWithoutFurtherRequests() async {
        var resizeRequests = 0
        let applied = await WindowFrameAdjustment.apply(
            target: leftHalf, startingAt: original,
            read: { nil }, move: { _ in },
            resize: { _ in resizeRequests += 1 }, settle: {})
        XCTAssertEqual(applied, .failed)
        XCTAssertEqual(resizeRequests, 1)
    }

    @MainActor
    func testConstrainedWindowsKeepTheirAllowedSizeAtEitherEdge() async {
        for (edge, target) in [(Edge.left, leftHalf), (.right, leftHalf.offsetBy(dx: 720, dy: 0))] {
            var actual = original
            var requestedSizes: [CGSize] = []
            let outcome = await WindowFrameAdjustment.apply(
                target: target, startingAt: original, edge: edge,
                read: { actual }, move: { actual.origin = $0 },
                resize: {
                    requestedSizes.append($0)
                    actual.size = CGSize(width: 525, height: 600)
                }, settle: {})
            XCTAssertEqual(outcome, .aligned)
            XCTAssertEqual(actual.size, CGSize(width: 525, height: 600))
            XCTAssertEqual(edge == .left ? actual.minX : actual.maxX,
                           edge == .left ? target.minX : target.maxX)
            XCTAssertEqual(requestedSizes, Array(repeating: target.size, count: 3))
        }
    }

    @MainActor
    func testDelayedNativeFrameResetIsRetried() async {
        var actual = original
        var reads = 0
        var writes = 0
        let outcome = await WindowFrameAdjustment.apply(
            target: leftHalf, startingAt: original, edge: .left,
            read: {
                reads += 1
                if reads == 2 { actual = original }
                return actual
            }, move: { actual.origin = $0 },
            resize: { actual.size = $0; writes += 1 }, settle: {})
        XCTAssertEqual(outcome, .placed)
        XCTAssertEqual(writes, 2)
        XCTAssertEqual(actual, leftHalf)
    }

    func testFrameVerificationChecksBothDimensionsAndPosition() {
        XCTAssertTrue(WindowFrameAdjustment.matches(leftHalf.offsetBy(dx: 1, dy: -1), leftHalf))
        XCTAssertFalse(WindowFrameAdjustment.matches(leftHalf.offsetBy(dx: 0, dy: -3), leftHalf))
        XCTAssertFalse(WindowFrameAdjustment.matches(leftHalf.insetBy(dx: 2, dy: 0), leftHalf))
    }
}
