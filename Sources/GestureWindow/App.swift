import AppKit
import SwiftUI

@main
struct GestureWindowApp {
    @MainActor
    static func main() {
        if !CommandLine.arguments.contains("--diagnostics"),
           InstallLocation.relocateFromDownloadsIfNeeded() {
            return
        }
        if CommandLine.arguments.contains("--diagnostics") {
            let controller = Controller(defaults: UserDefaults(suiteName: "com.laszlo-farkas.gesturewindow.diagnostics") ?? .standard)
            controller.refreshHealth(reconnect: true)
            print("Trackpads registered: \(controller.deviceCount)")
            print("Trackpad connection needs retry: \(controller.bridgeNeedsReconnect)")
            print("Accessibility granted: \(controller.trusted)")
            print("Event tap available: \(controller.filteringAvailable)")
            controller.stop()
            return
        }
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.setActivationPolicy(.accessory)
        application.run()
    }
}

@MainActor
private final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private let controller = Controller()
    private let navigation = SettingsNavigation()
    private var statusItem: NSStatusItem!
    private var settings: NSWindow?
    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "rectangle.dashed", accessibilityDescription: "Gesture Window")
        statusItem.button?.toolTip = "Gesture Window"

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        controller.start()

        if !controller.preferences.welcomed {
            showSettings()
            navigation.welcome = true
        }
    }

    func applicationWillTerminate(_ notification: Notification) { controller.stop() }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let toggleTitle = controller.preferences.enabled ? "Pause Gesture Window" : "Resume Gesture Window"
        add(menu, toggleTitle, #selector(toggleFeatures))
        menu.addItem(.separator())
        add(menu, "Settings…", #selector(openSettings), key: ",")
        add(menu, "Trackpad Preview", #selector(openPreview))
        add(menu, "Check for Updates…", #selector(checkUpdates))
        add(menu, "Support…", #selector(openSupport))
        menu.addItem(.separator())
        add(menu, "Quit Gesture Window", #selector(quit), key: "q")
    }

    private func add(_ menu: NSMenu, _ title: String, _ selector: Selector, key: String = "") {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
    }

    @objc private func toggleFeatures() { controller.preferences.enabled.toggle() }
    @objc private func openSettings() { showSettings() }
    @objc private func openPreview() { showSettings(page: .tester) }
    @objc private func openSupport() { showSettings(page: .support) }
    @objc private func checkUpdates() {
        showSettings(page: .updates)
        controller.checkUpdates(manual: true)
    }
    @objc private func quit() { NSApplication.shared.terminate(nil) }

    private func showSettings(page: SettingsPage? = nil) {
        if let page { navigation.page = page }
        if settings == nil {
            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 810, height: 640),
                                  styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                                  backing: .buffered, defer: false)
            window.title = SettingsView.windowTitle
            window.toolbarStyle = .unified
            window.isReleasedWhenClosed = false
            window.minSize = CGSize(width: 730, height: 600)
            if #available(macOS 26, *) {
                window.isOpaque = false
                window.backgroundColor = .clear
                window.titlebarAppearsTransparent = true
                window.titleVisibility = .hidden
            }
            window.contentView = NSHostingView(rootView: SettingsView(controller: controller, navigation: navigation))
            window.delegate = self
            window.center()
            window.setFrameAutosaveName("GestureWindowSettings")
            settings = window
        }
        navigation.visible = true
        NSApplication.shared.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        navigation.visible = false
        navigation.welcome = false
        controller.observingTouches = false
    }

    func applicationDidResignActive(_ notification: Notification) { navigation.visible = false }
    func applicationDidBecomeActive(_ notification: Notification) {
        navigation.visible = settings?.isVisible == true && settings?.isMiniaturized == false
    }
    func windowDidMiniaturize(_ notification: Notification) { navigation.visible = false }
    func windowDidDeminiaturize(_ notification: Notification) { navigation.visible = NSApplication.shared.isActive }
}
