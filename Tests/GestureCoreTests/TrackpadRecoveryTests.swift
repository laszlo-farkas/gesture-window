import GestureCore
import XCTest

final class TrackpadRecoveryTests: XCTestCase {
    func testQuietTrackpadDoesNotReconnect() {
        var recovery = TrackpadRecovery()
        recovery.reset(at: 10)
        XCTAssertFalse(recovery.takeAttempt(at: 300, needsReconnect: false, hasActiveTouch: false))
    }

    func testMissingDeviceRetriesWithBackoff() {
        var recovery = TrackpadRecovery()
        recovery.reset(at: 10)
        XCTAssertFalse(recovery.takeAttempt(at: 10.9, needsReconnect: true, hasActiveTouch: false))
        XCTAssertTrue(recovery.takeAttempt(at: 11, needsReconnect: true, hasActiveTouch: false))
        XCTAssertTrue(recovery.takeAttempt(at: 12, needsReconnect: true, hasActiveTouch: false))
        XCTAssertFalse(recovery.takeAttempt(at: 13, needsReconnect: true, hasActiveTouch: false))
        XCTAssertTrue(recovery.takeAttempt(at: 14, needsReconnect: true, hasActiveTouch: false))
    }

    func testRetriesCapAtThirtySeconds() {
        var recovery = TrackpadRecovery()
        for time in [0.0, 1, 3, 7, 15, 31, 61, 91] {
            XCTAssertTrue(recovery.takeAttempt(at: time, needsReconnect: true, hasActiveTouch: false))
        }
        XCTAssertFalse(recovery.takeAttempt(at: 120, needsReconnect: true, hasActiveTouch: false))
        XCTAssertTrue(recovery.takeAttempt(at: 121, needsReconnect: true, hasActiveTouch: false))
    }

    func testAnotherActiveTrackpadDefersReconnect() {
        var recovery = TrackpadRecovery()
        XCTAssertFalse(recovery.takeAttempt(at: 12, needsReconnect: true, hasActiveTouch: true))
        XCTAssertTrue(recovery.takeAttempt(at: 13, needsReconnect: true, hasActiveTouch: false))
    }

    func testNewConnectionResetsBackoff() {
        var recovery = TrackpadRecovery()
        XCTAssertTrue(recovery.takeAttempt(at: 0, needsReconnect: true, hasActiveTouch: false))
        XCTAssertTrue(recovery.takeAttempt(at: 1, needsReconnect: true, hasActiveTouch: false))
        recovery.reset(at: 1.5)
        XCTAssertTrue(recovery.takeAttempt(at: 2.5, needsReconnect: true, hasActiveTouch: false))
    }
}
