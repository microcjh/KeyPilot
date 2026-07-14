@preconcurrency import CoreGraphics
import KeyPilotCore

public struct MacOSKeyCodeMapper: Sendable {
    public init() {}

    public func keyCode(for key: KeyIdentifier) -> CGKeyCode? {
        Self.keyCodes[key]
    }

    public func keyIdentifier(for keyCode: CGKeyCode) -> KeyIdentifier? {
        Self.identifiers[keyCode]
    }

    public func eventFlags(for modifiers: ModifierSet) -> CGEventFlags {
        var flags: CGEventFlags = []
        if modifiers.contains(.command) { flags.insert(.maskCommand) }
        if modifiers.contains(.option) { flags.insert(.maskAlternate) }
        if modifiers.contains(.control) { flags.insert(.maskControl) }
        if modifiers.contains(.shift) { flags.insert(.maskShift) }
        if modifiers.contains(.function) { flags.insert(.maskSecondaryFn) }
        return flags
    }

    public func modifiers(for flags: CGEventFlags) -> ModifierSet {
        var modifiers: ModifierSet = []
        if flags.contains(.maskCommand) { modifiers.insert(.command) }
        if flags.contains(.maskAlternate) { modifiers.insert(.option) }
        if flags.contains(.maskControl) { modifiers.insert(.control) }
        if flags.contains(.maskShift) { modifiers.insert(.shift) }
        if flags.contains(.maskSecondaryFn) { modifiers.insert(.function) }
        return modifiers
    }

    public func shortcut(keyCode: CGKeyCode, flags: CGEventFlags) -> Shortcut? {
        guard let key = keyIdentifier(for: keyCode) else { return nil }
        var modifiers = modifiers(for: flags)
        if Self.functionKeys.contains(key) {
            modifiers.remove(.function)
        }
        return Shortcut(key: key, modifiers: modifiers)
    }

    private static let keyCodes: [KeyIdentifier: CGKeyCode] = [
        .f1: 122, .f2: 120, .f3: 99, .f4: 118, .f5: 96, .f6: 97,
        .f7: 98, .f8: 100, .f9: 101, .f10: 109, .f11: 103, .f12: 111,
        .keyA: 0, .keyB: 11, .keyC: 8, .keyD: 2, .keyE: 14, .keyF: 3,
        .keyG: 5, .keyH: 4, .keyI: 34, .keyJ: 38, .keyK: 40, .keyL: 37,
        .keyM: 46, .keyN: 45, .keyO: 31, .keyP: 35, .keyQ: 12, .keyR: 15,
        .keyS: 1, .keyT: 17, .keyU: 32, .keyV: 9, .keyW: 13, .keyX: 7,
        .keyY: 16, .keyZ: 6,
        .digit0: 29, .digit1: 18, .digit2: 19, .digit3: 20, .digit4: 21,
        .digit5: 23, .digit6: 22, .digit7: 26, .digit8: 28, .digit9: 25,
        .escape: 53, .returnKey: 36, .space: 49, .tab: 48, .delete: 51,
        .arrowUp: 126, .arrowDown: 125, .arrowLeft: 123, .arrowRight: 124,
    ]

    private static let identifiers = Dictionary(uniqueKeysWithValues: keyCodes.map { ($0.value, $0.key) })
    private static let functionKeys: Set<KeyIdentifier> = [
        .f1, .f2, .f3, .f4, .f5, .f6, .f7, .f8, .f9, .f10, .f11, .f12,
    ]
}
