import Foundation

public struct KeyPilotConfiguration: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var mappings: [KeyMapping]
    public var settings: Settings

    public init(
        schemaVersion: Int = Self.currentSchemaVersion,
        mappings: [KeyMapping] = [],
        settings: Settings = Settings()
    ) {
        self.schemaVersion = schemaVersion
        self.mappings = mappings
        self.settings = settings
    }

    public struct Settings: Codable, Equatable, Sendable {
        public var launchAtLogin: Bool
        public var startPaused: Bool

        public init(launchAtLogin: Bool = false, startPaused: Bool = false) {
            self.launchAtLogin = launchAtLogin
            self.startPaused = startPaused
        }
    }
}

public enum ConfigurationValidationError: LocalizedError, Equatable {
    case unsupportedSchemaVersion(Int)
    case duplicateMappingID(UUID)
    case emptyMappingName(UUID)
    case invalidBundleIdentifier(UUID)
    case invalidURL(UUID)

    public var errorDescription: String? {
        switch self {
        case .unsupportedSchemaVersion(let version):
            return "不支持配置 schemaVersion \(version)"
        case .duplicateMappingID(let id):
            return "存在重复规则 ID：\(id)"
        case .emptyMappingName(let id):
            return "规则名称不能为空：\(id)"
        case .invalidBundleIdentifier(let id):
            return "规则包含无效的应用标识：\(id)"
        case .invalidURL(let id):
            return "规则包含无效 URL：\(id)"
        }
    }
}

public struct ConfigurationValidator: Sendable {
    public init() {}

    public func validate(_ configuration: KeyPilotConfiguration) throws {
        guard configuration.schemaVersion == KeyPilotConfiguration.currentSchemaVersion else {
            throw ConfigurationValidationError.unsupportedSchemaVersion(configuration.schemaVersion)
        }

        var ids = Set<UUID>()
        for mapping in configuration.mappings {
            guard ids.insert(mapping.id).inserted else {
                throw ConfigurationValidationError.duplicateMappingID(mapping.id)
            }
            guard !mapping.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ConfigurationValidationError.emptyMappingName(mapping.id)
            }
            if case .application(let bundleIdentifier) = mapping.scope,
               bundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                throw ConfigurationValidationError.invalidBundleIdentifier(mapping.id)
            }
            if case .openApplication(let bundleIdentifier) = mapping.action,
               bundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                throw ConfigurationValidationError.invalidBundleIdentifier(mapping.id)
            }
            if case .openURL(let value) = mapping.action,
               !Self.isAllowedURL(value) {
                throw ConfigurationValidationError.invalidURL(mapping.id)
            }
        }
    }

    private static func isAllowedURL(_ value: String) -> Bool {
        guard let components = URLComponents(string: value), let scheme = components.scheme else {
            return false
        }
        return ["https", "http"].contains(scheme.lowercased()) && components.host != nil
    }
}

