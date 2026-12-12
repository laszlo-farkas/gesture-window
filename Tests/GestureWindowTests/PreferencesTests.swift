import Foundation
import GestureCore
import XCTest
@testable import GestureWindow

final class PreferencesTests: XCTestCase {
    func testAddingDiagonalSwipesPreservesExistingAssignments() throws {
        let suite = "GestureWindowTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let left = Trigger(.swipe, fingers: 3, direction: .left)
        let corner = Trigger(.swipe, fingers: 3, direction: .upLeft)

        // Recreate the wire format of the previous release, without any optional new keys.
        var existing = Preferences()
        existing.bindings = existing.bindings.filter { $0.trigger.direction?.isDiagonal != true }
        let leftIndex = try XCTUnwrap(existing.bindings.firstIndex { $0.trigger == left })
        existing.bindings[leftIndex].action = .restore
        existing.bindings[leftIndex].enabled = false
        defaults.set(try JSONEncoder().encode(existing), forKey: "preferences")

        var loaded = Preferences.load(from: defaults)
        XCTAssertFalse(loaded.diagonalSwipes)
        XCTAssertEqual(loaded.bindings.first { $0.trigger == left }?.action, .restore)
        XCTAssertEqual(loaded.bindings.first { $0.trigger == left }?.enabled, false)
        XCTAssertEqual(loaded.bindings.first { $0.trigger == corner }?.action, .topLeft)

        loaded.diagonalSwipes = true
        let cornerIndex = try XCTUnwrap(loaded.bindings.firstIndex { $0.trigger == corner })
        loaded.bindings[cornerIndex].action = .restore
        loaded.save(to: defaults)
        XCTAssertEqual(Preferences.load(from: defaults), loaded)

        let data = try XCTUnwrap(defaults.data(forKey: "preferences"))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual((json["bindings"] as? [Any])?.count, 15)
        XCTAssertEqual((json["diagonalBindings"] as? [Any])?.count, 12)
    }
}
