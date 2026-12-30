import Foundation

/// A nonpersisted designer vocabulary. Unimplemented families never become
/// legacy Trigger values or execute an action.
public enum DesignerGesture: String, CaseIterable, Identifiable {
    case tap, swipe, pinch, hold, compound
    public var id: Self { self }
    public var title: String { rawValue.capitalized }
}

public enum DesignerContext: String, CaseIterable, Identifiable {
    case anywhere, wholeWindow, titleBar, dock, menuBar, trackpadEdge, application
    public var id: Self { self }
    public var title: String {
        switch self {
        case .anywhere: "Anywhere (current behavior)"
        case .wholeWindow: "Whole window"
        case .titleBar: "Title bar"
        case .dock: "Dock"
        case .menuBar: "Menu bar"
        case .trackpadEdge: "Trackpad edge"
        case .application: "Per application"
        }
    }
}

public struct DesignerSelection: Equatable {
    /// Only these choices are exposed. A malformed external value is still rejected.
    public static let fingerChoices = [3, 4, 5]
    public var fingers: Int
    public var gesture: DesignerGesture
    public var direction: Direction
    public var context: DesignerContext

    public init(fingers: Int = 3, gesture: DesignerGesture = .swipe,
                direction: Direction = .right, context: DesignerContext = .anywhere) {
        self.fingers = fingers
        self.gesture = gesture
        self.direction = direction
        self.context = context
    }

    /// The only bridge into the current runtime's trigger vocabulary.
    public var legacyTrigger: Trigger? {
        guard Self.fingerChoices.contains(fingers), context == .anywhere else { return nil }
        switch gesture {
        case .tap: return Trigger(.tap, fingers: fingers)
        case .swipe: return Trigger(.swipe, fingers: fingers, direction: direction)
        case .pinch, .hold, .compound: return nil
        }
    }
}

public struct DesignerAssignment: Equatable {
    public var action: Action
    public var enabled: Bool

    public init(action: Action = .none, enabled: Bool = false) {
        self.action = action
        self.enabled = enabled
    }

    public init(_ rule: BindingRule) {
        self.init(action: rule.action, enabled: rule.enabled)
    }
}

public enum DesignerStatus: Equatable, Error {
    case ready, unchanged, reservedFingerCount, plannedGesture, plannedContext
    case diagonalDisabled, missingBinding, duplicateBinding, staleBinding, invalidAssignment

    public var title: String {
        switch self {
        case .ready: "Ready to apply"
        case .unchanged: "No changes"
        case .reservedFingerCount: "Unsupported finger count"
        case .plannedGesture: "Gesture not available yet"
        case .plannedContext: "Context not available yet"
        case .diagonalDisabled: "Diagonal swipes are off"
        case .missingBinding: "Binding not found"
        case .duplicateBinding: "Conflicting bindings"
        case .staleBinding: "Assignment changed"
        case .invalidAssignment: "Choose an action"
        }
    }

    public var explanation: String {
        switch self {
        case .ready: "Apply updates only this assignment. Preview does not run it."
        case .unchanged: "Change the action or enabled state to edit this assignment."
        case .reservedFingerCount: "Gesture Window supports three, four or five fingers only. Two-finger macOS gestures are reserved."
        case .plannedGesture: "This family is a design preview only. It cannot be assigned or executed yet."
        case .plannedContext: "The current engine uses the anywhere context. Other contexts are not active yet."
        case .diagonalDisabled: "Enable diagonal swipes in Gestures before editing this assignment. This designer never turns them on."
        case .missingBinding: "The original assignment is missing. Return to Gestures or select another trigger."
        case .duplicateBinding: "More than one rule matches this exact trigger. No action will be chosen."
        case .staleBinding: "The saved assignment changed since this draft opened. Reload it before applying."
        case .invalidAssignment: "An enabled assignment must have an action other than Nothing."
        }
    }
}

/// A value-only edit. Baseline is captured when selecting a trigger, and
/// compared against the latest authoritative rule at explicit Apply.
public struct GestureDesignerDraft: Equatable {
    public let selection: DesignerSelection
    public let original: BindingRule?
    public private(set) var assignment: DesignerAssignment
    public static let historyLimit = 32
    private var undoHistory: [DesignerAssignment] = []
    private var redoHistory: [DesignerAssignment] = []

    public init(selection: DesignerSelection = .init(), bindings: [BindingRule]) {
        self.selection = selection
        let matches = selection.legacyTrigger.map { trigger in bindings.filter { $0.trigger == trigger } } ?? []
        original = matches.count == 1 ? matches.first : nil
        assignment = original.map(DesignerAssignment.init) ?? DesignerAssignment()
    }

    public var canUndo: Bool { !undoHistory.isEmpty }
    public var canRedo: Bool { !redoHistory.isEmpty }
    public var canReset: Bool {
        canUndo || canRedo || assignment != (original.map(DesignerAssignment.init) ?? DesignerAssignment())
    }

    private static func appendBounded(_ value: DesignerAssignment, to history: inout [DesignerAssignment]) {
        if history.count == historyLimit { history.removeFirst() }
        history.append(value)
    }

    private mutating func replaceAssignment(_ next: DesignerAssignment) {
        guard next != assignment else { return }
        Self.appendBounded(assignment, to: &undoHistory)
        assignment = next
        // A meaningful new edit after Undo discards the old future branch.
        redoHistory.removeAll(keepingCapacity: true)
    }

    public mutating func setAction(_ action: Action) {
        replaceAssignment(.init(action: action, enabled: action != .none))
    }

    public mutating func setEnabled(_ enabled: Bool) {
        replaceAssignment(.init(action: assignment.action, enabled: enabled))
    }

    public mutating func undo() {
        guard let old = undoHistory.popLast() else { return }
        Self.appendBounded(assignment, to: &redoHistory)
        assignment = old
    }

    public mutating func redo() {
        guard let next = redoHistory.popLast() else { return }
        Self.appendBounded(assignment, to: &undoHistory)
        assignment = next
    }

    /// Discard local history and restore the captured baseline, not a fresh
    /// authoritative rule. A stale baseline remains stale until explicit reload.
    public mutating func reset() {
        assignment = original.map(DesignerAssignment.init) ?? DesignerAssignment()
        undoHistory.removeAll(keepingCapacity: true)
        redoHistory.removeAll(keepingCapacity: true)
    }

    /// Only explicit rebase or a successful Apply/selection transition can
    /// replace the captured baseline. No settings are written here.
    public mutating func reload(bindings: [BindingRule]) {
        self = GestureDesignerDraft(selection: selection, bindings: bindings)
    }

    public func status(bindings current: [BindingRule], diagonalSwipes: Bool) -> DesignerStatus {
        guard DesignerSelection.fingerChoices.contains(selection.fingers) else { return .reservedFingerCount }
        guard selection.gesture == .tap || selection.gesture == .swipe else { return .plannedGesture }
        guard selection.context == .anywhere, let trigger = selection.legacyTrigger else { return .plannedContext }
        guard diagonalSwipes || trigger.direction?.isDiagonal != true else { return .diagonalDisabled }
        let matches = current.filter { $0.trigger == trigger }
        guard !matches.isEmpty else { return .missingBinding }
        guard matches.count == 1 else { return .duplicateBinding }
        guard let original, original == matches[0] else { return .staleBinding }
        guard !assignment.enabled || assignment.action != .none else { return .invalidAssignment }
        return assignment == DesignerAssignment(original) ? .unchanged : .ready
    }

    public func applying(to current: [BindingRule], diagonalSwipes: Bool) -> Result<[BindingRule], DesignerStatus> {
        let status = status(bindings: current, diagonalSwipes: diagonalSwipes)
        guard status == .ready, let trigger = selection.legacyTrigger,
              let index = current.firstIndex(where: { $0.trigger == trigger }) else { return .failure(status) }
        var result = current
        result[index].action = assignment.action
        result[index].enabled = assignment.enabled
        return .success(result)
    }
}

/// Shared fail-closed action lookup for the existing runtime. No new gesture
/// is executed, including ad hoc or malformed decoded two-finger triggers.
public enum GestureBindingResolution {
    public static func diagnostic(for trigger: Trigger, in bindings: [BindingRule],
                                  diagonalSwipes: Bool) -> BindingDiagnostic {
        guard Trigger.all.contains(trigger) else { return .unsupported }
        guard diagonalSwipes || trigger.direction?.isDiagonal != true else { return .diagonalOff }
        var matching: BindingRule?
        for rule in bindings where rule.trigger == trigger {
            guard matching == nil else { return .duplicate }
            matching = rule
        }
        guard let matching else { return .missing }
        guard matching.enabled else { return .disabled }
        guard matching.action != .none else { return .noAction }
        return .mapped(matching.action)
    }

    public static func action(for trigger: Trigger, in bindings: [BindingRule],
                              diagonalSwipes: Bool) -> Action? {
        guard case .mapped(let action) = diagnostic(for: trigger, in: bindings, diagonalSwipes: diagonalSwipes)
        else { return nil }
        return action
    }
}

/// Illustrative normalized contact positions for the designer. All input is
/// generated locally; no recognizer or trackpad is read. y points up.
public enum GestureIllustration {
    public static func points(for selection: DesignerSelection, progress raw: Double) -> [Point] {
        guard DesignerSelection.fingerChoices.contains(selection.fingers) else { return [] }
        let p = raw.isFinite ? min(1, max(0, raw)) : 0
        let direction: (Double, Double)
        switch selection.direction {
        case .left: direction = (-1, 0)
        case .right: direction = (1, 0)
        case .up: direction = (0, 1)
        case .down: direction = (0, -1)
        case .upLeft: direction = (-0.707, 0.707)
        case .upRight: direction = (0.707, 0.707)
        case .downLeft: direction = (-0.707, -0.707)
        case .downRight: direction = (0.707, -0.707)
        }
        return (0..<selection.fingers).map { index in
            let offset = Double(index) - Double(selection.fingers - 1) / 2
            let x = 0.50 + offset * 0.095
            let y = 0.50 - abs(offset) * 0.027
            switch selection.gesture {
            case .swipe:
                return Point(x + direction.0 * (p - 0.5) * 0.48,
                             y + direction.1 * (p - 0.5) * 0.48)
            case .tap:
                return Point(x, y)
            case .pinch:
                return Point(0.5 + (x - 0.5) * (1.45 - p * 0.85), y)
            case .hold, .compound:
                // No invented recognition sequence for an unimplemented family.
                return Point(x, y)
            }
        }
    }
}

/// While the illustrative designer is visible, raw frames already arriving
/// from the existing listener cannot dispatch anything. A partially held
/// contact sequence remains suppressed until a complete lift after leaving.
public struct DesignerInputGate {
    private var waitingForLift = false
    public var requiresLift: Bool { waitingForLift }
    public init() {}

    public mutating func transitioned(hadContacts: Bool) {
        // An idle/stalled bookkeeping reset is not proof of an observed lift.
        waitingForLift = waitingForLift || hadContacts
    }

    public mutating func allowsFrame(designerVisible: Bool, hasContacts: Bool) -> Bool {
        if designerVisible {
            waitingForLift = hasContacts
            return false
        }
        if waitingForLift {
            if !hasContacts { waitingForLift = false }
            return false
        }
        return true
    }
}
