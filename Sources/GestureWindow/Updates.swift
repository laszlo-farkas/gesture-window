import AppKit
import Foundation

private struct GitHubRelease: Decodable {
    let tagName: String
    let htmlURL: URL
    let assets: [Asset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case htmlURL = "html_url"
        case assets
    }

    struct Asset: Decodable {
        let name: String
        let downloadURL: URL

        enum CodingKeys: String, CodingKey {
            case name
            case downloadURL = "browser_download_url"
        }
    }
}

struct Release {
    let version: String
    let archiveURL: URL
    let checksumURL: URL
    let archiveName: String
}

@MainActor
final class Updates: ObservableObject {
    @Published private(set) var status = ""
    @Published private(set) var release: Release?
    @Published private(set) var checking = false
    @Published private(set) var installing = false
    private var automaticAttempt: (feed: String, date: Date)?
    private let defaults: UserDefaults

    init(defaults: UserDefaults) { self.defaults = defaults }

    func check(manual: Bool) {
        guard !checking, !installing else { return }
        let address = "https://api.github.com/repos/laszlo-farkas/gesture-window/releases/latest"
        guard let url = URL(string: address), url.scheme?.lowercased() == "https", url.host == "api.github.com" else {
            if manual { status = "Couldn’t check for updates." }
            return
        }
        let key = "lastUpdateCheck:\(address)"
        if !manual, let date = defaults.object(forKey: key) as? Date,
           Date().timeIntervalSince(date) < 86_400 { return }
        if !manual, let previous = automaticAttempt, previous.feed == address,
           Date().timeIntervalSince(previous.date) < 3600 { return }
        automaticAttempt = (address, Date())
        checking = true
        release = nil
        status = "Checking for updates…"
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.timeoutIntervalForRequest = 12
        sessionConfig.timeoutIntervalForResource = 18
        sessionConfig.httpAdditionalHeaders = [
            "Accept": "application/vnd.github+json",
            "User-Agent": "Gesture-Window-Updater"
        ]
        let session = URLSession(configuration: sessionConfig)
        Task {
            defer {
                checking = false
                session.finishTasksAndInvalidate()
            }
            do {
                let (data, response) = try await session.data(from: url)
                guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode),
                      response.url?.scheme?.lowercased() == "https", response.url?.host == "api.github.com",
                      data.count <= 65_536 else {
                    status = "The update server returned an invalid response."
                    return
                }
                let githubRelease = try JSONDecoder().decode(GitHubRelease.self, from: data)
                let version = githubRelease.tagName.hasPrefix("v")
                    ? String(githubRelease.tagName.dropFirst())
                    : githubRelease.tagName
                guard version.range(of: #"^\d+\.\d+\.\d+$"#, options: .regularExpression) != nil,
                      githubRelease.htmlURL.scheme == "https", githubRelease.htmlURL.host == "github.com",
                      let archive = githubRelease.assets.first(where: { $0.name == "Gesture-Window-\(version)-Apple-Silicon.zip" }),
                      let checksum = githubRelease.assets.first(where: { $0.name == "\(archive.name).sha256" }),
                      Self.isReleaseURL(archive.downloadURL), Self.isReleaseURL(checksum.downloadURL) else {
                    status = "The update feed has an invalid version or download URL."
                    return
                }
                defaults.set(Date(), forKey: key)
                let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.0"
                if version.compare(current, options: .numeric) == .orderedDescending {
                    release = Release(version: version, archiveURL: archive.downloadURL,
                                      checksumURL: checksum.downloadURL, archiveName: archive.name)
                    status = "Version \(version) is available."
                } else {
                    status = "You’re up to date."
                }
            } catch {
                status = "Couldn’t check for updates. \(error.localizedDescription)"
            }
        }
    }

    func install() {
        guard let release, !installing, !checking else { return }
        installing = true
        status = "Downloading and verifying update…"
        Task {
            do {
                try await UpdateInstaller.install(release)
                status = "Installing update and reopening Gesture Window…"
                NSApp.terminate(nil)
            } catch {
                installing = false
                status = "Update failed. \(error.localizedDescription)"
            }
        }
    }

    private static func isReleaseURL(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "https" &&
            ["github.com", "release-assets.githubusercontent.com"].contains(url.host?.lowercased() ?? "")
    }
}
