import AppKit
import GestureCore
import ServiceManagement
import TrackpadBridge

@MainActor
final class Controller: ObservableObject {
    @Published var preferences: Preferences {
        didSet {
            guard oldValue != preferences else { return }
            preferences.save(to: defaults)
            if oldValue.enabled != preferences.enabled || oldValue.usesTrackpad != preferences.usesTrackpad ||
                oldValue.snapping != preferences.snapping || oldValue.gestures != preferences.gestures ||
                oldValue.edgesEnabled != preferences.edgesEnabled {
                configure()
            }
            if !oldValue.autoUpdates && preferences.autoUpdates { checkUpdates(manual: false) }
        }
    }

    @Published private(set) var trusted = false
    @Published private(set) var deviceCount = 0
    @Published private(set) var filteringAvailable = false
    @Published private(set) var liveTouches: [Point] = []
    @Published private(set) var lastGesture = ""
    @Published private(set) var message = ""
    @Published private(set) var loginStatus = SMAppService.Status.notRegistered
    var observingTouches = false {
        didSet {
            guard oldValue != observingTouches else { return }
            if !observingTouches { liveTouches = [] }
            configure()
        }
    }

    // Illustrative designer is independent of the raw trackpad listener.
    // Do not dispatch a partially held sequence after changing surfaces.
    var designingGestures = false {
        didSet {
            guard oldValue != designingGestures else { return }
            input.clearScrollSuppression()
            endSlide()
            level.clear()
            if designingGestures { windowTask?.cancel() }
            for state in devices.values {
                state.designerGate.transitioned(hadContacts: state.lastFrame > 0 || state.recognizer.requiresFullLift)
                state.recognizer = Recognizer()
                state.count = 0
            }
        }
    }

    let updates: Updates
    let license: License
    private let defaults: UserDefaults
    private let input = Input()
    private let windows = WindowManager()
    private let system = SystemControls()
    private let capture = Capture()
    private let preview = SnapPreview()
    private let level = LevelPanel()
    private let contactStorage = UnsafeMutablePointer<Contact>.allocate(capacity: 24)

    private final class DeviceState {
        var recognizer = Recognizer()
        var designerGate = DesignerInputGate()
        var lastFrame = 0.0
        var count = 0
    }

    private struct Slide {
        let device: UInt
        let action: EdgeAction
        var value: Double
        var applied: Double
    }

    private struct Drag {
        let window: AXUIElement
        let initialFrame: CGRect
        let initialPointer: CGPoint
        var verified = false
        var placement: Placement?
        var lastSampleTime = 0.0
    }

    private var devices: [UInt: DeviceState] = [:]
    private var capturingTrackpad = false
    private var recovery = TrackpadRecovery()
    private var restartLiftGate = RestartLiftGate()
    private var stalledTrackpads: Set<UInt> = []
    private(set) var bridgeNeedsReconnect = false
    private var slide: Slide?
    private var drag: Drag?
    private var windowTask: Task<Void, Never>?
    private var healthTimer: Timer?
    private var wakeObserver: NSObjectProtocol?
    private var displayObserver: NSObjectProtocol?
    private var hotplug = HotplugMonitor()
    private var hotplugWork: DispatchWorkItem?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        preferences = Preferences.load(from: defaults)
        updates = Updates(defaults: defaults)
        license = License(defaults: defaults)
        input.onFrame = { [weak self] device, touches, time, width, height in
            self?.frame(device: device, touches: touches, time: time, width: width, height: height)
        }
        input.onMouse = { [weak self] type, point in self?.mouse(type: type, point: point) }
    }

    deinit { contactStorage.deallocate() }

    func start() {
        refreshHealth()
        checkUpdates(manual: false)
        license.recheckIfDue()
        hotplug.onChange = { [weak self] in self?.scheduleDeviceRefresh() }
        hotplug.start()
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshHealth(reconnect: true)
                self?.checkUpdates(manual: false)
                self?.license.recheckIfDue()
            }
        }
        displayObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.cancelDrag()
                self?.windowTask?.cancel()
            }
        }
        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        healthTimer = timer
    }

    private func scheduleDeviceRefresh() {
        hotplugWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.refreshHealth(reconnect: true) }
        hotplugWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
    }

    private var lastHealth = 0.0

    private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        for (device, state) in devices where state.lastFrame > 0 && now - state.lastFrame > 0.65 {
            stalledTrackpads.insert(device)
            state.lastFrame = 0
            state.count = 0
            state.recognizer.cancelUntilLift()
        }
        if let slide, devices[slide.device]?.lastFrame == 0 { endSlide() }
        if devices.values.allSatisfy({ $0.count < 3 }) { input.clearScrollSuppression() }
        if observingTouches, !liveTouches.isEmpty, devices.values.allSatisfy({ $0.lastFrame == 0 }) {
            liveTouches = []
        }
        if now - lastHealth > 2 {
            lastHealth = now
            refreshHealth()
            bridgeNeedsReconnect = capturingTrackpad && input.trackpadsNeedReconnect
            checkUpdates(manual: false)
            license.recheckIfDue()
        }
        if capturingTrackpad, recovery.takeAttempt(at: now,
            needsReconnect: bridgeNeedsReconnect || !stalledTrackpads.isEmpty,
            hasActiveTouch: devices.values.contains { $0.lastFrame > 0 }) {
            restartTrackpads()
        }
    }

    func refreshHealth(reconnect: Bool = false) {
        let permission = AXIsProcessTrusted()
        if trusted != permission { trusted = permission }
        let status = SMAppService.mainApp.status
        if loginStatus != status { loginStatus = status }
        configure(reconnect: reconnect)
    }

    private func configure(reconnect: Bool = false) {
        let wantsTrackpad = (preferences.enabled && preferences.usesTrackpad) || observingTouches
        if wantsTrackpad != capturingTrackpad || (reconnect && wantsTrackpad) {
            capturingTrackpad = wantsTrackpad
            recovery.reset(at: ProcessInfo.processInfo.systemUptime)
            restartTrackpads()
        }
        let localGestures = trusted && preferences.enabled && preferences.gestures
        input.configureScrollFilter(enabled: localGestures)
        input.configureKeyboardObservation(enabled: trusted && preferences.enabled && preferences.usesTrackpad)
        if !trusted || !preferences.enabled { windowTask?.cancel() }
        let snapping = trusted && preferences.enabled && preferences.snapping
        if !snapping { cancelDrag() }
        input.configureMouseMonitor(enabled: snapping)
        if filteringAvailable != input.eventTapAvailable { filteringAvailable = input.eventTapAvailable }
        if !preferences.enabled || !preferences.edgesEnabled {
            endSlide()
            level.clear()
        }
    }

    private func restartTrackpads() {
        input.clearScrollSuppression()
        endSlide()
        level.clear()
        let unresolved = devices.values.contains {
            $0.lastFrame > 0 || $0.recognizer.requiresFullLift || $0.designerGate.requiresLift
        }
        devices.removeAll(keepingCapacity: true)
        stalledTrackpads.removeAll(keepingCapacity: true)
        if !liveTouches.isEmpty { liveTouches = [] }
        if capturingTrackpad {
            input.startTrackpads()
        } else {
            input.resetTrackpads()
        }
        restartLiftGate.restarted(hadUnresolvedContacts: unresolved, deviceCount: input.deviceCount)
        bridgeNeedsReconnect = capturingTrackpad && input.trackpadsNeedReconnect
        if deviceCount != input.deviceCount { deviceCount = input.deviceCount }
    }

    func stop() {
        hotplug.stop()
        hotplugWork?.cancel()
        healthTimer?.invalidate()
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver) }
        if let displayObserver { NotificationCenter.default.removeObserver(displayObserver) }
        input.resetTrackpads()
        input.configureScrollFilter(enabled: false)
        input.configureKeyboardObservation(enabled: false)
        input.configureMouseMonitor(enabled: false)
        windowTask?.cancel()
    }

    func requestAccessibility() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        if !AXIsProcessTrustedWithOptions([key: true] as CFDictionary) {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
        refreshHealth()
    }

    func requestInputMonitoring() {
        _ = CGRequestListenEventAccess()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
        refreshHealth()
    }

    func repairTrackpad() {
        refreshHealth(reconnect: true)
        if deviceCount == 0,
           let url = URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings") {
            NSWorkspace.shared.open(url)
        }
    }

    func changeLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch {
            report(error.localizedDescription)
        }
        refreshHealth()
        if loginStatus == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }

    func checkUpdates(manual: Bool) {
        if manual || preferences.autoUpdates { updates.check(manual: manual) }
    }

    func report(_ text: String) {
        if message != text { message = text }
    }

    private func frame(device: UInt, touches: UnsafeBufferPointer<GWContact>, time: Double, width: Double, height: Double) {
        guard !touches.isEmpty || devices[device] != nil || restartLiftGate.isQuarantined else { return }
        let state: DeviceState
        if let existing = devices[device] { state = existing } else {
            state = DeviceState()
            devices[device] = state
        }
        let now = ProcessInfo.processInfo.systemUptime
        stalledTrackpads.remove(device)
        if touches.isEmpty, state.lastFrame > 0, !bridgeNeedsReconnect, stalledTrackpads.isEmpty {
            recovery.reset(at: now)
        }
        state.lastFrame = touches.isEmpty ? 0 : now
        if observingTouches {
            let points = touches.filter { $0.major >= 0 && $0.major < 14 }.map { Point(Double($0.x), Double($0.y)) }
            if liveTouches != points { liveTouches = points }
        }

        let validEmpty = touches.isEmpty && time.isFinite &&
            (1...1000).contains(width) && (1...1000).contains(height)
        let restartAllows = restartLiftGate.allowsFrame(device: device, validEmpty: validEmpty)
        let designerAllows = state.designerGate.allowsFrame(designerVisible: designingGestures, hasContacts: !validEmpty)
        guard restartAllows && designerAllows else {
            state.count = 0
            return
        }

        for index in touches.indices {
            let raw = touches[index]
            (contactStorage + index).initialize(to: Contact(id: raw.id,
                point: Point(Double(raw.x), Double(raw.y)), major: Double(raw.major)))
        }
        defer { contactStorage.deinitialize(count: touches.count) }
        let featuresOn = preferences.enabled && !observingTouches && !designingGestures && !capture.isRunning
        let left = preferences.left
        let right = preferences.right
        let canSlide = featuresOn && preferences.edgesEnabled
        let result = state.recognizer.consume(UnsafeBufferPointer(start: contactStorage, count: touches.count),
            at: time, width: width, height: height,
            leftZone: canSlide && left.action != .off ? left.width : 0,
            rightZone: canSlide && right.action != .off ? right.width : 0,
            typing: !observingTouches && now - input.keyboardTime < 0.13,
            diagonalSwipes: preferences.diagonalSwipes)
        state.count = result.fingerCount
        input.updateScrollSuppression(isActive: featuresOn && preferences.gestures &&
            devices.values.contains { $0.count >= 3 }, at: now)

        for signal in result.signals {
            switch signal {
            case .gesture(let trigger):
                if observingTouches || (featuresOn && preferences.gestures) { gesture(trigger, run: featuresOn) }
            case .edgeStarted(let edge):
                if canSlide { startSlide(edge, device: device) }
            case let .edgeMoved(edge, travel, speed):
                if canSlide { moveSlide(edge, device: device, travel: travel, speed: speed) }
            case .edgeEnded:
                if slide?.device == device { endSlide() }
            }
        }
    }

    private func gesture(_ trigger: Trigger, run: Bool) {
        lastGesture = trigger.label
        guard run, let action = GestureBindingResolution.action(for: trigger, in: preferences.bindings,
                                                                  diagonalSwipes: preferences.diagonalSwipes) else { return }
        if action.targetsWindow {
            guard trusted else { report("Allow Accessibility to move a window."); return }
            guard let pointer = CGEvent(source: nil)?.location, let window = windows.window(at: pointer) else {
                report("Place the pointer over a window."); return
            }
            windowTask?.cancel()
            windowTask = Task { [weak self] in
                guard let self, !Task.isCancelled else { return }
                let outcome = await self.windows.run(action, on: window)
                if !Task.isCancelled { self.reportPlacement(outcome) }
            }
        } else if [.screenshot, .screenshotRegion].contains(action) {
            capture.run(selection: action == .screenshotRegion,
                        destination: preferences.capturesTo, sound: preferences.shutterSound,
                        report: { [weak self] in self?.report($0) })
        } else if !system.run(action) {
            report(trusted ? "This system action is unavailable." : "Allow Accessibility to run system actions.")
        }
    }

    private func startSlide(_ edge: Edge, device: UInt) {
        guard slide == nil, NSEvent.pressedMouseButtons == 0 else { return }
        let action = preferences[edge].action
        let initial = action == .brightness ? system.brightness() : system.volume()
        guard action != .off, let value = initial else {
            report(action == .brightness ? "Built-in brightness control is unavailable." : "The output doesn’t expose volume control.")
            return
        }
        slide = Slide(device: device, action: action, value: value, applied: value)
        level.show(action: action, value: value)
    }

    private func moveSlide(_ edge: Edge, device: UInt, travel: Double, speed: Double) {
        guard var slide, slide.device == device else { return }
        let settings = preferences[edge]
        guard slide.action == settings.action else { endSlide(); return }
        let delta = settings.change(travel: travel, speed: speed)
        slide.value = min(1, max(0, slide.value + delta))
        self.slide = slide
        guard abs(slide.applied - slide.value) >= 0.006 || (delta > 0 && settings.action == .volume) else { return }
        let changed = slide.action == .brightness ? system.setBrightness(slide.value) : system.setVolume(slide.value, unmute: delta > 0)
        guard changed else { endSlide(); return }
        slide.applied = slide.value
        self.slide = slide
        level.show(action: slide.action, value: slide.value)
    }

    private func endSlide() {
        slide = nil
    }

    private func mouse(type: NSEvent.EventType, point: CGPoint) {
        switch type {
        case .leftMouseDown:
            windowTask?.cancel()
            cancelDrag()
            guard let window = windows.window(at: point), let frame = windows.frame(of: window) else { return }
            drag = Drag(window: window, initialFrame: frame, initialPointer: point)
        case .leftMouseDragged:
            guard var drag else { return }
            let now = ProcessInfo.processInfo.systemUptime
            guard now - drag.lastSampleTime >= 0.035 else { return }
            drag.lastSampleTime = now
            self.drag = drag
            if !drag.verified {
                guard let current = windows.frame(of: drag.window),
                      current.size == drag.initialFrame.size, current.origin != drag.initialFrame.origin,
                      hypot(point.x - drag.initialPointer.x, point.y - drag.initialPointer.y) > 6 else { return }
                drag.verified = true
            }
            let placement = windows.dragPlacement(at: point, window: drag.window)
            if placement?.target != drag.placement?.target {
                if let placement { preview.show(placement, accent: .controlAccentColor) }
                else { preview.hide() }
            }
            drag.placement = placement
            self.drag = drag
        case .leftMouseUp:
            let releasedDrag = drag
            cancelDrag()
            guard let releasedDrag, releasedDrag.verified else { return }
            windowTask?.cancel()
            windowTask = Task { [weak self] in
                // Let the window server finish the native drag before resizing.
                try? await Task.sleep(for: .milliseconds(75))
                guard let self, !Task.isCancelled, self.preferences.enabled, self.preferences.snapping else { return }
                guard let destination = self.windows.dragDestination(at: point) else {
                    await self.windows.restoreAfterDrag(releasedDrag.window, from: releasedDrag.initialFrame, at: point)
                    return
                }
                guard let placement = self.windows.placement(destination.action, window: releasedDrag.window,
                                                             on: destination.screen) else { return }
                let outcome = await self.windows.apply(placement)
                guard !Task.isCancelled else { return }
                if outcome != .failed {
                    NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                }
                self.reportPlacement(outcome)
            }
        default: break
        }
    }

    private func reportPlacement(_ outcome: WindowFrameAdjustment.Outcome) {
        switch outcome {
        case .placed: break
        case .aligned: report("Window aligned to the edge at the size the app allows.")
        case .failed: report("This window couldn’t be placed at the requested size.")
        }
    }

    private func cancelDrag() {
        drag = nil
        preview.hide()
    }
}
