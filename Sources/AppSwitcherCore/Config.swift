import Foundation

public enum Modifier: String, Codable, CaseIterable, Sendable {
    case control, option, shift, command

    public var symbol: String {
        switch self {
        case .control: "⌃"
        case .option: "⌥"
        case .shift: "⇧"
        case .command: "⌘"
        }
    }
}

public struct Shortcut: Codable, Equatable, Sendable {
    /// macOS virtual key code (the physical key).
    public var keyCode: UInt32
    /// What the key is called in the UI, e.g. "C".
    public var key: String
    public var bundleID: String
    public var name: String

    public init(keyCode: UInt32, key: String, bundleID: String, name: String) {
        self.keyCode = keyCode
        self.key = key
        self.bundleID = bundleID
        self.name = name
    }
}

public struct Config: Codable, Equatable, Sendable {
    public var leader: [Modifier]
    public var shortcuts: [Shortcut]

    public init(leader: [Modifier] = Modifier.allCases, shortcuts: [Shortcut] = []) {
        self.leader = leader
        self.shortcuts = shortcuts
    }

    public var leaderSymbols: String {
        Modifier.allCases.filter(leader.contains).map(\.symbol).joined()
    }

    /// Shift alone would swallow ordinary typing, so another modifier is required.
    public static func isValidLeader(_ leader: [Modifier]) -> Bool {
        leader.contains { $0 != .shift }
    }

    public func shortcut(usingKeyCode keyCode: UInt32) -> Shortcut? {
        shortcuts.first { $0.keyCode == keyCode }
    }

    /// Repairs a hand-edited config, returning a description of each change.
    public func sanitized() -> (config: Config, problems: [String]) {
        var result = self
        var problems: [String] = []
        if !Self.isValidLeader(leader) {
            result.leader = Modifier.allCases
            problems.append("Leader needs ⌘, ⌥ or ⌃; using Hyper instead.")
        }
        var seen: Set<UInt32> = []
        result.shortcuts = shortcuts.filter { shortcut in
            if seen.insert(shortcut.keyCode).inserted { return true }
            problems.append("Duplicate key \(shortcut.key): ignored \(shortcut.name).")
            return false
        }
        return (result, problems)
    }
}
