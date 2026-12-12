import Foundation

public enum Direction: String, Codable, CaseIterable {
    case left, right, up, down
    case upLeft, upRight, downLeft, downRight

    public var isDiagonal: Bool {
        switch self {
        case .left, .right, .up, .down: false
        case .upLeft, .upRight, .downLeft, .downRight: true
        }
    }

    var label: String {
        switch self {
        case .upLeft: "up-left"
        case .upRight: "up-right"
        case .downLeft: "down-left"
        case .downRight: "down-right"
        default: rawValue
        }
    }
}

public enum GestureKind: String, Codable, CaseIterable {
    case swipe, tap
}

public struct Trigger: Codable, Hashable, Identifiable {
    public let kind: GestureKind
    public let fingers: Int
    public let direction: Direction?

    public init(_ kind: GestureKind, fingers: Int, direction: Direction? = nil) {
        self.kind = kind
        self.fingers = fingers
        self.direction = kind == .swipe ? direction : nil
    }

    public var id: Self { self }

    public var label: String {
        if let direction { return "\(fingers)-finger swipe \(direction.label)" }
        return "\(fingers)-finger tap"
    }

    public static let all = (3...5).flatMap { fingers in
        [Trigger(.tap, fingers: fingers)] +
            Direction.allCases.map { Trigger(.swipe, fingers: fingers, direction: $0) }
    }
}

public enum Action: String, Codable, CaseIterable, Identifiable {
    case none, leftHalf, rightHalf, topLeft, topRight, bottomLeft, bottomRight
    case maximize, minimize, fullScreen, restore
    case volumeUp, volumeDown, mute, brightnessUp, brightnessDown
    case screenshot, screenshotRegion, playPause, nextTrack, previousTrack
    case missionControl, appExpose, showDesktop

    public var id: Self { self }

    public var title: String {
        switch self {
        case .none: "Nothing"
        case .leftHalf: "Left half"
        case .rightHalf: "Right half"
        case .topLeft: "Top left quarter"
        case .topRight: "Top right quarter"
        case .bottomLeft: "Bottom left quarter"
        case .bottomRight: "Bottom right quarter"
        case .maximize: "Maximize"
        case .minimize: "Minimize"
        case .fullScreen: "Toggle full screen"
        case .restore: "Restore window"
        case .volumeUp: "Volume up"
        case .volumeDown: "Volume down"
        case .mute: "Toggle mute"
        case .brightnessUp: "Brightness up"
        case .brightnessDown: "Brightness down"
        case .screenshot: "Capture screen"
        case .screenshotRegion: "Capture selection"
        case .playPause: "Play or pause"
        case .nextTrack: "Next track"
        case .previousTrack: "Previous track"
        case .missionControl: "Mission Control"
        case .appExpose: "App Exposé"
        case .showDesktop: "Show Desktop"
        }
    }

    public var hasPlacement: Bool {
        [.leftHalf, .rightHalf, .topLeft, .topRight, .bottomLeft, .bottomRight, .maximize, .restore].contains(self)
    }

    public var targetsWindow: Bool { hasPlacement || self == .minimize || self == .fullScreen }
}

public struct BindingRule: Codable, Equatable, Identifiable {
    public let trigger: Trigger
    public var action: Action
    public var enabled: Bool

    public var id: Trigger { trigger }

    public static let defaults = Trigger.all.map { trigger -> Self in
        let action: Action
        switch (trigger.fingers, trigger.kind, trigger.direction) {
        case (3, .tap, _): action = .maximize
        case (3, .swipe, .some(.left)): action = .leftHalf
        case (3, .swipe, .some(.right)): action = .rightHalf
        case (3, .swipe, .some(.up)): action = .maximize
        case (3, .swipe, .some(.down)): action = .minimize
        case (3, .swipe, .some(.upLeft)): action = .topLeft
        case (3, .swipe, .some(.upRight)): action = .topRight
        case (3, .swipe, .some(.downLeft)): action = .bottomLeft
        case (3, .swipe, .some(.downRight)): action = .bottomRight
        case (4, .tap, _): action = .screenshotRegion
        case (5, .tap, _): action = .screenshot
        default: action = .none
        }
        return Self(trigger: trigger, action: action, enabled: action != .none)
    }
}

public enum Edge: String, Codable, CaseIterable, Identifiable {
    case left, right
    public var id: Self { self }
}

public enum EdgeAction: String, Codable, CaseIterable, Identifiable {
    case off, brightness, volume
    public var id: Self { self }
    public var symbol: String {
        switch self {
        case .off: "power"
        case .brightness: "sun.max"
        case .volume: "speaker.wave.2"
        }
    }
}

public struct EdgeSettings: Codable, Equatable {
    public var action: EdgeAction = .off
    public var width = 0.08
    public var sensitivity = 1.0
    public var acceleration = 1.0
    public var inverted = false

    public init() {}

    public func change(travel: Double, speed: Double) -> Double {
        let boost = min(3, max(0, (speed - 0.6) * acceleration))
        return (inverted ? -1 : 1) * travel * 0.25 * sensitivity * (1 + boost)
    }
}
