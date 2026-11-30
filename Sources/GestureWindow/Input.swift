import AppKit
import GestureCore
import TrackpadBridge

private let frameSource = DispatchSource.makeUserDataAddSource(queue: .main)

@MainActor
final class Input {
    static weak var active: Input?

    var onFrame: ((UInt, UnsafeBufferPointer<GWContact>, Double, Double, Double) -> Void)?
    var onMouse: ((NSEvent.EventType, CGPoint) -> Void)?
    private var suppressScrollUntil = 0.0
    private(set) var deviceCount = 0
    private(set) var keyboardTime = -Double.infinity
    private(set) var eventTapAvailable = false

    var trackpadsNeedReconnect: Bool { GWTrackpadsNeedReconnect() }

    private var generation: UInt64 = 0
    private var eventTap: CFMachPort?
    private var tapSource: CFRunLoopSource?
    private var globalMouseMonitor: Any?
    private var localMouseMonitor: Any?
    private var globalKeyMonitor: Any?
    private var localKeyMonitor: Any?

    init() {
        Self.active = self
        frameSource.setEventHandler { GWDrainTrackpadFrames(deliverFrame) }
        frameSource.activate()
    }

    func startTrackpads() {
        clearScrollSuppression()
        generation &+= 1
        deviceCount = Int(GWStartTrackpads(notifyFrames, generation))
    }

    func resetTrackpads() {
        GWStopTrackpads()
        deviceCount = 0
        clearScrollSuppression()
    }

    func accept(device: UInt, contacts: UnsafePointer<GWContact>?, count: Int32,
                time: Double, width: Double, height: Double, generation: UInt64) {
        guard generation == self.generation, deviceCount > 0 else { return }
        onFrame?(device, UnsafeBufferPointer(start: contacts, count: Int(count)), time, width, height)
    }

    func configureScrollFilter(enabled: Bool) {
        if !enabled {
            removeEventTap()
            return
        }
        if let eventTap, CFMachPortIsValid(eventTap) {
            if !CGEvent.tapIsEnabled(tap: eventTap) { CGEvent.tapEnable(tap: eventTap, enable: true) }
            eventTapAvailable = CGEvent.tapIsEnabled(tap: eventTap)
            return
        }
        removeEventTap()
        let mask = CGEventMask(1) << CGEventType.scrollWheel.rawValue
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                          options: .defaultTap, eventsOfInterest: mask,
                                          callback: interceptEvent, userInfo: nil),
              let source = CFMachPortCreateRunLoopSource(nil, tap, 0) else { return }
        eventTap = tap
        tapSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        eventTapAvailable = CGEvent.tapIsEnabled(tap: tap)
    }

    private func removeEventTap() {
        if let tapSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), tapSource, .commonModes) }
        if let eventTap { CFMachPortInvalidate(eventTap) }
        tapSource = nil
        eventTap = nil
        eventTapAvailable = false
        clearScrollSuppression()
    }

    func updateScrollSuppression(isActive: Bool, at time: Double) {
        suppressScrollUntil = isActive ? time + 0.15 : 0
    }

    func clearScrollSuppression() { suppressScrollUntil = 0 }

    fileprivate func filter(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            clearScrollSuppression()
            eventTapAvailable = false
        } else if type == .scrollWheel, ProcessInfo.processInfo.systemUptime < suppressScrollUntil,
                  event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0 {
            return nil
        }
        return Unmanaged.passUnretained(event)
    }

    func configureKeyboardObservation(enabled: Bool) {
        if !enabled {
            if let globalKeyMonitor { NSEvent.removeMonitor(globalKeyMonitor) }
            if let localKeyMonitor { NSEvent.removeMonitor(localKeyMonitor) }
            globalKeyMonitor = nil
            localKeyMonitor = nil
            keyboardTime = -Double.infinity
            return
        }
        if globalKeyMonitor == nil {
            globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
                self?.observeKey(event)
            }
        }
        if localKeyMonitor == nil {
            localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                self?.observeKey(event)
                return event
            }
        }
    }

    private func observeKey(_ event: NSEvent) {
        if event.keyCode < 51, event.modifierFlags.intersection([.command, .control, .option]).isEmpty {
            keyboardTime = ProcessInfo.processInfo.systemUptime
        }
    }

    func configureMouseMonitor(enabled: Bool) {
        if !enabled {
            if let globalMouseMonitor { NSEvent.removeMonitor(globalMouseMonitor) }
            if let localMouseMonitor { NSEvent.removeMonitor(localMouseMonitor) }
            globalMouseMonitor = nil
            localMouseMonitor = nil
            return
        }
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .leftMouseDragged, .leftMouseUp]
        if globalMouseMonitor == nil {
            globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
                self?.onMouse?(event.type, event.cgEvent?.location ?? .zero)
            }
        }
        if localMouseMonitor == nil {
            localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
                self?.onMouse?(event.type, event.cgEvent?.location ?? .zero)
                return event
            }
        }
    }
}

private func notifyFrames() { frameSource.add(data: 1) }

private let deliverFrame: GWFrameHandler = { device, contacts, count, time, width, height, generation in
    MainActor.assumeIsolated {
        Input.active?.accept(device: device, contacts: contacts, count: count, time: time,
                             width: width, height: height, generation: generation)
    }
}

private let interceptEvent: CGEventTapCallBack = { _, type, event, _ in
    MainActor.assumeIsolated {
        guard let input = Input.active else { return Unmanaged.passUnretained(event) }
        return input.filter(type: type, event: event)
    }
}
