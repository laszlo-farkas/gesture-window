import Foundation

/// Current binding diagnostics, shared with the actual dispatcher. Multiple
/// matching rows conflict even if one of them is disabled.
public enum BindingDiagnostic: Equatable {
    case unsupported, diagonalOff, missing, duplicate, disabled, noAction, mapped(Action)
    public var title: String {
        switch self {
        case .unsupported: "Unsupported trigger"
        case .diagonalOff: "Diagonal swipes are off"
        case .missing: "No saved binding"
        case .duplicate: "Conflicting saved bindings"
        case .disabled: "Saved binding is disabled"
        case .noAction: "No action assigned"
        case .mapped(let action): "Saved action: " + action.title
        }
    }
}

public enum GestureReplaySample: String, CaseIterable, Identifiable {
    case clear, short, typing, lateContact, interruption, reversedTime, duplicateContact, held
    public var id: Self { self }
    public var title: String {
        switch self {
        case .clear: "Clear motion"
        case .short: "Short motion"
        case .typing: "Typing interruption"
        case .lateContact: "Late contact"
        case .interruption: "Frame gap"
        case .reversedTime: "Reversed timestamp"
        case .duplicateContact: "Duplicate contact"
        case .held: "No lift"
        }
    }
}

public struct GestureReplayResult: Equatable {
    public let expected: Trigger?
    public let recognized: Trigger?
    public let cancellation: RecognitionCancellation?
    public let diagnostic: BindingDiagnostic?
    public let frameCount: Int
    public var title: String {
        if expected == nil { return "Selection is not available in the engine" }
        if let cancellation { return "Cancelled: " + cancellation.rawValue }
        guard let recognized else { return "No gesture recognized" }
        return recognized == expected ? "Recognized " + recognized.label : "Different gesture: " + recognized.label
    }
}

/// A bounded, deterministic corpus fed through the same core Recognizer as
/// production. No hardware, Action dispatcher, permission or storage handle.
public enum GestureReplay {
    public static func run(selection: DesignerSelection, tuning: RecognitionTuning,
                           sample: GestureReplaySample, bindings: [BindingRule],
                           diagonalSwipes: Bool) -> GestureReplayResult {
        guard let expected = selection.legacyTrigger else {
            return .init(expected: nil, recognized: nil, cancellation: nil, diagnostic: nil, frameCount: 0)
        }
        let count = selection.fingers
        let diagonal = expected.direction?.isDiagonal == true
        let motion: (Double, Double)
        switch expected.direction {
        case .left: motion = (-1, 0)
        case .right: motion = (1, 0)
        case .up: motion = (0, 1)
        case .down: motion = (0, -1)
        case .upLeft: motion = (-1, 1)
        case .upRight: motion = (1, 1)
        case .downLeft: motion = (-1, -1)
        case .downRight: motion = (1, -1)
        case nil: motion = (0, 0)
        }
        func row(_ distance: Double) -> [Contact] {
            (0..<count).map {
                Contact(id: Int32($0 + 1), point: Point(0.30 + Double($0) * 0.075 + motion.0 * distance / 120,
                                                   0.57 + motion.1 * distance / 75), major: 5)
            }
        }
        let end = sample == .short ? (diagonal ? 7.0 : 9.0) : 18.0
        let regular = row(end)
        var recognizer = Recognizer(tuning: tuning)
        var recognized: Trigger?
        var cancellation: RecognitionCancellation?
        var frameCount = 0
        func feed(_ contacts: [Contact], _ time: Double, typing: Bool = false) {
            frameCount += 1
            let result = contacts.withUnsafeBufferPointer {
                recognizer.consume($0, at: time, width: 120, height: 75,
                                   leftZone: 0, rightZone: 0, typing: typing, diagonalSwipes: diagonalSwipes)
            }
            if cancellation == nil { cancellation = result.cancellation }
            for signal in result.signals {
                if case .gesture(let trigger) = signal { recognized = trigger }
            }
        }
        feed(row(0), 0)
        feed(row(end * 0.45), 0.08)
        feed(regular, 0.15)
        switch sample {
        case .clear, .short: feed([], 0.20)
        case .typing: feed(regular, 0.17, typing: true); feed([], 0.20)
        case .lateContact:
            feed(regular + [.init(id: 99, point: Point(0.78, 0.58), major: 5)], 0.17); feed([], 0.20)
        case .interruption: feed(regular, 0.80); feed([], 0.85)
        case .reversedTime: feed(regular, 0.10); feed([], 0.20)
        case .duplicateContact: feed(regular + [regular[0]], 0.17); feed([], 0.20)
        case .held: break
        }
        let diagnostic = GestureBindingResolution.diagnostic(for: recognized ?? expected, in: bindings, diagonalSwipes: diagonalSwipes)
        return .init(expected: expected, recognized: recognized, cancellation: cancellation, diagnostic: diagnostic, frameCount: frameCount)
    }
}
