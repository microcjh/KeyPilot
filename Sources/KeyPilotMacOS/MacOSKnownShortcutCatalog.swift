import KeyPilotCore

public enum MacOSKnownShortcutCatalog {
    public static let defaults: [KnownSystemShortcut] = [
        .init(shortcut: .init(key: .space, modifiers: [.command]), name: "Spotlight"),
        .init(shortcut: .init(key: .space, modifiers: [.command, .option]), name: "Finder 搜索窗口"),
        .init(shortcut: .init(key: .escape, modifiers: [.command, .option]), name: "强制退出应用"),
        .init(shortcut: .init(key: .digit3, modifiers: [.command, .shift]), name: "截取整个屏幕"),
        .init(shortcut: .init(key: .digit4, modifiers: [.command, .shift]), name: "截取所选区域"),
        .init(shortcut: .init(key: .digit5, modifiers: [.command, .shift]), name: "截图与录屏工具"),
        .init(shortcut: .init(key: .tab, modifiers: [.command]), name: "切换应用"),
    ]
}
