import AppKit
import SwiftUI
import GestureCore

@MainActor
final class LevelPanel {
    private let model = LevelModel()
    private var panel: NSPanel?
    private var hideWork: DispatchWorkItem?

    func show(action: EdgeAction, value: Double) {
        model.action = action
        model.level = value
        if panel == nil {
            let panel = NSPanel(contentRect: .init(x: 0, y: 0, width: 224, height: 44),
                                styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.ignoresMouseEvents = true
            panel.hasShadow = false
            panel.level = .statusBar
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            panel.contentView = NSHostingView(rootView: LevelView(model: model))
            self.panel = panel
        }
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main {
            let frame = screen.visibleFrame
            panel?.setFrameOrigin(CGPoint(x: frame.midX - 112, y: frame.minY + 36))
            panel?.orderFrontRegardless()
        }
        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.panel?.orderOut(nil) }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: work)
    }

    func clear() {
        hideWork?.cancel()
        panel?.orderOut(nil)
    }
}

private final class LevelModel: ObservableObject {
    @Published var level = 0.0
    @Published var action = EdgeAction.volume
}

private struct LevelView: View {
    @ObservedObject var model: LevelModel
    var body: some View {
        if #available(macOS 26, *) {
            content.glassEffect(.regular, in: .capsule)
        } else {
            content
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.primary.opacity(0.12)))
        }
    }

    private var content: some View {
        HStack(spacing: 10) {
            Image(systemName: model.action.symbol).frame(width: 18)
            ProgressView(value: model.level)
                .accessibilityLabel(model.action.rawValue.capitalized)
            Text("\(Int((model.level * 100).rounded()))%")
                .font(.caption.monospacedDigit()).frame(width: 34, alignment: .trailing)
        }
        .padding(.horizontal, 13).frame(width: 224, height: 44)
    }
}
