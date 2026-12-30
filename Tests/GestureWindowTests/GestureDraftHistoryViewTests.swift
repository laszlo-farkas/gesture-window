import AppKit
import SwiftUI
import XCTest
import GestureCore
@testable import GestureWindow

final class GestureDraftHistoryViewTests: XCTestCase {
    @MainActor func testNativeHistoryControlsStates() throws {
        _ = NSApplication.shared
        let rules = BindingRule.defaults
        var edited = GestureDesignerDraft(bindings: rules)
        edited.setAction(.restore); edited.setEnabled(false); edited.undo()
        let reset = GestureDesignerDraft(bindings: rules)
        for (name, draft, reload, scheme) in [
            ("history-undo-redo-dark",edited,false,ColorScheme.dark),
            ("history-stale-light",edited,true,ColorScheme.light),
            ("history-reset-dark",reset,false,ColorScheme.dark)
        ] {
            let content = GestureDraftHistoryControls(
                canUndo: draft.canUndo,canRedo: draft.canRedo,canReset: draft.canReset,needsReload: reload,
                undo: { XCTFail("Offscreen render cannot edit") },redo: { XCTFail("Offscreen render cannot edit") },
                reset: { XCTFail("Offscreen render cannot reset") },reload: { XCTFail("Offscreen render cannot reload") })
                .padding(16).frame(width: 340).environment(\.colorScheme,scheme)
                .background(scheme == .dark ? Color.black : Color.white)
            let hosting = NSHostingView(rootView: content)
            hosting.frame = NSRect(origin: .zero,size: NSSize(width: 340,height: 180))
            let window = NSWindow(contentRect: hosting.frame,styleMask: [.borderless],backing: .buffered,defer: true)
            window.isReleasedWhenClosed = false
            let appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
            window.appearance = appearance; hosting.appearance = appearance
            window.contentView = hosting
            hosting.layoutSubtreeIfNeeded(); hosting.displayIfNeeded()
            let bitmap = try XCTUnwrap(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
            hosting.cacheDisplay(in: hosting.bounds,to: bitmap)
            let png = try XCTUnwrap(bitmap.representation(using: .png,properties: [:]))
            XCTAssertGreaterThan(png.count,2000)
            if let directory = ProcessInfo.processInfo.environment["GW_DESIGN_QA_DIR"] {
                try png.write(to: URL(fileURLWithPath: directory).appendingPathComponent(name+".png"))
            }
            window.contentView = nil; window.close()
        }
    }
}
