import Foundation

public struct ConfigStore: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public static var standard: ConfigStore {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return ConfigStore(url: support.appendingPathComponent("App Switcher/config.json"))
    }

    /// Never loses the user's file: an unreadable one is moved aside before defaults are used.
    public func load() -> (config: Config, problems: [String]) {
        guard FileManager.default.fileExists(atPath: url.path) else { return (Config(), []) }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(Config.self, from: data).sanitized()
        } catch {
            let backup = url.deletingLastPathComponent()
                .appendingPathComponent("config.corrupt-\(Int(Date().timeIntervalSince1970)).json")
            do {
                try FileManager.default.moveItem(at: url, to: backup)
                return (Config(), ["Config was unreadable. It was saved as \(backup.lastPathComponent)."])
            } catch {
                return (Config(), ["Config is unreadable and could not be backed up."])
            }
        }
    }

    public func save(_ config: Config) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(config).write(to: url, options: .atomic)
    }
}
