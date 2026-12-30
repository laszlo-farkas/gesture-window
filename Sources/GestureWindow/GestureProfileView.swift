import SwiftUI
import GestureCore

/// Invented sample only, not a live profile editor, import file picker, or
/// action dispatcher. The same canonical codec/resolver powers the rehearsal.
struct GestureProfileView: View {
    let selection: DesignerSelection
    let diagonalSwipes: Bool
    @State private var application = true
    @State private var region: RehearsalRegion
    @State private var atEdge: Bool

    init(selection: DesignerSelection, diagonalSwipes: Bool,
         region: RehearsalRegion = .titleBar, atEdge: Bool = false) {
        self.selection = selection; self.diagonalSwipes = diagonalSwipes
        _region = State(initialValue: region); _atEdge = State(initialValue: atEdge)
    }

    private var trigger: Trigger? {
        var current = selection; current.context = .anywhere
        return current.legacyTrigger
    }

    private var rehearsal: (ProfileResolution, Int)? {
        guard let trigger else { return nil }
        let app = "com.example.editor"
        let doc = ProfileDocument(rules: [
            .init(context: .anywhere, trigger: trigger, action: .maximize),
            .init(application: app, context: .wholeWindow, trigger: trigger, action: .leftHalf),
            .init(application: app, context: .titleBar, trigger: trigger, action: .rightHalf),
            .init(application: app, context: .trackpadEdge, trigger: trigger, action: .restore)
        ])
        guard let bytes = try? ProfileCodec.export(doc),
              let imported = try? ProfileCodec.importDocument(bytes) else { return nil }
        return (ProfileResolver.resolve(imported, trigger: trigger,
                                        sample: .init(application: application ? app : "com.example.other",
                                                      region: region, atTrackpadEdge: atEdge),
                                        diagonalSwipes: diagonalSwipes), bytes.count)
    }

    var body: some View {
        let result = rehearsal
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Profile rehearsal", systemImage: "square.stack.3d.up").font(.headline)
                Spacer()
                Text("Preview only").font(.caption.weight(.medium))
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(.primary.opacity(0.06), in: Capsule())
            }
            Text("Explore scope precedence for the selected tap or swipe with invented rules and app names. No profile is saved or activated.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Picker("Example app", selection: $application) {
                Text("Example Editor").tag(true)
                Text("Other app").tag(false)
            }
            .disabled(trigger == nil)
            Picker("Example region", selection: $region) {
                ForEach(RehearsalRegion.allCases) { Text($0.title).tag($0) }
            }
            .disabled(trigger == nil)
            Toggle("At trackpad edge", isOn: $atEdge).disabled(trigger == nil)
            Divider()
            if let (decision, bytes) = result {
                Text(decision.title)
                    .font(.headline)
                    .foregroundStyle(decision == .ambiguous ? Color.orange : Color.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Version 1 · \(bytes) bytes · synthetic export/import validated")
                    .font(.caption).foregroundStyle(.secondary)
                Text("Editor: Window → Left half; Title bar → Right half; Edge → Restore. Global → Maximize.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Only existing tap and swipe vocabulary is available.").font(.callout).foregroundStyle(.secondary)
            }
            if let trigger {
                let possible = PossibleSystemGesture.warnings(for: trigger)
                if !possible.isEmpty {
                    Divider()
                    Label("Possible macOS gesture overlap", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange).font(.headline)
                    ForEach(possible, id: \.rawValue) { Text("• " + $0.rawValue).font(.callout) }
                    Text("Based on Apple documentation. Settings and actual interference are not detected.")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.08)))
    }
}
