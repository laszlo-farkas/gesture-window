import AppKit
import GestureCore
import ServiceManagement
import SwiftUI

private let accent = Color.accentColor

enum SettingsPage: String, CaseIterable, Identifiable {
    case general = "General"
    case designer = "Gesture Designer"
    case gestures = "Gestures"
    case edges = "Edge Sliders"
    case snapping = "Window Snapping"
    case captures = "Screenshots"
    case tester = "Trackpad Preview"
    case updates = "Updates"
    case support = "Support"

    var id: Self { self }
    var symbol: String {
        switch self {
        case .general: "switch.2"
        case .designer: "hand.point.up.left.fill"
        case .gestures: "hand.draw"
        case .edges: "slider.vertical.3"
        case .snapping: "rectangle.split.2x1"
        case .captures: "camera"
        case .tester: "hand.point.up.left"
        case .updates: "arrow.clockwise"
        case .support: "cup.and.saucer"
        }
    }

    var iconColor: Color {
        switch self {
        case .general: .secondary
        case .designer: .blue
        case .gestures: .purple
        case .edges: .teal
        case .snapping: .indigo
        case .captures: .orange
        case .tester: .cyan
        case .updates: .blue
        case .support: .orange
        }
    }
}

@MainActor
final class SettingsNavigation: ObservableObject {
    @Published var page = SettingsPage.general
    @Published var welcome = false
    @Published var visible = false
}

struct SettingsView: View {
    static let windowTitle = "Gesture Window Settings"

    @ObservedObject var controller: Controller
    @ObservedObject var navigation: SettingsNavigation
    @State private var showsSidebar = true

    var body: some View {
        settingsColumns
            .toolbar {
                if #unavailable(macOS 26) {
                    ToolbarItem(placement: .primaryAction) {
                        pauseButton
                    }
                }
            }
            .frame(minWidth: 730, minHeight: 570)
            .background {
                if #available(macOS 26, *) {
                    SettingsBackdrop().ignoresSafeArea()
                }
            }
            .onChange(of: navigation.page, initial: true) { _, _ in syncPreview() }
            .onChange(of: navigation.welcome) { _, _ in syncPreview() }
            .onChange(of: navigation.visible) { _, _ in syncPreview() }
            .sheet(isPresented: $navigation.welcome) {
                WelcomeView(controller: controller) {
                    controller.preferences.welcomed = true
                    navigation.welcome = false
                }
                .interactiveDismissDisabled()
            }
    }

    @ViewBuilder private var settingsColumns: some View {
        if #available(macOS 26, *) {
            // A navigation sidebar adds its own material over the window backdrop.
            HSplitView {
                if showsSidebar {
                    sidebar
                        .padding(.top, 24)
                        .frame(minWidth: 200, idealWidth: 225, maxWidth: 285)
                }
                VStack(spacing: 0) {
                    detailHeader
                    detail
                }
                .frame(minWidth: 445, maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea(edges: .top)
                .background {
                    Color(nsColor: .underPageBackgroundColor)
                        .ignoresSafeArea(edges: .vertical)
                }
            }
        } else {
            NavigationSplitView {
                sidebar.navigationSplitViewColumnWidth(min: 200, ideal: 225, max: 285)
            } detail: {
                detail
            }
            .navigationSplitViewStyle(.balanced)
        }
    }

    @available(macOS 26, *)
    private var detailHeader: some View {
        let toggleLabel = showsSidebar ? "Hide Sidebar" : "Show Sidebar"
        return HStack(spacing: 12) {
            Button {
                showsSidebar.toggle()
            } label: {
                Label(toggleLabel, systemImage: "sidebar.left")
                    .labelStyle(.iconOnly)
            }
            .buttonStyle(.glass)
            .help(toggleLabel)

            Text(Self.windowTitle)
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .gesture(WindowDragGesture())

            pauseButton.buttonStyle(.glass)
        }
        .buttonBorderShape(.capsule)
        .padding(.leading, showsSidebar ? 20 : 88)
        .padding(.trailing, 14)
        .frame(height: 52)
    }

    private var pauseButton: some View {
        let label = controller.preferences.enabled ? "Pause Gesture Window" : "Resume Gesture Window"
        return Button {
            controller.preferences.enabled.toggle()
        } label: {
            Label(label, systemImage: controller.preferences.enabled ? "pause.fill" : "play.fill")
                .labelStyle(.iconOnly)
        }
        .help(label)
    }

    private var sidebar: some View {
        List(selection: Binding<SettingsPage?>(
            get: { navigation.page },
            set: { if let page = $0 { navigation.page = page } }
        )) {
            Section {
                sidebarRow(.general)
            }
            Section {
                sidebarRow(.designer)
                sidebarRow(.gestures)
                sidebarRow(.edges)
                sidebarRow(.snapping)
                sidebarRow(.captures)
            }
            Section {
                sidebarRow(.tester)
                sidebarRow(.updates)
                sidebarRow(.support)
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .accessibilityLabel("Sidebar")
    }

    private func sidebarRow(_ page: SettingsPage) -> some View {
        let selected = navigation.page == page
        return Label {
            Text(page.rawValue)
                .fontWeight(selected ? .medium : .regular)
        } icon: {
            Image(systemName: page.symbol)
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 20, height: 20)
                .foregroundStyle(selected ? Color.primary : page.iconColor)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(selected ? Color.primary.opacity(0.12) : page.iconColor.opacity(0.15))
                )
                .accessibilityHidden(true)
        }
        .padding(.vertical, 2)
        .tag(page)
    }

    private var detail: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(navigation.page.rawValue)
                    .font(.system(.largeTitle, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                pageContent
            }
            .frame(maxWidth: 640, alignment: .leading)
            .padding(.horizontal, 35)
            .padding(.top, 25)
            .padding(.bottom, 28)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !controller.message.isEmpty {
                Text(controller.message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .textSelection(.enabled)
                    .settingsStatusMaterial()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
            }
        }
    }

    @ViewBuilder
    private var pageContent: some View {
        switch navigation.page {
        case .general: general
        case .designer:
            GestureDesignerView(bindings: controller.preferences.bindings,
                                diagonalSwipes: controller.preferences.diagonalSwipes,
                                gesturesEnabled: controller.preferences.enabled && controller.preferences.gestures) { draft in
                let result = draft.applying(to: controller.preferences.bindings,
                                            diagonalSwipes: controller.preferences.diagonalSwipes)
                if case .success(let updated) = result { controller.preferences.bindings = updated }
                return result
            }
        case .gestures: gestures
        case .edges: edges
        case .snapping: snapping
        case .captures: captures
        case .tester: tester
        case .updates: updates
        case .support: support
        }
    }

    private var support: some View {
        settingsGroup("Support Gesture Window") {
            Text("Optional tips help maintain releases, signing, and macOS compatibility.")
                .foregroundStyle(.secondary)
            supportLink("Buy me a coffee ($5)", icon: "cup.and.saucer.fill",
                        url: URL(string: "https://paypal.me/laszlofarkas78/5USD")!, tint: Color(red: 1, green: 0.518, blue: 0.106))
            supportLink("Support this project", icon: "heart.fill",
                        url: URL(string: "https://paypal.me/laszlofarkas78")!, tint: Color(red: 0.831, green: 0.557, blue: 0.153))
        }
    }

    private func supportLink(_ title: String, icon: String, url: URL, tint: Color) -> some View {
        Link(destination: url) {
            Label(title, systemImage: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(tint, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .help("Open PayPal")
    }

    private func syncPreview() {
        controller.designingGestures = navigation.visible && navigation.page == .designer && !navigation.welcome
        controller.observingTouches = navigation.visible && (navigation.page == .tester || navigation.welcome)
    }

    private var general: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsGroup("Startup") {
                Toggle("Launch at login", isOn: Binding(get: { controller.loginStatus == .enabled },
                                                        set: controller.changeLogin))
                    .toggleStyle(.switch)
                if controller.loginStatus == .requiresApproval {
                    Button("Approve in System Settings") { SMAppService.openSystemSettingsLoginItems() }
                }
            }
            settingsGroup("Health check") {
                healthRow("Accessibility", description: controller.trusted ? "Allowed" : "Required for window control and media keys.",
                          icon: "accessibility", ready: controller.trusted, fix: controller.requestAccessibility)
                Divider()
                let verifying = !controller.preferences.enabled || !controller.preferences.usesTrackpad
                healthRow("Trackpad", description: controller.deviceCount > 0 ? "\(controller.deviceCount) connected" :
                            (verifying ? "Open Trackpad Preview to check the connection." : "No supported trackpad detected."),
                          icon: "hand.point.up.left", ready: controller.deviceCount > 0) {
                    if verifying { navigation.page = .tester }
                    controller.repairTrackpad()
                }
                if controller.trusted && controller.preferences.enabled && controller.preferences.gestures && !controller.filteringAvailable {
                    Divider()
                    healthRow("Input Monitoring", description: "Allows filtering of smooth scrolling while a gesture is active.",
                              icon: "cursorarrow.motionlines", ready: false, fix: controller.requestInputMonitoring)
                }
            }
            settingsGroup("About Gesture Window") {
                HStack(spacing: 12) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 40, height: 40)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Gesture Window").fontWeight(.semibold)
                        Text(versionLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Copyright © 2025–2026 Laszlo Farkas. Source code: BSD-3-Clause (see repository LICENSE).")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            Button("Show Welcome") {
                controller.preferences.welcomed = false
                navigation.welcome = true
            }
        }
    }

    private var versionLabel: String {
        let shortVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        if let build { return "Version \(shortVersion) (\(build))" }
        return "Version \(shortVersion)"
    }

    private var gestures: some View {
        VStack(alignment: .leading, spacing: 18) {
            Toggle("Enable gestures", isOn: $controller.preferences.gestures).toggleStyle(.switch)
            Toggle("Enable diagonal swipes", isOn: $controller.preferences.diagonalSwipes)
                .toggleStyle(.switch)
                .disabled(!controller.preferences.gestures)
            Text("Diagonal swipes place a window in a screen quarter by default. Window actions apply to the window under the pointer.")
                .font(.callout).foregroundStyle(.secondary)
            ForEach(3...5, id: \.self) { fingers in
                settingsGroup("\(fingers) fingers") {
                    ForEach(controller.preferences.bindings.indices.filter {
                        controller.preferences.bindings[$0].trigger.fingers == fingers
                    }, id: \.self) { index in
                        ruleRow(index)
                            .disabled(controller.preferences.bindings[index].trigger.direction?.isDiagonal == true
                                      && !controller.preferences.diagonalSwipes)
                    }
                }
            }
            Button("Restore Default Gestures") { controller.preferences.bindings = BindingRule.defaults }
        }
    }

    private func ruleRow(_ index: Int) -> some View {
        let rule = $controller.preferences.bindings[index]
        return HStack(spacing: 12) {
            Toggle(isOn: rule.enabled) {
                Text(rule.wrappedValue.trigger.label)
            }
            .toggleStyle(.checkbox)
            Spacer()
            Picker(selection: Binding(get: { rule.wrappedValue.action }, set: { action in
                rule.wrappedValue.action = action
                if action == .none { rule.wrappedValue.enabled = false }
                else { rule.wrappedValue.enabled = true }
            })) {
                ForEach(GestureCore.Action.allCases) { action in
                    Text(action.title).tag(action)
                }
            } label: {
                Text("Action for \(rule.wrappedValue.trigger.label)")
            }
            .labelsHidden()
            .frame(width: 184)
        }
        .padding(.vertical, 1)
    }

    private var edges: some View {
        VStack(alignment: .leading, spacing: 18) {
            Toggle("Enable edge sliders", isOn: $controller.preferences.edgesEnabled).toggleStyle(.switch)
            Text("Start with one finger on the edge and slide vertically. Brightness controls the built-in display.")
                .font(.callout).foregroundStyle(.secondary)
            edgeSection(.left)
            edgeSection(.right)
        }
    }

    private func edgeSection(_ edge: GestureCore.Edge) -> some View {
        let settings = Binding(get: { controller.preferences[edge] }, set: { controller.preferences[edge] = $0 })
        return settingsGroup(edge == .left ? "Left edge" : "Right edge") {
            Picker("Controls", selection: settings.action) {
                ForEach(EdgeAction.allCases) { action in
                    Label(action.rawValue.capitalized, systemImage: action.symbol).tag(action)
                }
            }
            .pickerStyle(.segmented)
            .tint(.accentColor)
            slider("Zone width", value: settings.width, range: 0.05...0.15, step: 0.01,
                   label: "\(Int((settings.wrappedValue.width * 100).rounded()))%")
            slider("Sensitivity", value: settings.sensitivity, range: 0.25...2, step: 0.05,
                   label: settings.wrappedValue.sensitivity.formatted(.number.precision(.fractionLength(2))))
            slider("Acceleration", value: settings.acceleration, range: 0...3, step: 0.1,
                   label: settings.wrappedValue.acceleration.formatted(.number.precision(.fractionLength(1))))
            Toggle("Invert direction", isOn: settings.inverted)
        }
    }

    private func slider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>,
                        step: Double, label: String) -> some View {
        HStack(spacing: 12) {
            Text(title).frame(width: 94, alignment: .leading)
            Slider(value: value, in: range, step: step).accessibilityLabel(title)
            Text(label).monospacedDigit().foregroundStyle(.secondary)
                .frame(width: 40, alignment: .trailing)
        }
    }

    private var snapping: some View {
        VStack(alignment: .leading, spacing: 18) {
            Toggle("Enable window snapping", isOn: $controller.preferences.snapping).toggleStyle(.switch)
            settingsGroup("Drag a window to place it") {
                Label("Left or right edge places it in that half.", systemImage: "rectangle.split.2x1")
                Label("Top edge maximizes it within the usable screen.", systemImage: "rectangle.inset.filled")
                Label("A corner places it in that quarter.", systemImage: "square.grid.2x2")
                Label("Drag it away to restore its previous size.", systemImage: "arrow.up.left.and.arrow.down.right")
            }
        }
    }

    private var captures: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsGroup("Capture options") {
                Picker("Save to", selection: $controller.preferences.capturesTo) {
                    ForEach(CaptureDestination.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            .tint(.accentColor)
                Toggle("Play shutter sound", isOn: $controller.preferences.shutterSound)
            }
            settingsGroup("Selection controls") {
                Text("Drag a box to capture an area. Press Space to choose a window or Esc to cancel.")
                    .foregroundStyle(.secondary)
                if !CGPreflightScreenCaptureAccess() {
                    Button("Allow Screen Recording") {
                        _ = CGRequestScreenCaptureAccess()
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
            }
        }
    }

    private var tester: some View {
        VStack(alignment: .leading, spacing: 14) {
            TrackpadView(touches: controller.liveTouches,
                         left: zone(.left), right: zone(.right))
            HStack {
                Label(controller.deviceCount > 0 ? "\(controller.deviceCount) trackpad connected" : "Waiting for a trackpad",
                      systemImage: "hand.point.up.left")
                Spacer()
                Text("\(controller.liveTouches.count) contacts").monospacedDigit()
            }
            .font(.callout).foregroundStyle(.secondary)
            Text(controller.lastGesture.isEmpty ? "Try a tap or swipe with three, four or five fingers." : controller.lastGesture)
                .font(.headline)
            Text("This preview shows touch data from trackpads connected to this Mac. Assigned actions are paused here.")
                .font(.callout).foregroundStyle(.secondary)
            Button("Reconnect Trackpad", action: controller.repairTrackpad)
        }
    }

    private func zone(_ edge: GestureCore.Edge) -> Double {
        let settings = controller.preferences[edge]
        return controller.preferences.edgesEnabled && settings.action != .off ? settings.width : 0
    }

    private var updates: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsGroup("Software updates") {
                UpdateControls(controller: controller, updates: controller.updates)
            }
            if controller.license.endpoint != nil {
                settingsGroup("License") { LicenseControls(license: controller.license) }
            }
        }
    }

    private func healthRow(_ title: String, description: String, icon: String, ready: Bool,
                           fix: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.headline).foregroundStyle(accent).frame(width: 23)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).fontWeight(.medium)
                Text(description).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if ready {
                Label("Ready", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Button("Fix", action: fix).accessibilityLabel("Fix \(title)")
            }
        }
        .padding(.vertical, 4)
    }
}

private func settingsGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 8) {
        Text(title).font(.headline).accessibilityAddTraits(.isHeader)
        VStack(alignment: .leading, spacing: 11, content: content)
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(.primary.opacity(0.038), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.primary.opacity(0.055)))
    }
}

private struct SettingsBackdrop: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let tint = Color(nsColor: .windowBackgroundColor)
        if reduceTransparency {
            tint
        } else {
            SidebarBlur().overlay(tint.opacity(0.08))
        }
    }
}

private struct SidebarBlur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let backdrop = NSVisualEffectView()
        backdrop.material = .sidebar
        backdrop.blendingMode = .behindWindow
        backdrop.state = .active
        return backdrop
    }

    func updateNSView(_ backdrop: NSVisualEffectView, context: Context) {}
}

private extension View {
    @ViewBuilder func settingsStatusMaterial() -> some View {
        if #available(macOS 26, *) {
            glassEffect(.regular, in: .rect(cornerRadius: 14))
        } else {
            background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        }
    }
}

private struct UpdateControls: View {
    @ObservedObject var controller: Controller
    @ObservedObject var updates: Updates

    var body: some View {
        Toggle("Check for updates automatically", isOn: $controller.preferences.autoUpdates)
            .toggleStyle(.switch)
        HStack {
            Button("Check Now") { controller.checkUpdates(manual: true) }.disabled(updates.checking || updates.installing)
            if let release = updates.release {
                Button("Install Update \(release.version)") { updates.install() }
                    .disabled(updates.installing || updates.checking)
            }
            Spacer()
            if !updates.status.isEmpty { Text(updates.status).font(.caption).foregroundStyle(.secondary) }
        }
    }
}

private struct LicenseControls: View {
    @ObservedObject var license: License
    @State private var key = ""

    var body: some View {
        HStack {
            SecureField("License key", text: $key)
            Button("Verify") {
                license.validate(key)
                key = ""
            }
            .disabled(license.checking || key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        if !license.status.isEmpty { Text(license.status).font(.caption).foregroundStyle(.secondary) }
    }
}

struct TrackpadView: View {
    var touches: [Point]
    var left = 0.0
    var right = 0.0

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack(alignment: .topLeading) {
                Rectangle().fill(.primary.opacity(0.045))
                if left > 0 { Rectangle().fill(accent.opacity(0.18)).frame(width: size.width * left) }
                if right > 0 {
                    Rectangle().fill(accent.opacity(0.18)).frame(width: size.width * right)
                        .offset(x: size.width * (1 - right))
                }
                ForEach(touches.indices, id: \.self) { index in
                    let point = touches[index]
                    Circle().fill(accent).overlay(Circle().strokeBorder(.white.opacity(0.65), lineWidth: 1.5))
                        .frame(width: 17, height: 17)
                        .position(x: 10 + point.x * (size.width - 20), y: 10 + (1 - point.y) * (size.height - 20))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.16)))
        }
        .aspectRatio(1.70, contentMode: .fit)
        .frame(maxWidth: 445)
        .accessibilityLabel("Trackpad with \(touches.count) contacts")
    }
}

private struct WelcomeView: View {
    @ObservedObject var controller: Controller
    let complete: () -> Void
    @State private var step = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label("Gesture Window", systemImage: "rectangle.dashed")
                .font(.headline).foregroundStyle(accent)
            switch step {
            case 0:
                Text("Allow window control").font(.largeTitle.weight(.semibold))
                Text("Accessibility lets Gesture Window move windows and send media keys.")
                    .foregroundStyle(.secondary)
                if controller.trusted {
                    Label("Accessibility is ready", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                } else {
                    Button("Open Accessibility Settings", action: controller.requestAccessibility)
                }
            case 1:
                Text("Try a three-finger swipe").font(.largeTitle.weight(.semibold))
                TrackpadView(touches: controller.liveTouches)
                    .frame(maxHeight: 172)
                Text(controller.lastGesture.isEmpty ? "Swipe in any direction on your trackpad." : controller.lastGesture)
                    .foregroundStyle(.secondary)
            default:
                Text("Start with your Mac").font(.largeTitle.weight(.semibold))
                Text("Gesture Window can be ready in the menu bar whenever you log in.").foregroundStyle(.secondary)
                Toggle("Launch at login", isOn: Binding(get: { controller.loginStatus == .enabled },
                                                        set: controller.changeLogin))
                    .toggleStyle(.switch)
            }
            Spacer(minLength: 8)
            if !controller.message.isEmpty {
                Text(controller.message).font(.caption).foregroundStyle(.secondary)
            }
            if #available(macOS 26, *) {
                GlassEffectContainer {
                    HStack {
                        Button("Skip Setup", action: complete).buttonStyle(.glass)
                        Spacer()
                        if step > 0 { Button("Back") { step -= 1 }.buttonStyle(.glass) }
                        nextButton.buttonStyle(.glassProminent)
                    }
                }
            } else {
                HStack {
                    Button("Skip Setup", action: complete)
                    Spacer()
                    if step > 0 { Button("Back") { step -= 1 } }
                    nextButton.buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(28)
        .frame(width: 470, height: 338, alignment: .topLeading)
    }

    private var nextButton: some View {
        Button(step == 2 ? "Done" : "Continue") {
            if step == 2 { complete() } else { step += 1 }
        }
        .keyboardShortcut(.defaultAction)
    }
}
