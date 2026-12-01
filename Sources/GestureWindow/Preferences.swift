import Foundation
import GestureCore

enum CaptureDestination: String, Codable, CaseIterable, Identifiable {
    case desktop, clipboard
    var id: Self { self }
    var title: String { rawValue.capitalized }
}

struct Preferences: Codable, Equatable {
    var enabled = true
    var gestures = true
    var snapping = true
    var edgesEnabled = true
    var left = EdgeSettings()
    var right = EdgeSettings()
    var capturesTo = CaptureDestination.desktop
    var shutterSound = true
    var autoUpdates = false
    var updateFeed = Bundle.main.object(forInfoDictionaryKey: "GestureWindowUpdateFeed") as? String
        ?? "https://api.github.com/repos/laszlo-farkas/gesture-window/releases/latest"
    var welcomed = false
    var bindings = BindingRule.defaults

    var usesTrackpad: Bool {
        gestures || (edgesEnabled && (left.action != .off || right.action != .off))
    }

    subscript(edge: Edge) -> EdgeSettings {
        get { edge == .left ? left : right }
        set {
            if edge == .left { left = newValue } else { right = newValue }
        }
    }

    static func load(from defaults: UserDefaults) -> Self {
        guard let data = defaults.data(forKey: "preferences"),
              var prefs = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        prefs.bindings = BindingRule.defaults.map { rule in
            prefs.bindings.first { $0.trigger == rule.trigger } ?? rule
        }
        return prefs
    }

    func save(to defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: "preferences") }
    }
}
