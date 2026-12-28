import AppSwitcherCore
import Carbon.HIToolbox

/// System-wide hotkeys through Carbon, which needs no Accessibility permission.
@MainActor
final class HotKeyCenter {
    private var refs: [EventHotKeyRef] = []
    private var actions: [UInt32: () -> Void] = [:]
    private let signature: OSType = 0x4150_5357 // "APSW"

    init() {
        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            var id = EventHotKeyID()
            GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard let context else { return noErr }
            let center = Unmanaged<HotKeyCenter>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { center.actions[id.id]?() }
            return noErr
        }, 1, &spec, context, nil)
    }

    /// Returns false if macOS refused the combination.
    func register(keyCode: UInt32, modifiers: [Modifier], action: @escaping () -> Void) -> Bool {
        let flags = modifiers.reduce(0) { flags, modifier in
            switch modifier {
            case .command: flags | cmdKey
            case .option: flags | optionKey
            case .control: flags | controlKey
            case .shift: flags | shiftKey
            }
        }
        let id = UInt32(actions.count + 1)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            keyCode, UInt32(flags), EventHotKeyID(signature: signature, id: id),
            GetApplicationEventTarget(), 0, &ref)
        guard status == noErr, let ref else { return false }
        refs.append(ref)
        actions[id] = action
        return true
    }

    func unregisterAll() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs = []
        actions = [:]
    }
}
