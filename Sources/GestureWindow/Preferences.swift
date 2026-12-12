import Foundation
import GestureCore

enum CaptureDestination: String, Codable, CaseIterable, Identifiable {
    case desktop, clipboard
    var id: Self { self }
    var title: String { rawValue.capitalized }
}

struct Preferences: Codable, Equatable {
    private static let bindingDefaultsVersionKey = "gestureBindingDefaultsVersion"
    private static let currentBindingDefaultsVersion = 2

    var enabled = true
    var gestures = true
    var snapping = true
    var edgesEnabled = true
    var left = EdgeSettings()
    var right = EdgeSettings()
    var capturesTo = CaptureDestination.desktop
    var shutterSound = true
    var autoUpdates = true
    var updateFeed = Bundle.main.object(forInfoDictionaryKey: "GestureWindowUpdateFeed") as? String
        ?? "https://api.github.com/repos/laszlo-farkas/gesture-window/releases/latest"
    var welcomed = false
    var bindings = BindingRule.defaults
    private var diagonalSwipesSetting: Bool?
    private var diagonalBindings: [BindingRule]?

    var diagonalSwipes: Bool {
        get { diagonalSwipesSetting ?? false }
        set { diagonalSwipesSetting = newValue }
    }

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

        if defaults.integer(forKey: bindingDefaultsVersionKey) < currentBindingDefaultsVersion {
            let previousDefaults: [(Trigger, Action, Action)] = [
                (Trigger(.swipe, fingers: 3, direction: .up), .volumeUp, .maximize),
                (Trigger(.swipe, fingers: 3, direction: .down), .volumeDown, .minimize)
            ]
            for (trigger, previous, current) in previousDefaults {
                guard let index = prefs.bindings.firstIndex(where: { $0.trigger == trigger }),
                      prefs.bindings[index].enabled,
                      prefs.bindings[index].action == previous else { continue }
                prefs.bindings[index].action = current
            }
            defaults.set(currentBindingDefaultsVersion, forKey: bindingDefaultsVersionKey)
        }

        let storedBindings = prefs.bindings + (prefs.diagonalBindings ?? [])
        prefs.bindings = BindingRule.defaults.map { rule in
            storedBindings.first { $0.trigger == rule.trigger } ?? rule
        }
        prefs.diagonalBindings = nil
        return prefs
    }

    func save(to defaults: UserDefaults) {
        // Old builds still decode the original cardinal bindings; they ignore the new keys.
        var payload = self
        payload.bindings = bindings.filter { $0.trigger.direction?.isDiagonal != true }
        payload.diagonalBindings = bindings.filter { $0.trigger.direction?.isDiagonal == true }
        if let data = try? JSONEncoder().encode(payload) { defaults.set(data, forKey: "preferences") }
    }
}
