import AppKit
import AppSwitcherCore
import ServiceManagement
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private var model: AppModel!
    private var recorder: KeyRecorder!
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        model = AppModel()
        recorder = KeyRecorder(model: model)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(
            systemSymbolName: "square.on.square", accessibilityDescription: "App Switcher")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        NSApp.mainMenu = makeMainMenu()

        if model.config.shortcuts.isEmpty { openSettings() }
    }

    /// Opening the app again (e.g. from Spotlight) shows Settings, in case the menu icon is hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return false
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        for shortcut in model.config.shortcuts where !shortcut.key.isEmpty {
            var title = "\(shortcut.name)    \(model.config.leaderSymbols) \(shortcut.key)"
            if AppActivator.url(for: shortcut.bundleID) == nil {
                title += "  (not installed)"
            } else if model.failedKeys.contains(shortcut.keyCode) {
                title += "  (shortcut unavailable)"
            }
            let item = menu.addItem(withTitle: title, action: #selector(openApp(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = shortcut.bundleID
        }
        for problem in model.problems {
            menu.addItem(withTitle: problem, action: nil, keyEquivalent: "")
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",").target = self
        let login = menu.addItem(withTitle: "Launch at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        switch SMAppService.mainApp.status {
        case .enabled: login.state = .on
        case .requiresApproval: login.state = .mixed
        default: login.state = .off
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit App Switcher", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func openApp(_ sender: NSMenuItem) {
        if let bundleID = sender.representedObject as? String {
            AppActivator.activate(bundleID: bundleID)
        }
    }

    @objc private func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView(model: model, recorder: recorder)
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "App Switcher Settings"
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settingsWindow = window
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    /// Never leave hotkeys suspended once the user looks elsewhere.
    func windowDidResignKey(_ notification: Notification) {
        recorder.stop()
    }

    func windowWillClose(_ notification: Notification) {
        recorder.stop()
    }

    @objc private func toggleLogin() {
        do {
            switch SMAppService.mainApp.status {
            case .enabled: try SMAppService.mainApp.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default: try SMAppService.mainApp.register()
            }
        } catch {
            NSApp.activate()
            NSAlert(error: error).runModal()
        }
    }

    /// Not shown for a menu bar app, but provides ⌘W and ⌘Q in the settings window.
    private func makeMainMenu() -> NSMenu {
        let submenu = NSMenu()
        submenu.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        submenu.addItem(withTitle: "Quit App Switcher", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let main = NSMenu()
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = submenu
        return main
    }
}
