import Foundation

public struct KeyMapping: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public var trigger: Shortcut
    public var action: MappingAction
    public var scope: MappingScope
    public var isEnabled: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        trigger: Shortcut,
        action: MappingAction,
        scope: MappingScope = .global,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.trigger = trigger
        self.action = action
        self.scope = scope
        self.isEnabled = isEnabled
    }
}

public struct Shortcut: Codable, Hashable, Sendable {
    public var key: KeyIdentifier
    public var modifiers: ModifierSet

    public init(key: KeyIdentifier, modifiers: ModifierSet = []) {
        self.key = key
        self.modifiers = modifiers
    }
}

public enum KeyIdentifier: String, Codable, Hashable, Sendable {
    case f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12
    case keyA, keyB, keyC, keyD, keyE, keyF, keyG, keyH, keyI, keyJ
    case keyK, keyL, keyM, keyN, keyO, keyP, keyQ, keyR, keyS, keyT
    case keyU, keyV, keyW, keyX, keyY, keyZ
    case digit0, digit1, digit2, digit3, digit4, digit5, digit6, digit7, digit8, digit9
    case escape, returnKey, space, tab, delete
    case arrowUp, arrowDown, arrowLeft, arrowRight
}

public struct ModifierSet: OptionSet, Codable, Hashable, Sendable {
    public let rawValue: UInt8

    public init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    public static let command = ModifierSet(rawValue: 1 << 0)
    public static let option = ModifierSet(rawValue: 1 << 1)
    public static let control = ModifierSet(rawValue: 1 << 2)
    public static let shift = ModifierSet(rawValue: 1 << 3)
    public static let function = ModifierSet(rawValue: 1 << 4)
}

public enum MappingScope: Codable, Equatable, Sendable {
    case global
    case application(bundleIdentifier: String)
}

public enum MappingAction: Codable, Equatable, Sendable {
    case sendShortcut(Shortcut)
    case openApplication(bundleIdentifier: String)
    case openURL(String)
    case passThrough
}

public struct ShortcutEvent: Equatable, Sendable {
    public enum Phase: Equatable, Sendable { case keyDown, keyUp }

    public var shortcut: Shortcut
    public var phase: Phase
    public var isRepeat: Bool

    public init(shortcut: Shortcut, phase: Phase, isRepeat: Bool = false) {
        self.shortcut = shortcut
        self.phase = phase
        self.isRepeat = isRepeat
    }
}
