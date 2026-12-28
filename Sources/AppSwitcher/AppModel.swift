import AppSwitcherCore
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var config: Config
    @Published private(set) var problems: [String]
    /// Key codes macOS would not register.
    @Published private(set) var failedKeys: Set<UInt32> = []

    private let store = ConfigStore.standard
    private let hotKeys = HotKeyCenter()

    init() {
        (config, problems) = store.load()
        registerHotKeys()
    }

    func update(_ change: (inout Config) -> Void) {
        var next = config
        change(&next)
        guard next != config else { return }
        config = next
        do {
            try store.save(next)
            problems = []
        } catch {
            problems = ["Could not save: \(error.localizedDescription)"]
        }
        registerHotKeys()
    }

    /// Released while recording a key, so the keypress reaches the settings window.
    func suspendHotKeys() {
        hotKeys.unregisterAll()
    }

    func registerHotKeys() {
        hotKeys.unregisterAll()
        failedKeys = []
        for shortcut in config.shortcuts where !shortcut.key.isEmpty {
            let registered = hotKeys.register(keyCode: shortcut.keyCode, modifiers: config.leader) {
                AppActivator.activate(bundleID: shortcut.bundleID)
            }
            if !registered { failedKeys.insert(shortcut.keyCode) }
        }
    }
}
