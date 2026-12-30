import Foundation

/// Rehearsal data only; not a runtime activation policy or saved preference.
public enum ProfileContext: String, Codable, CaseIterable, Identifiable {
    case anywhere, wholeWindow, titleBar, dock, menuBar, trackpadEdge
    public var id: Self { self }
    public var title: String {
        switch self {
        case .anywhere: "Anywhere"
        case .wholeWindow: "Window"
        case .titleBar: "Title bar"
        case .dock: "Dock"
        case .menuBar: "Menu bar"
        case .trackpadEdge: "Trackpad edge"
        }
    }
}

public enum RehearsalRegion: String, CaseIterable, Identifiable {
    case outsideWindow, window, titleBar, dock, menuBar
    public var id: Self { self }
    public var title: String {
        switch self {
        case .outsideWindow: "Outside window"
        case .window: "Window body"
        case .titleBar: "Title bar"
        case .dock: "Dock"
        case .menuBar: "Menu bar"
        }
    }
}

public struct ProfileRule: Codable, Equatable {
    /// nil means global. Application identity is an exact invented identifier.
    public let application: String?
    public let context: ProfileContext
    public let trigger: Trigger
    public let action: Action
    public let enabled: Bool

    public init(application: String? = nil, context: ProfileContext,
                trigger: Trigger, action: Action, enabled: Bool = true) {
        self.application = application; self.context = context; self.trigger = trigger
        self.action = action; self.enabled = enabled
    }
}

public struct ProfileDocument: Codable, Equatable {
    public let version: Int
    public let rules: [ProfileRule]
    public init(version: Int = 1, rules: [ProfileRule]) {
        self.version = version; self.rules = rules
    }
}

public enum ProfileFormatError: Error, Equatable {
    case tooLarge, malformed, unsupportedVersion, tooManyRules, invalidApplication,
         invalidTrigger, invalidAssignment, duplicateRule, nonCanonical
}

public enum ProfileCodec {
    public static let maxBytes = 65_536
    public static let maxRules = 128

    public static func validApplication(_ value: String) -> Bool {
        guard (3...128).contains(value.utf8.count) else { return false }
        let labels = value.split(separator: ".", omittingEmptySubsequences: false)
        return labels.count >= 2 && labels.allSatisfy { label in
            guard let first = label.utf8.first, let last = label.utf8.last else { return false }
            func alphanumeric(_ c: UInt8) -> Bool { (97...122).contains(c) || (48...57).contains(c) }
            return alphanumeric(first) && alphanumeric(last) &&
                label.utf8.allSatisfy { alphanumeric($0) || $0 == 45 }
        }
    }

    private struct Key: Hashable {
        let application: String?
        let context: ProfileContext
        let trigger: Trigger
    }

    public static func validate(_ document: ProfileDocument) throws {
        guard document.version == 1 else { throw ProfileFormatError.unsupportedVersion }
        guard document.rules.count <= maxRules else { throw ProfileFormatError.tooManyRules }
        var keys = Set<Key>()
        for rule in document.rules {
            if let app = rule.application, !validApplication(app) { throw ProfileFormatError.invalidApplication }
            guard Trigger.all.contains(rule.trigger) else { throw ProfileFormatError.invalidTrigger }
            guard !rule.enabled || rule.action != .none else { throw ProfileFormatError.invalidAssignment }
            guard keys.insert(Key(application: rule.application, context: rule.context, trigger: rule.trigger)).inserted
            else { throw ProfileFormatError.duplicateRule }
        }
    }

    public static func export(_ document: ProfileDocument) throws -> Data {
        try validate(document)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let bytes = try encoder.encode(document)
        guard bytes.count <= maxBytes else { throw ProfileFormatError.tooLarge }
        return bytes
    }

    /// Canonical rehearsal transport only: byte equality rejects unknown
    /// fields, duplicate object keys, alternate encodings and trailing data.
    /// No filesystem handle, persistence, or application callback.
    public static func importDocument(_ data: Data) throws -> ProfileDocument {
        guard data.count <= maxBytes else { throw ProfileFormatError.tooLarge }
        let document: ProfileDocument
        do { document = try JSONDecoder().decode(ProfileDocument.self, from: data) }
        catch { throw ProfileFormatError.malformed }
        try validate(document)
        guard try export(document) == data else { throw ProfileFormatError.nonCanonical }
        return document
    }
}

public struct ProfileSample {
    public let application: String?
    public let region: RehearsalRegion
    public let atTrackpadEdge: Bool

    public init(application: String?, region: RehearsalRegion, atTrackpadEdge: Bool = false) {
        self.application = application; self.region = region; self.atTrackpadEdge = atTrackpadEdge
    }
}

public enum ProfileResolution: Equatable {
    case unsupported, diagonalOff, invalidDocument, unknownApplication, missing, ambiguous, disabled
    case rehearsal(ProfileRule)
    public var title: String {
        switch self {
        case .unsupported: "Unsupported trigger"
        case .diagonalOff: "Diagonal swipes are off"
        case .invalidDocument: "Invalid profile document"
        case .unknownApplication: "Application context unknown"
        case .missing: "No matching rule"
        case .ambiguous: "Overlapping contexts: no selection"
        case .disabled: "Matching rule explicitly off"
        case .rehearsal(let rule): "Rehearsed action: " + rule.action.title
        }
    }
}

public enum ProfileResolver {
    public static func resolve(_ document: ProfileDocument, trigger: Trigger, sample: ProfileSample,
                               diagonalSwipes: Bool) -> ProfileResolution {
        guard Trigger.all.contains(trigger) else { return .unsupported }
        guard diagonalSwipes || trigger.direction?.isDiagonal != true else { return .diagonalOff }
        guard (try? ProfileCodec.validate(document)) != nil else { return .invalidDocument }
        if let app = sample.application, !ProfileCodec.validApplication(app) { return .unknownApplication }
        let matching = document.rules.filter { $0.trigger == trigger && matches($0.context, sample) }
        if sample.application == nil && matching.contains(where: { $0.application != nil }) { return .unknownApplication }
        let appRules = matching.filter { $0.application != nil && $0.application == sample.application }
        let candidates = appRules.isEmpty ? matching.filter { $0.application == nil } : appRules
        let maximal = candidates.filter { candidate in
            !candidates.contains { stronger($0.context, than: candidate.context) }
        }
        guard !maximal.isEmpty else { return .missing }
        guard maximal.count == 1, let winner = maximal.first else { return .ambiguous }
        return winner.enabled ? .rehearsal(winner) : .disabled
    }

    private static func matches(_ c: ProfileContext, _ s: ProfileSample) -> Bool {
        switch c {
        case .anywhere: true
        case .wholeWindow: s.region == .window || s.region == .titleBar
        case .titleBar: s.region == .titleBar
        case .dock: s.region == .dock
        case .menuBar: s.region == .menuBar
        case .trackpadEdge: s.atTrackpadEdge
        }
    }

    /// Window/title bar nesting is proven by this model. Physical edge and
    /// screen-region scopes are incomparable; never choose between them.
    private static func stronger(_ a: ProfileContext, than b: ProfileContext) -> Bool {
        a != b && (b == .anywhere || (a == .titleBar && b == .wholeWindow))
    }
}

public enum PossibleSystemGesture: String, CaseIterable {
    case lookup = "Look up and data detectors"
    case drag = "Three-finger drag"
    case spaces = "Switch desktops or full-screen apps"
    case missionControl = "Mission Control"
    case expose = "App Exposé"
    case thumbPinchSpread = "Thumb-and-three-finger pinch or spread"

    /// Documentation-only warning, never a setting probe or conflict detector.
    public static func warnings(for trigger: Trigger) -> [Self] {
        guard Trigger.all.contains(trigger) else { return [] }
        var result: [Self] = []
        if trigger.fingers == 3 {
            if trigger.kind == .tap { result.append(.lookup) }
            if trigger.kind == .swipe { result.append(.drag) }
        }
        if (3...4).contains(trigger.fingers), trigger.kind == .swipe {
            switch trigger.direction {
            case .left, .right: result.append(.spaces)
            case .up: result.append(.missionControl)
            case .down: result.append(.expose)
            default: break
            }
        }
        // A four-contact thumb gesture is a possible physical overlap, not a
        // statement that a four-finger tap/swipe equals the native pinch.
        if trigger.fingers == 4 { result.append(.thumbPinchSpread) }
        return result
    }
}
