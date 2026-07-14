@preconcurrency import AppKit
@preconcurrency import CoreGraphics
import Foundation
import KeyPilotApplication
import KeyPilotCore

public struct MacOSActionExecutor: ActionExecuting, Sendable {
    private let keyCodeMapper: MacOSKeyCodeMapper

    public init(keyCodeMapper: MacOSKeyCodeMapper = MacOSKeyCodeMapper()) {
        self.keyCodeMapper = keyCodeMapper
    }

    public func execute(_ action: MappingAction) async throws {
        switch action {
        case .sendShortcut(let shortcut):
            try post(shortcut)
        case .openApplication(let bundleIdentifier):
            try await openApplication(bundleIdentifier: bundleIdentifier)
        case .openURL(let value):
            guard let url = URL(string: value) else { throw MacOSActionError.invalidURL(value) }
            let opened = await MainActor.run { NSWorkspace.shared.open(url) }
            if !opened { throw MacOSActionError.openFailed(value) }
        case .passThrough:
            break
        }
    }

    private func post(_ shortcut: Shortcut) throws {
        guard let keyCode = keyCodeMapper.keyCode(for: shortcut.key) else {
            throw MacOSActionError.unsupportedKey(shortcut.key)
        }
        guard
            let down = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true),
            let up = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false)
        else {
            throw MacOSActionError.eventCreationFailed
        }

        let flags = keyCodeMapper.eventFlags(for: shortcut.modifiers)
        for event in [down, up] {
            event.flags = flags
            event.setIntegerValueField(.eventSourceUserData, value: MacOSPlatform.syntheticEventMarker)
        }
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    private func openApplication(bundleIdentifier: String) async throws {
        let applicationURL = await MainActor.run {
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier)
        }
        guard let applicationURL else {
            throw MacOSActionError.applicationNotFound(bundleIdentifier)
        }
        let opened = await MainActor.run { NSWorkspace.shared.open(applicationURL) }
        if !opened { throw MacOSActionError.openFailed(bundleIdentifier) }
    }
}

public enum MacOSActionError: LocalizedError, Sendable {
    case unsupportedKey(KeyIdentifier)
    case eventCreationFailed
    case applicationNotFound(String)
    case invalidURL(String)
    case openFailed(String)

    public var errorDescription: String? {
        switch self {
        case .unsupportedKey(let key): return "macOS 暂不支持按键：\(key.rawValue)"
        case .eventCreationFailed: return "无法创建键盘事件"
        case .applicationNotFound(let identifier): return "找不到应用：\(identifier)"
        case .invalidURL(let value): return "无效 URL：\(value)"
        case .openFailed(let target): return "无法打开：\(target)"
        }
    }
}

