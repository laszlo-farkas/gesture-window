import AppKit

@MainActor
final class Capture {
    private var process: Process?
    var isRunning: Bool { process != nil }

    func run(selection: Bool, destination: CaptureDestination, sound: Bool,
             report: @escaping (String) -> Void) {
        guard process == nil else { return }
        guard CGPreflightScreenCaptureAccess() else {
            _ = CGRequestScreenCaptureAccess()
            report("Enable Screen & System Audio Recording to capture screenshots.")
            return
        }

        let changeCount = NSPasteboard.general.changeCount
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        var arguments = selection ? ["-i"] : ["-m"]
        if !sound { arguments.append("-x") }

        let output: URL?
        if destination == .clipboard {
            arguments.append("-c")
            output = nil
        } else {
            let desktop = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
            let date = DateFormatter()
            date.dateFormat = "yyyy-MM-dd HH.mm.ss.SSS"
            let file = desktop.appendingPathComponent("Gesture Window \(date.string(from: Date())).png")
            arguments += ["-t", "png", file.path]
            output = file
        }

        process.arguments = arguments
        let errors = Pipe()
        process.standardError = errors
        process.terminationHandler = { [weak self] process in
            let status = process.terminationStatus
            let details = String(data: errors.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            DispatchQueue.main.async {
                self?.process = nil
                if let details, !details.isEmpty, status != 0 {
                    report(details)
                } else if let output, FileManager.default.fileExists(atPath: output.path) {
                    report("Screenshot saved to Desktop.")
                } else if status == 0, destination == .clipboard,
                          NSPasteboard.general.changeCount != changeCount {
                    report("Screenshot copied to the clipboard.")
                } else if !selection {
                    report("The screenshot could not be captured.")
                }
            }
        }
        do {
            try process.run()
            self.process = process
        } catch {
            report(error.localizedDescription)
        }
    }
}
