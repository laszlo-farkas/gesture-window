import AppKit
import Foundation

enum InstallLocation {
    static func relocateFromDownloadsIfNeeded() -> Bool {
        let applicationURL = Bundle.main.bundleURL.standardizedFileURL
        let appName = applicationURL.lastPathComponent
        guard let downloadsURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first,
              applicationURL.path.hasPrefix(downloadsURL.standardizedFileURL.path + "/"),
              let applicationsURL = FileManager.default.urls(for: .applicationDirectory, in: .localDomainMask).first else {
            return false
        }

        let destination = applicationsURL.appendingPathComponent(appName, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: applicationsURL, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: destination.path) {
                let installedVersion = Bundle(url: destination)?.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
                let runningVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
                if installedVersion.compare(runningVersion, options: .numeric) != .orderedAscending {
                    return launch(destination)
                }
                let replacement = applicationsURL.appendingPathComponent(".Gesture Window.installing.app")
                try? FileManager.default.removeItem(at: replacement)
                try FileManager.default.copyItem(at: applicationURL, to: replacement)
                let backup = applicationsURL.appendingPathComponent(".Gesture Window.previous.app")
                try? FileManager.default.removeItem(at: backup)
                try FileManager.default.moveItem(at: destination, to: backup)
                do {
                    try FileManager.default.moveItem(at: replacement, to: destination)
                    try? FileManager.default.removeItem(at: backup)
                } catch {
                    try? FileManager.default.moveItem(at: backup, to: destination)
                    throw error
                }
            } else {
                try FileManager.default.copyItem(at: applicationURL, to: destination)
            }
            if launch(destination) { return true }
            throw NSError(domain: "GestureWindow.InstallLocation", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "The copied app couldn’t be opened."])
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn’t move Gesture Window to Applications"
            alert.informativeText = "The app will continue from Downloads. Move it to Applications later for reliable updates.\n\n\(error.localizedDescription)"
            alert.addButton(withTitle: "Continue")
            alert.runModal()
            return false
        }
    }

    private static func launch(_ appURL: URL) -> Bool {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: appURL, configuration: configuration)
        return true
    }
}
