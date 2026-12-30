import SwiftUI
import GestureCore

/// Standalone native leaf. It can only invoke the pure synthetic corpus;
/// there is deliberately no action closure or input permission handle.
struct GestureReplayView: View {
    let selection: DesignerSelection
    let bindings: [BindingRule]
    let diagonalSwipes: Bool
    @State private var tuning: RecognitionTuning
    @State private var sample: GestureReplaySample

    init(selection: DesignerSelection, bindings: [BindingRule], diagonalSwipes: Bool,
         tuning: RecognitionTuning = .balanced, sample: GestureReplaySample = .clear) {
        self.selection = selection
        self.bindings = bindings
        self.diagonalSwipes = diagonalSwipes
        _tuning = State(initialValue: tuning)
        _sample = State(initialValue: sample)
    }

    private var result: GestureReplayResult {
        GestureReplay.run(selection: selection, tuning: tuning, sample: sample,
                          bindings: bindings, diagonalSwipes: diagonalSwipes)
    }

    var body: some View {
        let outcome = result
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Recognition lab", systemImage: "waveform.path")
                    .font(.headline)
                Spacer()
                Text("Synthetic only")
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(.primary.opacity(0.06), in: Capsule())
            }
            Text("Try the actual recognition engine on generated contact sequences. No action runs and no live input is read.")
                .font(.callout).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Sensitivity")
                .font(.subheadline.weight(.medium))
            Picker("Sensitivity", selection: $tuning) {
                ForEach(RecognitionTuning.allCases) { Text($0.title).tag($0) }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .disabled(outcome.expected == nil)
            Text("Replay only · cardinal swipe threshold \(tuning.cardinalDistance.formatted(.number.precision(.fractionLength(0...1)))) mm on the synthetic trackpad. Live settings stay unchanged.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Picker("Sample", selection: $sample) {
                ForEach(GestureReplaySample.allCases) { Text($0.title).tag($0) }
            }
            .disabled(outcome.expected == nil)
            Text("Short motion varies swipe distance only. Changing a sample immediately recomputes the result.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            VStack(alignment: .leading, spacing: 7) {
                Text(outcome.title)
                    .font(.headline)
                    .foregroundStyle(outcome.cancellation != nil ? Color.orange : Color.primary)
                    .fixedSize(horizontal: false, vertical: true)
                if let diagnostic = outcome.diagnostic {
                    Label(diagnostic.title, systemImage: diagnostic == .duplicate ? "exclamationmark.triangle.fill" : "info.circle")
                        .foregroundStyle(diagnostic == .duplicate ? Color.orange : Color.secondary)
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("\(outcome.frameCount) generated frames · " + (outcome.diagnostic == nil ? "No saved binding inspected" : "Saved binding inspected, never executed"))
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
            Text("Live hardware testing is not part of this lab. The existing Trackpad Preview is a separate, user-initiated test.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.08)))
    }
}
