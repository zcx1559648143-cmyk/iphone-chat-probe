import Foundation

// Shared only by the containing app and its own keyboard extension.
struct ProbeSnapshot: Codable {
    var session: UUID
    var updated: Date
    var running: Bool
    var frameCount: Int
    var changeCount: Int
    var text: String

    var usable: Bool {
        let age = Date().timeIntervalSince(updated)
        return running && age >= -2 && age < 8 && !text.isEmpty
    }
}

enum ProbeStore {
    static var fileURL: URL? {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "ProbeAppGroup") as? String,
              !group.isEmpty else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent("current-screen.json")
    }

    static func write(_ snapshot: ProbeSnapshot) throws {
        guard let url = fileURL else {
            throw NSError(domain: "Probe", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "共享容器不可用：请检查 App Groups 签名权限"
            ])
        }
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    static func read() -> ProbeSnapshot? {
        guard let url = fileURL,
              let data = try? Data(contentsOf: url), data.count < 65536 else { return nil }
        return try? JSONDecoder().decode(ProbeSnapshot.self, from: data)
    }

    static func redact(_ text: String) -> String {
        let patterns = [
            #"\b(?:sk|sess)-[A-Za-z0-9_\-]{8,}\b"#,
            #"(?i)\bBearer\s+[A-Za-z0-9_.\-]{8,}"#
        ]
        return patterns.reduce(String(text.prefix(4000))) { value, pattern in
            value.replacingOccurrences(of: pattern, with: "[密钥已过滤]", options: .regularExpression)
        }
    }
}
