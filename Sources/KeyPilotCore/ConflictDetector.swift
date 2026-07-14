import Foundation

public enum ConflictSeverity: Int, Codable, Comparable, Sendable {
    case informational
    case warning
    case blocking

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public enum ConflictKind: Equatable, Sendable {
    case duplicateTrigger(existingMappingID: UUID)
    case shadowsGlobal(existingMappingID: UUID)
    case knownSystemShortcut(String)
}

public struct MappingConflict: Equatable, Sendable {
    public var severity: ConflictSeverity
    public var kind: ConflictKind
    public var message: String

    public init(severity: ConflictSeverity, kind: ConflictKind, message: String) {
        self.severity = severity
        self.kind = kind
        self.message = message
    }
}

public struct KnownSystemShortcut: Equatable, Sendable {
    public var shortcut: Shortcut
    public var name: String

    public init(shortcut: Shortcut, name: String) {
        self.shortcut = shortcut
        self.name = name
    }
}

public struct ConflictDetector: Sendable {
    private let knownSystemShortcuts: [KnownSystemShortcut]

    public init(knownSystemShortcuts: [KnownSystemShortcut] = []) {
        self.knownSystemShortcuts = knownSystemShortcuts
    }

    public func conflicts(for candidate: KeyMapping, among mappings: [KeyMapping]) -> [MappingConflict] {
        guard candidate.isEnabled else { return [] }
        var conflicts: [MappingConflict] = []

        for existing in mappings where existing.id != candidate.id && existing.isEnabled && existing.trigger == candidate.trigger {
            switch (candidate.scope, existing.scope) {
            case (.global, .global):
                conflicts.append(.init(
                    severity: .blocking,
                    kind: .duplicateTrigger(existingMappingID: existing.id),
                    message: "该快捷键已被全局规则“\(existing.name)”使用"
                ))
            case (.application(let candidateBundle), .application(let existingBundle)) where candidateBundle == existingBundle:
                conflicts.append(.init(
                    severity: .blocking,
                    kind: .duplicateTrigger(existingMappingID: existing.id),
                    message: "该应用内快捷键已被规则“\(existing.name)”使用"
                ))
            case (.global, .application), (.application, .global):
                conflicts.append(.init(
                    severity: .informational,
                    kind: .shadowsGlobal(existingMappingID: existing.id),
                    message: "应用级规则生效时会优先于全局规则“\(existing.name)”"
                ))
            default:
                break
            }
        }

        for systemShortcut in knownSystemShortcuts where systemShortcut.shortcut == candidate.trigger {
            conflicts.append(.init(
                severity: .warning,
                kind: .knownSystemShortcut(systemShortcut.name),
                message: "可能与系统快捷键“\(systemShortcut.name)”冲突"
            ))
        }

        return conflicts.sorted { $0.severity > $1.severity }
    }
}

