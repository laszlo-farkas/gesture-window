import AppKit
import SwiftUI
import XCTest
@testable import GestureWindow

final class GestureLayoutViewTests: XCTestCase {
    @MainActor func testNativeLayoutRehearsalStates() throws {
        _ = NSApplication.shared
        for (name, preset, scenario, scheme) in [
            ("layout-custom-dark", RehearsalGridPreset.custom, LayoutRehearsalScenario.normal, ColorScheme.dark),
            ("layout-constraint-light", .three, .constraint, .light),
            ("layout-overlap-dark", .two, .overlap, .dark)
        ] {
            let width: CGFloat = name == "layout-overlap-dark" ? 375 : 540
            let content = GestureLayoutView(preset: preset, scenario: scenario)
                .padding(24).frame(width: width).environment(\.colorScheme, scheme)
                .background(scheme == .dark ? Color.black : Color.white)
            let hosting = NSHostingView(rootView: content)
            hosting.frame = NSRect(origin: .zero, size: NSSize(width: width, height: 650))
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
