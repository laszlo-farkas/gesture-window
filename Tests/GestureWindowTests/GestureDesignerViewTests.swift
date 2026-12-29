import AppKit
import SwiftUI
import XCTest
import GestureCore
@testable import GestureWindow

final class GestureDesignerViewTests: XCTestCase {
    func testDesignerPreservesPreferenceWireFormat() throws {
        let suite = "GestureWindow.DesignerTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var original = Preferences()
        let selection = DesignerSelection()
        var draft = GestureDesignerDraft(selection: selection, bindings: original.bindings)
        draft.setAction(.restore)
        original.bindings = try draft.applying(to: original.bindings, diagonalSwipes: original.diagonalSwipes).get()
        original.save(to: defaults)
        XCTAssertEqual(Preferences.load(from: defaults), original)
        let data = try XCTUnwrap(defaults.data(forKey: "preferences"))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual((json["bindings"] as? [Any])?.count, 15)
        XCTAssertEqual((json["diagonalBindings"] as? [Any])?.count, 12)
    }

    @MainActor func testNativeOffscreenDesignerStates() throws {
        _ = NSApplication.shared
        for (name, selection, scheme) in [
            ("supported-dark", DesignerSelection(), ColorScheme.dark),
            ("planned-pinch-dark", DesignerSelection(fingers: 5, gesture: .pinch), ColorScheme.dark),
            ("diagonal-off-light", DesignerSelection(fingers: 4, direction: .upRight), ColorScheme.light),
            ("compact-dark", DesignerSelection(fingers: 3, gesture: .tap), ColorScheme.dark)
        ] {
            let width: CGFloat = name == "compact-dark" ? 375 : 625
            let content = GestureDesignerView(bindings: BindingRule.defaults, diagonalSwipes: false, gesturesEnabled: true, initialSelection: selection) { _ in
                XCTFail("Rendering must not apply any assignment")
                return .failure(.unchanged)
            }.padding(24).frame(width: width).environment(\.colorScheme, scheme)
                .background(scheme == .dark ? Color.black : Color.white)
            let hosting = NSHostingView(rootView: content)
            let size = NSSize(width: width, height: 2750)
            hosting.frame = NSRect(origin: .zero, size: size)
            let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: true)
            window.isReleasedWhenClosed = false
            let appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
            window.appearance = appearance
            hosting.appearance = appearance
            window.contentView = hosting
            hosting.layoutSubtreeIfNeeded()
            hosting.displayIfNeeded()
            let bitmap = try XCTUnwrap(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
            hosting.cacheDisplay(in: hosting.bounds, to: bitmap)
            let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            XCTAssertGreaterThan(png.count, 4000)
            if let directory = ProcessInfo.processInfo.environment["GW_DESIGN_QA_DIR"] {
                try png.write(to: URL(fileURLWithPath: directory).appendingPathComponent(name + ".png"))
            }
            window.contentView = nil
            window.close()
        }
    }
}
