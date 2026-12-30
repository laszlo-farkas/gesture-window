import AppKit
import SwiftUI
import XCTest
import GestureCore
@testable import GestureWindow

final class GestureProfileViewTests: XCTestCase {
    @MainActor func testNativeProfileRehearsalStates() throws {
        _ = NSApplication.shared
        for (name, selection, edge, scheme) in [
            ("profile-normal-dark", DesignerSelection(), false, ColorScheme.dark),
            ("profile-conflict-light", DesignerSelection(), true, ColorScheme.light),
            ("profile-planned-dark", DesignerSelection(fingers: 5, gesture: .pinch), false, ColorScheme.dark)
        ] {
            let width: CGFloat = name == "profile-conflict-light" ? 375 : 540
            let content = GestureProfileView(selection: selection, diagonalSwipes: false, atEdge: edge)
                .padding(24).frame(width: width).environment(\.colorScheme, scheme)
                .background(scheme == .dark ? Color.black : Color.white)
            let hosting = NSHostingView(rootView: content)
            hosting.frame = NSRect(origin: .zero, size: NSSize(width: width, height: 590))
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
