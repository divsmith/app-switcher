import AppKit

enum AppActivator {
    static func url(for bundleID: String) -> URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
    }

    /// Focuses the app, launching it or reopening a window as needed.
    @MainActor
    static func activate(bundleID: String) {
        // Already in front with a window: nothing to do. With no window, fall through to reopen one.
        if let front = NSWorkspace.shared.frontmostApplication,
           front.bundleIdentifier == bundleID, hasWindow(front.processIdentifier) {
            return
        }
        guard let url = url(for: bundleID) else {
            NSSound.beep()
            return
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
            if let error {
                NSLog("Could not open %@: %@", bundleID, error.localizedDescription)
                DispatchQueue.main.async { NSSound.beep() }
            }
        }
    }

    private static func hasWindow(_ pid: pid_t) -> Bool {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let windows = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains {
            $0[kCGWindowOwnerPID as String] as? pid_t == pid && $0[kCGWindowLayer as String] as? Int == 0
        }
    }
}
