import Foundation
import XCTest
@testable import GestureCore

final class GestureProfileTests: XCTestCase {
    let trigger = Trigger(.swipe, fingers: 3, direction: .right)
    let app = "com.example.editor"
    let other = "com.example.other"

    func rule(_ context: ProfileContext, _ action: Action, app: String? = nil, enabled: Bool = true) -> ProfileRule {
        .init(application: app, context: context, trigger: trigger, action: action, enabled: enabled)
    }
    func resolve(_ rules: [ProfileRule], _ region: RehearsalRegion, app: String? = nil, edge: Bool = false) -> ProfileResolution {
        ProfileResolver.resolve(.init(rules: rules), trigger: trigger,
                                sample: .init(application: app, region: region, atTrackpadEdge: edge), diagonalSwipes: true)
    }

    func testAppOverrideAndGlobalFallback() {
        let global = rule(.anywhere, .maximize)
        let editor = rule(.wholeWindow, .leftHalf, app: app)
        let title = rule(.titleBar, .rightHalf, app: app)
        let globalTitle = rule(.titleBar, .restore)
        let rules = [global, title, editor, globalTitle]
        XCTAssertEqual(resolve(rules, .titleBar, app: app), .rehearsal(title))
        XCTAssertEqual(resolve(Array(rules.reversed()), .titleBar, app: app), .rehearsal(title))
        XCTAssertEqual(resolve(rules, .window, app: app), .rehearsal(editor))
        XCTAssertEqual(resolve(rules, .titleBar, app: other), .rehearsal(globalTitle))
        XCTAssertEqual(resolve(rules, .dock, app: app), .rehearsal(global))
        XCTAssertEqual(resolve(rules, .window), .unknownApplication)
        XCTAssertEqual(resolve(rules, .dock), .rehearsal(global))
    }

    func testOverlappingIncomparableContextsFailClosed() {
        let title = rule(.titleBar, .rightHalf, app: app)
        let edge = rule(.trackpadEdge, .restore, app: app)
        let global = rule(.anywhere, .maximize)
        for rules in [[title, edge, global], [global, edge, title]] {
            XCTAssertEqual(resolve(rules, .titleBar, app: app, edge: true), .ambiguous)
            XCTAssertEqual(resolve(rules, .titleBar, app: app), .rehearsal(title))
            XCTAssertEqual(resolve(rules, .dock, app: app, edge: true), .rehearsal(edge))
        }
        let sameActionEdge = rule(.trackpadEdge, .rightHalf, app: app)
        XCTAssertEqual(resolve([title, sameActionEdge], .titleBar, app: app, edge: true), .ambiguous)
    }

    func testDisabledDominantRuleMasksFallback() {
        let global = rule(.anywhere, .maximize)
        let off = rule(.titleBar, .none, app: app, enabled: false)
        XCTAssertEqual(resolve([global, off], .titleBar, app: app), .disabled)
        XCTAssertEqual(resolve([global, off], .titleBar, app: other), .rehearsal(global))
        XCTAssertEqual(resolve([global, off, rule(.trackpadEdge, .restore, app: app)], .titleBar, app: app, edge: true), .ambiguous)
        XCTAssertEqual(resolve([global, global], .window, app: app), .invalidDocument)
        XCTAssertEqual(resolve([], .window, app: app), .missing)
    }

    func testRoundTripDeterminismAndNoChangingRules() throws {
        let document = ProfileDocument(rules: [rule(.anywhere, .maximize), rule(.titleBar, .rightHalf, app: app)])
        let bytes = try ProfileCodec.export(document)
        XCTAssertEqual(bytes, try ProfileCodec.export(document))
        XCTAssertEqual(try ProfileCodec.importDocument(bytes), document)
        XCTAssertEqual(try ProfileCodec.export(ProfileCodec.importDocument(bytes)), bytes)
        XCTAssertLessThan(bytes.count, ProfileCodec.maxBytes)
    }

    func testAllExistingTriggerVocabularyRoundTripsAndResolves() throws {
        let doc = ProfileDocument(rules: Trigger.all.map { .init(context: .anywhere, trigger: $0, action: .restore) })
        let decoded = try ProfileCodec.importDocument(ProfileCodec.export(doc))
        XCTAssertEqual(decoded.rules.count, 27)
        for rule in decoded.rules {
            XCTAssertEqual(ProfileResolver.resolve(decoded, trigger: rule.trigger,
                                                   sample: .init(application: other, region: .outsideWindow),
                                                   diagonalSwipes: true), .rehearsal(rule))
        }
    }

    func testInvalidVersionVocabularyAndLimits() {
        let badTrigger = Trigger(.tap, fingers: 2)
        let all: [(ProfileDocument, ProfileFormatError)] = [
            (.init(version: 2, rules: []), .unsupportedVersion),
            (.init(rules: [.init(context: .anywhere, trigger: badTrigger, action: .maximize)]), .invalidTrigger),
            (.init(rules: [.init(context: .anywhere, trigger: .init(.swipe, fingers: 3), action: .maximize)]), .invalidTrigger),
            (.init(rules: [rule(.anywhere, .none)]), .invalidAssignment),
            (.init(rules: [rule(.anywhere, .restore, app: "../actual")]), .invalidApplication),
            (.init(rules: [rule(.anywhere, .maximize), rule(.anywhere, .restore)]), .duplicateRule),
            (.init(rules: Array(repeating: rule(.anywhere, .maximize), count: 129)), .tooManyRules)
        ]
        for (doc, expected) in all {
            XCTAssertThrowsError(try ProfileCodec.export(doc)) { XCTAssertEqual($0 as? ProfileFormatError, expected) }
        }
        XCTAssertThrowsError(try ProfileCodec.importDocument(Data(repeating: 65, count: 65_537))) {
            XCTAssertEqual($0 as? ProfileFormatError, .tooLarge)
        }
    }

    func testCanonicalImportRejectsDuplicateKeysUnknownKeysWhitespaceAndMalformed() throws {
        let bytes = try ProfileCodec.export(.init(rules: []))
        let canonical = try XCTUnwrap(String(data: bytes, encoding: .utf8))
        for text in [canonical + " ", "{\"rules\":[],\"version\":1,\"version\":1}",
                     "{\"rules\":[],\"version\":1,\"script\":\"do nothing\"}",
                     "{\"rules\":[],\"version\":1,\"anything\":{}}"] {
            XCTAssertThrowsError(try ProfileCodec.importDocument(Data(text.utf8))) { XCTAssertEqual($0 as? ProfileFormatError, .nonCanonical) }
        }
        XCTAssertThrowsError(try ProfileCodec.importDocument(Data("{".utf8)))
        XCTAssertThrowsError(try ProfileCodec.importDocument(Data("{\"rules\":[],\"version\":2}".utf8))) {
            XCTAssertEqual($0 as? ProfileFormatError, .unsupportedVersion)
        }
    }

    func testDiagonalAndUnsupportedGate() {
        let sample = ProfileSample(application: app, region: .window)
        XCTAssertEqual(ProfileResolver.resolve(.init(rules: []), trigger: .init(.swipe, fingers: 3, direction: .upLeft), sample: sample, diagonalSwipes: false), .diagonalOff)
        XCTAssertEqual(ProfileResolver.resolve(.init(rules: []), trigger: .init(.tap, fingers: 2), sample: sample, diagonalSwipes: true), .unsupported)
    }

    func testAppleWarningsArePossibleOnly() {
        XCTAssertEqual(PossibleSystemGesture.warnings(for: .init(.tap, fingers: 3)), [.lookup])
        XCTAssertEqual(PossibleSystemGesture.warnings(for: trigger), [.drag, .spaces])
        XCTAssertEqual(PossibleSystemGesture.warnings(for: .init(.swipe, fingers: 4, direction: .up)), [.missionControl, .thumbPinchSpread])
        XCTAssertEqual(PossibleSystemGesture.warnings(for: .init(.swipe, fingers: 4, direction: .down)), [.expose, .thumbPinchSpread])
        XCTAssertTrue(PossibleSystemGesture.warnings(for: .init(.tap, fingers: 2)).isEmpty)
        XCTAssertTrue(PossibleSystemGesture.warnings(for: .init(.tap, fingers: 5)).isEmpty)
    }
}
