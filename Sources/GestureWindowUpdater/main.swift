import Foundation
import Darwin

@main
struct GestureWindowUpdater {
    static func main() {
        let arguments = CommandLine.arguments
        guard arguments.count == 9,
              arguments[1] == "--parent-pid",
              arguments[3] == "--target",
              arguments[4].hasPrefix("/"),
              arguments[5] == "--staged",
              arguments[7] == "--cleanup" else {
            exit(2)
        }

        guard let parentPID = pid_t(arguments[2]), parentPID > 1 else { exit(2) }
        let target = URL(fileURLWithPath: arguments[4], isDirectory: true)
        let staged = URL(fileURLWithPath: arguments[6], isDirectory: true)
        let cleanup = URL(fileURLWithPath: arguments[8], isDirectory: true)
        guard target.lastPathComponent == "Gesture Window.app",
              staged.deletingLastPathComponent().standardizedFileURL == target.deletingLastPathComponent().standardizedFileURL,
              staged.lastPathComponent.hasPrefix(".Gesture Window.update-"),
              cleanup.deletingLastPathComponent().standardizedFileURL == FileManager.default.temporaryDirectory.standardizedFileURL,
              cleanup.lastPathComponent.hasPrefix("GestureWindowUpdate-") else { exit(2) }
        let backup = target.deletingLastPathComponent()
            .appendingPathComponent(".Gesture Window.previous-\(UUID().uuidString).app", isDirectory: true)
        let fileManager = FileManager.default

        while kill(parentPID, 0) == 0 { usleep(100_000) }

        do {
            try fileManager.moveItem(at: target, to: backup)
            do {
                try fileManager.moveItem(at: staged, to: target)
            } catch {
                try? fileManager.moveItem(at: backup, to: target)
                throw error
            }
            let open = Process()
            open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            open.arguments = ["-n", target.path]
            open.standardOutput = FileHandle.nullDevice
            open.standardError = FileHandle.nullDevice
            let launched: Bool
            do {
                try open.run()
                open.waitUntilExit()
                launched = open.terminationStatus == 0
            } catch {
                launched = false
            }
            guard launched else {
                try fileManager.moveItem(at: target, to: staged)
                try fileManager.moveItem(at: backup, to: target)
                let reopen = Process()
                reopen.executableURL = URL(fileURLWithPath: "/usr/bin/open")
                reopen.arguments = ["-n", target.path]
                reopen.standardOutput = FileHandle.nullDevice
                reopen.standardError = FileHandle.nullDevice
                try? reopen.run()
                try? fileManager.removeItem(at: staged)
                throw NSError(domain: "GestureWindow.Update", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: "The updated app could not be opened."])
            }
            try? fileManager.removeItem(at: backup)
            try? fileManager.removeItem(at: cleanup)
        } catch {
            fputs("Gesture Window update failed: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}
