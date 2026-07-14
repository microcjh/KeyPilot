import Foundation
import KeyPilotCore

public actor KarabinerBackend {
    public static let managedRulePrefix = "[KeyPilot]"
    public static let enabledVariable = "keypilot_enabled"

    public let cliURL: URL
    public let configurationURL: URL

    public init(
        cliURL: URL = URL(fileURLWithPath: "/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"),
        configurationURL: URL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/karabiner/karabiner.json")
    ) {
        self.cliURL = cliURL
        self.configurationURL = configurationURL
    }

    public func status() -> KarabinerBackendStatus {
        guard FileManager.default.isExecutableFile(atPath: cliURL.path) else { return .notInstalled }
        guard FileManager.default.fileExists(atPath: configurationURL.path) else { return .needsInitialSetup }
        return .ready
    }

    public func synchronize(mappings: [KeyMapping]) throws {
        guard status() == .ready else { throw KarabinerBackendError.notReady }
        let data = try Data(contentsOf: configurationURL)
        guard var root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              var profiles = root["profiles"] as? [[String: Any]],
              let selectedIndex = profiles.firstIndex(where: { ($0["selected"] as? Bool) == true }) ?? profiles.indices.first
        else {
            throw KarabinerBackendError.invalidConfiguration
        }

        var profile = profiles[selectedIndex]
        var complex = profile["complex_modifications"] as? [String: Any] ?? [:]
        var rules = complex["rules"] as? [[String: Any]] ?? []
        rules.removeAll { rule in
            (rule["description"] as? String)?.hasPrefix(Self.managedRulePrefix) == true
        }
        rules.append(contentsOf: mappings.compactMap(Self.makeRule))
        complex["rules"] = rules
        profile["complex_modifications"] = complex
        profiles[selectedIndex] = profile
        root["profiles"] = profiles

        let output = try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        try writeAtomicallyPreservingBackup(output)
    }

    public func setEnabled(_ enabled: Bool) throws {
        guard status() == .ready else { throw KarabinerBackendError.notReady }
        let value = enabled ? 1 : 0
        _ = try runCLI(arguments: ["--set-variables", "{\"\(Self.enabledVariable)\":\(value)}"])
    }

    public func version() throws -> String {
        try runCLI(arguments: ["--version"]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func makeRule(_ mapping: KeyMapping) -> [String: Any]? {
        guard mapping.isEnabled,
              case .global = mapping.scope,
              case .sendShortcut(let target) = mapping.action,
              let sourceKey = keyName(mapping.trigger.key),
              let targetKey = keyName(target.key)
        else { return nil }

        var from: [String: Any] = ["key_code": sourceKey]
        let mandatory = modifierNames(mapping.trigger.modifiers)
        from["modifiers"] = [
            "mandatory": mandatory,
            "optional": ["caps_lock"],
        ]

        var to: [String: Any] = ["key_code": targetKey]
        let targetModifiers = modifierNames(target.modifiers)
        if !targetModifiers.isEmpty { to["modifiers"] = targetModifiers }

        let manipulator: [String: Any] = [
            "type": "basic",
            "from": from,
            "to": [to],
            "conditions": [[
                "type": "variable_if",
                "name": enabledVariable,
                "value": 1,
            ]],
            "description": "Managed mapping \(mapping.id.uuidString)",
        ]
        return [
            "description": "\(managedRulePrefix) \(mapping.id.uuidString) \(mapping.name)",
            "manipulators": [manipulator],
        ]
    }

    private static func keyName(_ key: KeyIdentifier) -> String? {
        switch key {
        case .f1: "f1"; case .f2: "f2"; case .f3: "f3"; case .f4: "f4"
        case .f5: "f5"; case .f6: "f6"; case .f7: "f7"; case .f8: "f8"
        case .f9: "f9"; case .f10: "f10"; case .f11: "f11"; case .f12: "f12"
        case .keyA: "a"; case .keyB: "b"; case .keyC: "c"; case .keyD: "d"
        case .keyE: "e"; case .keyF: "f"; case .keyG: "g"; case .keyH: "h"
        case .keyI: "i"; case .keyJ: "j"; case .keyK: "k"; case .keyL: "l"
        case .keyM: "m"; case .keyN: "n"; case .keyO: "o"; case .keyP: "p"
        case .keyQ: "q"; case .keyR: "r"; case .keyS: "s"; case .keyT: "t"
        case .keyU: "u"; case .keyV: "v"; case .keyW: "w"; case .keyX: "x"
        case .keyY: "y"; case .keyZ: "z"
        case .digit0: "0"; case .digit1: "1"; case .digit2: "2"; case .digit3: "3"
        case .digit4: "4"; case .digit5: "5"; case .digit6: "6"; case .digit7: "7"
        case .digit8: "8"; case .digit9: "9"
        case .escape: "escape"; case .returnKey: "return_or_enter"; case .space: "spacebar"
        case .tab: "tab"; case .delete: "delete_or_backspace"
        case .arrowUp: "up_arrow"; case .arrowDown: "down_arrow"
        case .arrowLeft: "left_arrow"; case .arrowRight: "right_arrow"
        }
    }

    private static func modifierNames(_ modifiers: ModifierSet) -> [String] {
        var names: [String] = []
        if modifiers.contains(.command) { names.append("command") }
        if modifiers.contains(.option) { names.append("option") }
        if modifiers.contains(.control) { names.append("control") }
        if modifiers.contains(.shift) { names.append("shift") }
        if modifiers.contains(.function) { names.append("fn") }
        return names
    }

    private func writeAtomicallyPreservingBackup(_ data: Data) throws {
        let fileManager = FileManager.default
        let directory = configurationURL.deletingLastPathComponent()
        let backup = directory.appendingPathComponent("karabiner.keypilot-backup.json")
        let temporary = directory.appendingPathComponent("karabiner.keypilot-\(UUID().uuidString).tmp")
        defer { try? fileManager.removeItem(at: temporary) }

        try data.write(to: temporary, options: .atomic)
        _ = try JSONSerialization.jsonObject(with: Data(contentsOf: temporary))
        if fileManager.fileExists(atPath: backup.path) { try fileManager.removeItem(at: backup) }
        try fileManager.copyItem(at: configurationURL, to: backup)
        _ = try fileManager.replaceItemAt(configurationURL, withItemAt: temporary)
    }

    private func runCLI(arguments: [String]) throws -> String {
        let process = Process()
        let stdout = Pipe()
        let stderr = Pipe()
        process.executableURL = cliURL
        process.arguments = arguments
        process.standardOutput = stdout
        process.standardError = stderr
        try process.run()
        process.waitUntilExit()
        let output = String(decoding: stdout.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        let error = String(decoding: stderr.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        guard process.terminationStatus == 0 else {
            throw KarabinerBackendError.commandFailed(error.isEmpty ? output : error)
        }
        return output
    }
}

public enum KarabinerBackendStatus: String, Sendable {
    case notInstalled
    case needsInitialSetup
    case ready
}

public enum KarabinerBackendError: LocalizedError, Sendable {
    case notReady
    case invalidConfiguration
    case commandFailed(String)

    public var errorDescription: String? {
        switch self {
        case .notReady: return "Karabiner-Elements 尚未安装或未完成首次设置"
        case .invalidConfiguration: return "无法识别当前 Karabiner 配置结构"
        case .commandFailed(let message): return "Karabiner 命令执行失败：\(message)"
        }
    }
}

