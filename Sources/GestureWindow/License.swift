import AppKit
import CryptoKit
import Security

@MainActor
final class License: ObservableObject {
    @Published private(set) var status = ""
    @Published private(set) var checking = false
    private let defaults: UserDefaults
    private var lastAttempt: Date?
    private static let service = "com.laszlo-farkas.gesturewindow.license"

    init(defaults: UserDefaults) { self.defaults = defaults }

    var endpoint: URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "GestureWindowLicenseURL") as? String,
              let url = URL(string: value), url.scheme == "https", url.host != nil else { return nil }
        return url
    }

    func recheckIfDue() {
        guard endpoint != nil, !checking,
              lastAttempt.map({ Date().timeIntervalSince($0) >= 6 * 3600 }) ?? true,
              (defaults.object(forKey: "lastLicenseCheck") as? Date)
                .map({ Date().timeIntervalSince($0) >= 7 * 86_400 }) ?? true,
              let key = storedKey() else { return }
        validate(key)
    }

    func validate(_ value: String) {
        let key = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let endpoint, !checking, !key.isEmpty else { return }
        checking = true
        lastAttempt = Date()
        status = "Checking license…"
        let value = defaults.string(forKey: "installationID") ?? UUID().uuidString
        defaults.set(value, forKey: "installationID")
        let hash = SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
        var request = URLRequest(url: endpoint, timeoutInterval: 12)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(Check(key: key, installation: hash))
        let session = URLSession(configuration: .ephemeral, delegate: NoRedirect(), delegateQueue: nil)
        Task {
            defer { checking = false; session.finishTasksAndInvalidate() }
            do {
                let (data, response) = try await session.data(for: request)
                guard let reply = response as? HTTPURLResponse, (200..<300).contains(reply.statusCode), data.count <= 4096 else {
                    status = "The license server couldn’t verify the key. Local use is available."
                    return
                }
                let result = try JSONDecoder().decode(Validation.self, from: data)
                if result.valid {
                    if storedKey() != key && !storeKey(key) {
                        status = "The key is valid, but Keychain couldn’t save it."
                        return
                    }
                    defaults.set(Date(), forKey: "lastLicenseCheck")
                    status = "License verified."
                } else {
                    status = "The license server did not accept this key."
                }
            } catch {
                status = "The license server is unreachable. Local use is available."
            }
        }
    }

    private func storedKey() -> String? {
        var query = Self.query
        query[kSecReturnData as String] = true
        var data: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &data) == errSecSuccess,
              let bytes = data as? Data else { return nil }
        return String(data: bytes, encoding: .utf8)
    }

    private func storeKey(_ key: String) -> Bool {
        let bytes = Data(key.utf8)
        let status = SecItemUpdate(Self.query as CFDictionary, [kSecValueData: bytes] as CFDictionary)
        if status != errSecItemNotFound { return status == errSecSuccess }
        var item = Self.query
        item[kSecValueData as String] = bytes
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
         kSecAttrAccount as String: "activation"]
    }

    private struct Check: Encodable { let key: String; let installation: String }
    private struct Validation: Decodable { let valid: Bool }
}

private final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
