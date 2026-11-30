import AppKit
import ApplicationServices
import GestureCore

struct Placement {
    let window: AXUIElement
    let original: CGRect
    let target: CGRect
    let action: Action
}

@MainActor
final class WindowManager {
    private let systemWide = AXUIElementCreateSystemWide()
    private var history: [(window: AXUIElement, original: CGRect, snapped: CGRect)] = []

    init() {
        AXUIElementSetMessagingTimeout(systemWide, 0.15)
    }

    static func attribute(_ name: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }

    func window(at point: CGPoint) -> AXUIElement? {
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(systemWide, Float(point.x), Float(point.y), &hit) == .success,
              let hit else { return nil }
        if (Self.attribute(kAXRoleAttribute, of: hit) as? String) == kAXWindowRole { return hit }
        return Self.element(kAXWindowAttribute, of: hit)
    }

    private static func element(_ name: String, of element: AXUIElement) -> AXUIElement? {
        guard let value = attribute(name, of: element), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    func frame(of element: AXUIElement) -> CGRect? {
        guard let position = Self.attribute(kAXPositionAttribute, of: element),
              let size = Self.attribute(kAXSizeAttribute, of: element),
              CFGetTypeID(position) == AXValueGetTypeID(), CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
        var origin = CGPoint.zero
        var extent = CGSize.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(size as! AXValue, .cgSize, &extent),
              extent.width > 0, extent.height > 0 else { return nil }
        return CGRect(origin: origin, size: extent)
    }

    static func appKitRect(_ rect: CGRect) -> CGRect {
        let top = NSScreen.screens.first?.frame.maxY ?? 0
        return CGRect(x: rect.minX, y: top - rect.maxY, width: rect.width, height: rect.height)
    }

    private func display(containing frame: CGRect) -> NSScreen? {
        let appKitFrame = Self.appKitRect(frame)
        let overlap: (NSScreen) -> CGFloat = { screen in
            let intersection = screen.frame.intersection(appKitFrame)
            return intersection.isNull ? 0 : intersection.width * intersection.height
        }
        return NSScreen.screens.max { overlap($0) < overlap($1) }
    }

    func placement(_ action: Action, window: AXUIElement, on display: NSScreen? = nil) -> Placement? {
        guard action.hasPlacement, let frame = frame(of: window),
              let screen = display ?? self.display(containing: frame),
              (Self.attribute("AXFullScreen", of: window) as? Bool) != true else { return nil }
        var movable = DarwinBoolean(false)
        var resizable = DarwinBoolean(false)
        AXUIElementIsAttributeSettable(window, kAXPositionAttribute as CFString, &movable)
        AXUIElementIsAttributeSettable(window, kAXSizeAttribute as CFString, &resizable)
        guard movable.boolValue, resizable.boolValue else { return nil }
        let available = Self.appKitRect(screen.visibleFrame).integral
        let halfWidth = floor(available.width / 2)
        let halfHeight = floor(available.height / 2)
        let rightX = available.minX + halfWidth
        let bottomY = available.minY + halfHeight
        let rightWidth = available.width - halfWidth
        let bottomHeight = available.height - halfHeight
        let target: CGRect
        switch action {
        case .leftHalf: target = CGRect(x: available.minX, y: available.minY, width: halfWidth, height: available.height)
        case .rightHalf: target = CGRect(x: rightX, y: available.minY, width: rightWidth, height: available.height)
        case .topLeft: target = CGRect(x: available.minX, y: available.minY, width: halfWidth, height: halfHeight)
        case .topRight: target = CGRect(x: rightX, y: available.minY, width: rightWidth, height: halfHeight)
        case .bottomLeft: target = CGRect(x: available.minX, y: bottomY, width: halfWidth, height: bottomHeight)
        case .bottomRight: target = CGRect(x: rightX, y: bottomY, width: rightWidth, height: bottomHeight)
        case .maximize: target = available
        case .restore:
            guard let saved = history.last(where: { CFEqual($0.window, window) }) else { return nil }
            target = saved.original
        default: return nil
        }
        return Placement(window: window, original: frame, target: target.integral, action: action)
    }

    func apply(_ placement: Placement) async -> WindowFrameAdjustment.Outcome {
        let window = placement.window
        let original = placement.original
        let edge: Edge?
        switch placement.action {
        case .leftHalf, .topLeft, .bottomLeft: edge = .left
        case .rightHalf, .topRight, .bottomRight: edge = .right
        default: edge = nil
        }
        let outcome = await WindowFrameAdjustment.apply(target: placement.target, startingAt: original,
            edge: edge, alignBottom: placement.action == .bottomLeft || placement.action == .bottomRight,
            read: { self.frame(of: window) },
            move: { self.move(window, to: $0) },
            resize: { self.resize(window, to: $0) },
            settle: { try? await Task.sleep(for: .milliseconds(140)) })
        guard !Task.isCancelled else { return .failed }
        if outcome != .failed, let current = frame(of: window) {
            remember(placement, snapped: current)
        } else if outcome == .failed, edge == nil,
                  let current = frame(of: window), !WindowFrameAdjustment.matches(current, original) {
            move(window, to: original.origin)
            resize(window, to: original.size)
            move(window, to: original.origin)
        }
        return outcome
    }

    private func remember(_ placement: Placement, snapped: CGRect) {
        let index = history.firstIndex { CFEqual($0.window, placement.window) }
        if placement.action == .restore {
            if let index { history.remove(at: index) }
        } else if let index {
            history[index].snapped = snapped
        } else if !WindowFrameAdjustment.matches(placement.original, snapped) {
            history.append((placement.window, placement.original, snapped))
            if history.count > 80 { history.removeFirst() }
        }
    }

    private func move(_ window: AXUIElement, to point: CGPoint) {
        var point = point
        if let position = AXValueCreate(.cgPoint, &point) {
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, position)
        }
    }

    private func resize(_ window: AXUIElement, to extent: CGSize) {
        var extent = extent
        if let size = AXValueCreate(.cgSize, &extent) {
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, size)
        }
    }

    func run(_ action: Action, on window: AXUIElement) async -> WindowFrameAdjustment.Outcome {
        if let placement = placement(action, window: window) { return await apply(placement) }
        switch action {
        case .minimize:
            return AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanTrue) == .success ? .placed : .failed
        case .fullScreen:
            guard let value = Self.attribute("AXFullScreen", of: window) as? Bool else { return .failed }
            return AXUIElementSetAttributeValue(window, "AXFullScreen" as CFString,
                                               value ? kCFBooleanFalse : kCFBooleanTrue) == .success ? .placed : .failed
        default: return .failed
        }
    }

    func restoreAfterDrag(_ window: AXUIElement, from initialFrame: CGRect, at pointer: CGPoint) async {
        guard let saved = history.last(where: { CFEqual($0.window, window) }),
              WindowFrameAdjustment.matches(initialFrame, saved.snapped),
              let current = frame(of: window) else { return }
        let relativeX = min(1, max(0, (pointer.x - current.minX) / current.width))
        var target = CGRect(origin: CGPoint(x: pointer.x - saved.original.width * relativeX,
                                            y: pointer.y - min(max(8, pointer.y - current.minY), 34)),
                            size: saved.original.size)
        if let screen = display(containing: CGRect(origin: pointer, size: CGSize(width: 1, height: 1))) {
            let available = Self.appKitRect(screen.visibleFrame)
            target.origin.y = max(available.minY, target.minY)
        }
        _ = await apply(Placement(window: window, original: current, target: target, action: .restore))
    }

    func dragPlacement(at point: CGPoint, window: AXUIElement) -> Placement? {
        guard let destination = dragDestination(at: point) else { return nil }
        return placement(destination.action, window: window, on: destination.screen)
    }

    func dragDestination(at point: CGPoint) -> (action: Action, screen: NSScreen)? {
        let location = Self.appKitRect(CGRect(origin: point, size: .zero)).origin
        guard let screen = NSScreen.screens.first(where: { $0.frame.insetBy(dx: -1, dy: -1).contains(location) }) else { return nil }
        let frame = screen.frame
        let work = screen.visibleFrame
        let left = location.x <= frame.minX + 12
        let right = location.x >= frame.maxX - 12
        let top = location.y >= work.maxY - 10
        let nearBottom = location.y <= work.minY + 48
        let action: Action
        switch (left, right, top, nearBottom) {
        case (true, _, true, _): action = .topLeft
        case (_, true, true, _): action = .topRight
        case (true, _, _, true): action = .bottomLeft
        case (_, true, _, true): action = .bottomRight
        case (true, _, _, _): action = .leftHalf
        case (_, true, _, _): action = .rightHalf
        case (_, _, true, _): action = .maximize
        default: return nil
        }
        return (action, screen)
    }
}

@MainActor
final class SnapPreview {
    private var panel: NSPanel?

    func show(_ placement: Placement, accent: NSColor) {
        if panel == nil {
            let view = NSView()
            view.wantsLayer = true
            view.layer?.cornerRadius = 14
            view.layer?.borderWidth = 2
            let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            panel.contentView = view
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.ignoresMouseEvents = true
            panel.hasShadow = false
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            self.panel = panel
        }
        panel?.contentView?.layer?.backgroundColor = accent.withAlphaComponent(0.18).cgColor
        panel?.contentView?.layer?.borderColor = accent.withAlphaComponent(0.82).cgColor
        panel?.setFrame(WindowManager.appKitRect(placement.target).insetBy(dx: 4, dy: 4), display: true)
        panel?.orderFrontRegardless()
    }

    func hide() { panel?.orderOut(nil) }
}
