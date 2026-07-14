import KeyPilotCore

enum ShortcutFormatter {
    static func string(_ shortcut: Shortcut) -> String {
        var value = ""
        if shortcut.modifiers.contains(.control) { value += "⌃" }
        if shortcut.modifiers.contains(.option) { value += "⌥" }
        if shortcut.modifiers.contains(.shift) { value += "⇧" }
        if shortcut.modifiers.contains(.command) { value += "⌘" }
        if shortcut.modifiers.contains(.function) { value += "fn" }
        value += keyName(shortcut.key)
        return value
    }

    static func action(_ action: MappingAction) -> String {
        switch action {
        case .sendShortcut(let shortcut): return "发送 \(string(shortcut))"
        case .openApplication(let identifier): return "打开 \(identifier)"
        case .openURL(let value): return "打开 \(value)"
        case .passThrough: return "保持系统默认"
        }
    }

    private static func keyName(_ key: KeyIdentifier) -> String {
        let raw = key.rawValue
        if raw.hasPrefix("key") { return String(raw.dropFirst(3)).uppercased() }
        if raw.hasPrefix("digit") { return String(raw.dropFirst(5)) }
        switch key {
        case .returnKey: return "↩"
        case .escape: return "Esc"
        case .space: return "Space"
        case .tab: return "⇥"
        case .delete: return "⌫"
        case .arrowUp: return "↑"
        case .arrowDown: return "↓"
        case .arrowLeft: return "←"
        case .arrowRight: return "→"
        default: return raw.uppercased()
        }
    }
}

