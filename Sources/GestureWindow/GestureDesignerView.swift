import SwiftUI
import GestureCore

/// Native draft editor. It has no reference to the input bridge, action
/// dispatcher, permission APIs or preferences store.
struct GestureDesignerView: View {
    let bindings: [BindingRule]
    let diagonalSwipes: Bool
    let gesturesEnabled: Bool
    let onApply: (GestureDesignerDraft) -> Result<[BindingRule], DesignerStatus>

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var draft: GestureDesignerDraft
    @State private var phase = 0.5
    @State private var previewGeneration = UUID()
    @State private var resultMessage: String?

    init(bindings: [BindingRule], diagonalSwipes: Bool, gesturesEnabled: Bool,
         initialSelection: DesignerSelection = .init(),
         onApply: @escaping (GestureDesignerDraft) -> Result<[BindingRule], DesignerStatus>) {
        self.bindings = bindings
        self.diagonalSwipes = diagonalSwipes
        self.gesturesEnabled = gesturesEnabled
        self.onApply = onApply
        _draft = State(initialValue: GestureDesignerDraft(selection: initialSelection, bindings: bindings))
    }

    private var status: DesignerStatus { draft.status(bindings: bindings, diagonalSwipes: diagonalSwipes) }
    private var needsReload: Bool {
        status == .staleBinding || status == .duplicateBinding || status == .missingBinding
    }
    private var writableDraft: Bool {
        draft.selection.legacyTrigger != nil && draft.original != nil &&
        status != .diagonalDisabled && !needsReload
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Your trackpad. Your gestures. Your rules.")
                    .font(.title2.weight(.semibold))
                Text("Preview a motion, choose its action, then explicitly apply the assignment. Existing gestures are paused while this designer is visible.")
                    .font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            visualPreview
            editorCard("Gesture") {
                Picker("Fingers", selection: selection(\.fingers)) {
                    ForEach(DesignerSelection.fingerChoices, id: \.self) { count in
                        Text(String(count)).tag(count)
                    }
                }
                .pickerStyle(.segmented)
                Picker("Type", selection: selection(\.gesture)) {
                    ForEach(DesignerGesture.allCases) { type in
                        Text(type.title + ((type == .tap || type == .swipe) ? "" : " (planned)")).tag(type)
                    }
                }
                if draft.selection.gesture == .swipe {
                    Picker("Direction", selection: selection(\.direction)) {
                        ForEach(Direction.allCases, id: \.self) { direction in
                            Text(directionLabel(direction)).tag(direction)
                        }
                    }
                }
                Picker("Context", selection: selection(\.context)) {
                    ForEach(DesignerContext.allCases) { context in
                        Text(context.title + (context == .anywhere ? "" : " (planned)")).tag(context)
                    }
                }
            }
            editorCard("Assignment") {
                if let original = draft.original {
                    HStack {
                        Text(needsReload ? "Opened with" : "Saved")
                        Spacer()
                        Text(original.action.title + (original.enabled ? "" : " (off)"))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("No unique existing assignment for this selection.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                Picker("Draft action", selection: Binding(
                    get: { draft.assignment.action },
                    set: { draft.setAction($0); resultMessage = nil }
                )) {
                    ForEach(GestureCore.Action.allCases) { action in
                        Text(action.title).tag(action)
                    }
                }
                .disabled(!writableDraft)
                Toggle("Enabled after applying", isOn: Binding(
                    get: { draft.assignment.enabled },
                    set: { draft.setEnabled($0); resultMessage = nil }
                ))
                .toggleStyle(.switch)
                .disabled(!writableDraft || draft.assignment.action == .none)
                if !gesturesEnabled {
                    Text("The global gesture setting is off. Applying does not turn it on.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Divider()
                GestureDraftHistoryControls(
                    canUndo: draft.canUndo, canRedo: draft.canRedo, canReset: draft.canReset,
                    needsReload: needsReload,
                    undo: { draft.undo(); resultMessage = nil },
                    redo: { draft.redo(); resultMessage = nil },
                    reset: { draft.reset(); resultMessage = nil },
                    reload: { reload() })
                HStack {
                    Spacer()
                    Button("Apply") { apply() }
                        .buttonStyle(.borderedProminent)
                        .disabled(status != .ready)
                }
                Text("Undo, redo and reset affect this draft only. Selecting another gesture discards unapplied edits.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            statusCard
            GestureReplayView(selection: draft.selection, bindings: bindings, diagonalSwipes: diagonalSwipes)
            GestureProfileView(selection: draft.selection, diagonalSwipes: diagonalSwipes)
            GestureLayoutView()
        }
        .onDisappear { previewGeneration = UUID() }
    }

    /// Keep a real draft when bindings elsewhere change; status becomes stale
    /// until the user resets/reloads. Never overwrite another page's edit.
    private func selection<Value: Equatable>(_ keyPath: WritableKeyPath<DesignerSelection, Value>) -> Binding<Value> {
        Binding(get: { draft.selection[keyPath: keyPath] }, set: { value in
            var next = draft.selection
            guard next[keyPath: keyPath] != value else { return }
            next[keyPath: keyPath] = value
            previewGeneration = UUID()
            phase = 0.5
            draft = GestureDesignerDraft(selection: next, bindings: bindings)
            resultMessage = nil
        })
    }

    private func reload() {
        draft.reload(bindings: bindings)
        resultMessage = nil
    }

    private func apply() {
        switch onApply(draft) {
        case .success(let updated):
            draft = GestureDesignerDraft(selection: draft.selection, bindings: updated)
            resultMessage = "Assignment saved. No gesture was executed."
        case .failure(let failure):
            resultMessage = failure.explanation
        }
    }

    private func playPreview() {
        let generation = UUID()
        previewGeneration = generation
        if reduceMotion {
            phase = phase == 1 ? 0 : 1
            return
        }
        phase = 0
        withAnimation(.easeInOut(duration: 0.65)) { phase = 1 }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(850))
            guard previewGeneration == generation else { return }
            withAnimation(.easeOut(duration: 0.30)) { phase = 0 }
        }
    }

    private var visualPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Motion preview", systemImage: "hand.point.up.left")
                    .font(.headline)
                Spacer()
                Text("Illustrative")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.primary.opacity(0.06), in: Capsule())
            }
            IllustratorTrackpad(selection: draft.selection, phase: phase)
                .frame(height: 182)
            HStack {
                Text("\(draft.selection.fingers) fingers · \(draft.selection.gesture.title)" +
                     (draft.selection.gesture == .swipe ? " · " + directionLabel(draft.selection.direction) : ""))
                    .font(.subheadline.weight(.medium))
                Spacer()
                Button(action: playPreview) {
                    Label("Play Preview", systemImage: "play.circle")
                }
                .buttonStyle(.bordered)
            }
            Text("Generated contact positions. No live touch data or real action.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.08)))
    }

    private var statusCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: status == .ready ? "checkmark.circle.fill" :
                    status == .unchanged ? "info.circle" : "exclamationmark.triangle")
                .font(.headline)
                .foregroundStyle(status == .ready ? Color.green : status == .unchanged ? Color.secondary : Color.orange)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(status.title).font(.headline)
                Text(resultMessage ?? status.explanation)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14))
    }

    private func editorCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 11, content: content)
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(.primary.opacity(0.038), in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.primary.opacity(0.055)))
        }
    }

    private func directionLabel(_ direction: Direction) -> String {
        switch direction {
        case .left: "Left"
        case .right: "Right"
        case .up: "Up"
        case .down: "Down"
        case .upLeft: "Up left"
        case .upRight: "Up right"
        case .downLeft: "Down left"
        case .downRight: "Down right"
        }
    }
}

struct IllustratorTrackpad: View {
    let selection: DesignerSelection
    let phase: Double

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let points = GestureIllustration.points(for: selection, progress: phase)
            ZStack {
                RoundedRectangle(cornerRadius: 19)
                    .fill(LinearGradient(colors: [Color(nsColor: .controlBackgroundColor), Color(nsColor: .underPageBackgroundColor)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                RoundedRectangle(cornerRadius: 19)
                    .strokeBorder(.primary.opacity(0.18), lineWidth: 1)
                RoundedRectangle(cornerRadius: 15)
                    .strokeBorder(.primary.opacity(0.06), lineWidth: 1)
                    .padding(6)
                ForEach(points.indices, id: \.self) { i in
                    let point = points[i]
                    Circle()
                        .fill(Color.accentColor)
                        .overlay(Circle().strokeBorder(.white.opacity(0.70), lineWidth: 1.5))
                        .shadow(color: Color.accentColor.opacity(0.30), radius: 8)
                        .frame(width: 24, height: 24)
                        .scaleEffect(selection.gesture == .tap ? 1 - 0.25 * phase : 1)
                        .position(x: 18 + point.x * max(1, size.width - 36),
                                  y: 18 + (1 - point.y) * max(1, size.height - 36))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Illustrative \(selection.fingers)-finger \(selection.gesture.title.lowercased()) preview")
    }
}


/// Native draft-history controls. All closures operate on the local draft;
/// the separately rendered Apply button remains the only commit entry point.
struct GestureDraftHistoryControls: View {
    let canUndo: Bool
    let canRedo: Bool
    let canReset: Bool
    let needsReload: Bool
    let undo: () -> Void
    let redo: () -> Void
    let reset: () -> Void
    let reload: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button(action: undo) { Label("Undo", systemImage: "arrow.uturn.backward") }
                    .disabled(!canUndo).help("Undo the last draft edit")
                Button(action: redo) { Label("Redo", systemImage: "arrow.uturn.forward") }
                    .disabled(!canRedo).help("Redo the last undone draft edit")
                Button("Reset Draft", action: reset)
                    .disabled(!canReset).help("Discard draft history and restore the opened assignment")
                Spacer(minLength: 0)
            }
            if needsReload {
                Button("Reload Saved", action: reload)
                    .help("Discard draft history and reload the current saved assignment")
                Text("The saved rule changed or is unavailable. Reset does not reload it; Apply stays blocked until a valid rule is loaded.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
