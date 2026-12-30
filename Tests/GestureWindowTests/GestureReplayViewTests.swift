import AppKit
import SwiftUI
import XCTest
import GestureCore
@testable import GestureWindow

final class GestureReplayViewTests: XCTestCase {
    @MainActor func testNativeReplayLabStates() throws {
        _ = NSApplication.shared
        let selection = DesignerSelection()
        let rules = BindingRule.defaults
        let matching = try XCTUnwrap(rules.first { $0.trigger == selection.legacyTrigger })
        for (name, tuning, sample, bindings, scheme) in [
            ("replay-responsive-dark", RecognitionTuning.responsive, GestureReplaySample.short, rules, ColorScheme.dark),
            ("replay-conflict-light", .balanced, .clear, rules + [matching], .light),
            ("replay-cancelled-dark", .balanced, .interruption, rules, .dark)
        ] {
            let width: CGFloat = name == "replay-cancelled-dark" ? 375 : 540
            let content = GestureReplayView(selection: selection, bindings: bindings, diagonalSwipes: false,
                                            tuning: tuning, sample: sample)
                .padding(24).frame(width: width).environment(\.colorScheme, scheme)
                .background(scheme == .dark ? Color.black : Color.white)
            let hosting = NSHostingView(rootView: content)
            hosting.frame = NSRect(origin: .zero, size: NSSize(width: width, height: 510))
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
