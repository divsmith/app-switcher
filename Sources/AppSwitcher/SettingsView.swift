import AppKit
import AppSwitcherCore
import SwiftUI
import UniformTypeIdentifiers

/// Captures the next keypress for a shortcut.
@MainActor
final class KeyRecorder: ObservableObject {
    /// Bundle ID of the app whose key is being recorded.
    @Published private(set) var target: String?
    @Published var message: String?

    private let model: AppModel
    private var monitor: Any?

    init(model: AppModel) {
        self.model = model
    }

    func start(for shortcut: Shortcut) {
        stop()
        target = shortcut.bundleID
        message = "Press a key for \(shortcut.name). Esc cancels."
        model.suspendHotKeys()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
            return nil
        }
    }

    func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        target = nil
        message = nil
        model.registerHotKeys()
    }

    private func handle(_ event: NSEvent) {
        let keyCode = UInt32(event.keyCode)
        guard keyCode != 53, let target else { return stop() } // 53 = Esc
        if let other = model.config.shortcut(usingKeyCode: keyCode), other.bundleID != target {
            message = "That key already opens \(other.name). Press another, or Esc."
            return
        }
        let label = Self.label(for: event)
        stop()
        model.update { config in
            guard let index = config.shortcuts.firstIndex(where: { $0.bundleID == target }) else { return }
            config.shortcuts[index].keyCode = keyCode
            config.shortcuts[index].key = label
        }
    }

    private static func label(for event: NSEvent) -> String {
        let special: [UInt16: String] = [
            36: "Return", 48: "Tab", 49: "Space", 51: "Delete",
            123: "←", 124: "→", 125: "↓", 126: "↑",
            122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
            98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
        ]
        if let name = special[event.keyCode] { return name }
        let characters = event.characters(byApplyingModifiers: []) ?? ""
        return characters.isEmpty ? "Key \(event.keyCode)" : characters.uppercased()
    }
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var recorder: KeyRecorder

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Leader")
                ForEach(Modifier.allCases, id: \.self) { modifier in
                    Toggle("\(modifier.symbol) \(modifier.rawValue.capitalized)", isOn: leaderBinding(modifier))
                }
            }
            List {
                ForEach(model.config.shortcuts, id: \.bundleID) { shortcut in
                    row(shortcut)
                }
            }
            .frame(minHeight: 220)
            ForEach(model.problems + [recorder.message].compactMap { $0 }, id: \.self) {
                Text($0).font(.callout).foregroundStyle(.secondary)
            }
            Button("Add App…", action: addApp)
        }
        .padding()
        .frame(minWidth: 480, minHeight: 340)
    }

    private func row(_ shortcut: Shortcut) -> some View {
        let url = AppActivator.url(for: shortcut.bundleID)
        return HStack {
            if let url {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                    .resizable().frame(width: 24, height: 24)
            }
            Text(shortcut.name)
            if url == nil {
                Text("not installed").foregroundStyle(.red)
            } else if model.failedKeys.contains(shortcut.keyCode) {
                Text("shortcut unavailable").foregroundStyle(.red)
            }
            Spacer()
            Button(keyTitle(shortcut)) { recorder.start(for: shortcut) }
            Button {
                recorder.stop()
                model.update { $0.shortcuts.removeAll { $0.bundleID == shortcut.bundleID } }
            } label: {
                Image(systemName: "trash")
            }
            .accessibilityLabel("Remove \(shortcut.name)")
        }
    }

    private func keyTitle(_ shortcut: Shortcut) -> String {
        if recorder.target == shortcut.bundleID { return "Press a key…" }
        return shortcut.key.isEmpty ? "Set Key" : model.config.leaderSymbols + " " + shortcut.key
    }

    private func leaderBinding(_ modifier: Modifier) -> Binding<Bool> {
        Binding {
            model.config.leader.contains(modifier)
        } set: { on in
            let leader = Modifier.allCases.filter {
                $0 == modifier ? on : model.config.leader.contains($0)
            }
            if Config.isValidLeader(leader) {
                model.update { $0.leader = leader }
            } else {
                recorder.message = "The leader needs ⌘, ⌥ or ⌃."
            }
        }
    }

    private func addApp() {
        recorder.stop()
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        guard panel.runModal() == .OK, let url = panel.url,
              let bundleID = Bundle(url: url)?.bundleIdentifier else { return }
        if let existing = model.config.shortcuts.first(where: { $0.bundleID == bundleID }) {
            recorder.start(for: existing)
            return
        }
        var name = FileManager.default.displayName(atPath: url.path)
        if name.hasSuffix(".app") { name.removeLast(4) }
        // An unused placeholder code until a key is recorded; it is never a real key.
        let used = Set(model.config.shortcuts.map(\.keyCode))
        let placeholder = (UInt32(0x1000)...).first { !used.contains($0) }!
        let shortcut = Shortcut(keyCode: placeholder, key: "", bundleID: bundleID, name: name)
        model.update { $0.shortcuts.append(shortcut) }
        recorder.start(for: shortcut)
    }
}
