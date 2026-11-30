import AppKit
import AudioToolbox
import CoreAudio
import GestureCore
import TrackpadBridge

@MainActor
final class SystemControls {
    func builtInDisplay() -> CGDirectDisplayID? {
        var displays = [CGDirectDisplayID](repeating: 0, count: 32)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(UInt32(displays.count), &displays, &count) == .success else { return nil }
        return displays.prefix(Int(count)).first { CGDisplayIsBuiltin($0) != 0 }
    }

    func brightness() -> Double? {
        guard let display = builtInDisplay() else { return nil }
        var value: Float = 0
        return GWReadBrightness(display, &value) == 0 ? Double(value) : nil
    }

    func setBrightness(_ value: Double) -> Bool {
        guard let display = builtInDisplay() else { return false }
        return GWWriteBrightness(display, Float(min(1, max(0, value)))) == 0
    }

    private func audioDevice() -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr,
              device != kAudioObjectUnknown else { return nil }
        return device
    }

    private func volumeProperties(_ device: AudioDeviceID) -> [AudioObjectPropertyAddress] {
        var main = AudioObjectPropertyAddress(mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                                              mScope: kAudioDevicePropertyScopeOutput,
                                              mElement: kAudioObjectPropertyElementMain)
        if AudioObjectHasProperty(device, &main) { return [main] }
        return (0...2).compactMap { element in
            var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar,
                                                     mScope: kAudioDevicePropertyScopeOutput,
                                                     mElement: AudioObjectPropertyElement(element))
            return AudioObjectHasProperty(device, &address) ? address : nil
        }
    }

    func volume() -> Double? {
        guard let device = audioDevice() else { return nil }
        let values: [Float] = volumeProperties(device).compactMap { address in
            var address = address
            var value: Float = 0
            var size = UInt32(MemoryLayout<Float>.size)
            return AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr ? value : nil
        }
        guard !values.isEmpty else { return nil }
        return Double(values.reduce(0, +)) / Double(values.count)
    }

    func setVolume(_ value: Double, unmute: Bool) -> Bool {
        guard let device = audioDevice() else { return false }
        var scalar = Float(min(1, max(0, value)))
        let results = volumeProperties(device).map { address in
            var address = address
            return AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Float>.size), &scalar) == noErr
        }
        if results.contains(true), unmute, value > 0 { _ = mute(device, enabled: false) }
        return results.contains(true)
    }

    private func mute(_ device: AudioDeviceID, enabled: Bool?) -> Bool {
        var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyMute,
                                                 mScope: kAudioDevicePropertyScopeOutput,
                                                 mElement: kAudioObjectPropertyElementMain)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr else { return false }
        value = (enabled ?? (value == 0)) ? 1 : 0
        return AudioObjectSetPropertyData(device, &address, 0, nil, size, &value) == noErr
    }

    func run(_ action: Action) -> Bool {
        switch action {
        case .volumeUp: return mediaKey(0)
        case .volumeDown: return mediaKey(1)
        case .mute: return mediaKey(7)
        case .playPause: return mediaKey(16)
        case .nextTrack: return mediaKey(17)
        case .previousTrack: return mediaKey(18)
        case .brightnessUp, .brightnessDown:
            guard let current = brightness() else { return false }
            return setBrightness(current + (action == .brightnessUp ? 0.0625 : -0.0625))
        case .missionControl:
            return postSpaceNotification("com.apple.expose.awake")
        case .appExpose:
            return postSpaceNotification("com.apple.expose.front.awake")
        case .showDesktop:
            return postSpaceNotification("com.apple.showdesktop.awake")
        default: return false
        }
    }

    private func postSpaceNotification(_ name: String) -> Bool {
        DistributedNotificationCenter.default().postNotificationName(
            Notification.Name(name), object: nil, userInfo: nil, deliverImmediately: true)
        return true
    }

    private func mediaKey(_ key: Int) -> Bool {
        guard AXIsProcessTrusted() else { return false }
        for state in [0xA, 0xB] {
            guard let event = NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [],
                                                 timestamp: 0, windowNumber: 0, context: nil, subtype: 8,
                                                 data1: (key << 16) | (state << 8), data2: -1)?.cgEvent else { return false }
            event.post(tap: .cghidEventTap)
        }
        return true
    }
}
