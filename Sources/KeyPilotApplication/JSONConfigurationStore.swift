import Foundation
import KeyPilotCore

public actor JSONConfigurationStore: MappingRepository {
    public let configurationURL: URL
    public let backupURL: URL

    private let fileManager: FileManager
    private let validator: ConfigurationValidator
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(
        configurationURL: URL = JSONConfigurationStore.defaultConfigurationURL(),
        fileManager: FileManager = .default,
        validator: ConfigurationValidator = ConfigurationValidator()
    ) {
        self.configurationURL = configurationURL
        backupURL = configurationURL.deletingLastPathComponent().appendingPathComponent("config.backup.json")
        self.fileManager = fileManager
        self.validator = validator
        encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        decoder = JSONDecoder()
    }

    public func loadConfiguration() throws -> KeyPilotConfiguration {
        if !fileManager.fileExists(atPath: configurationURL.path),
           !fileManager.fileExists(atPath: backupURL.path) {
            return KeyPilotConfiguration()
        }

        do {
            return try decodeAndValidate(from: configurationURL)
        } catch {
            let primaryError = error.localizedDescription
            do {
                return try decodeAndValidate(from: backupURL)
            } catch {
                throw ConfigurationStoreError.primaryAndBackupInvalid(
                    primary: primaryError,
                    backup: error.localizedDescription
                )
            }
        }
    }

    public func saveConfiguration(_ configuration: KeyPilotConfiguration) throws {
        try validator.validate(configuration)
        let directory = configurationURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

        let data = try encoder.encode(configuration)
        let temporaryURL = directory.appendingPathComponent("config.\(UUID().uuidString).tmp")
        defer { try? fileManager.removeItem(at: temporaryURL) }
        try data.write(to: temporaryURL, options: .atomic)
        _ = try decodeAndValidate(from: temporaryURL)

        if fileManager.fileExists(atPath: configurationURL.path) {
            if fileManager.fileExists(atPath: backupURL.path) {
                try fileManager.removeItem(at: backupURL)
            }
            try fileManager.copyItem(at: configurationURL, to: backupURL)
            _ = try fileManager.replaceItemAt(configurationURL, withItemAt: temporaryURL)
        } else {
            try fileManager.moveItem(at: temporaryURL, to: configurationURL)
        }
    }

    public func load() async throws -> [KeyMapping] {
        try loadConfiguration().mappings
    }

    public func save(_ mappings: [KeyMapping]) async throws {
        var configuration = (try? loadConfiguration()) ?? KeyPilotConfiguration()
        configuration.mappings = mappings
        try saveConfiguration(configuration)
    }

    public static func defaultConfigurationURL() -> URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KeyPilot", isDirectory: true)
            .appendingPathComponent("config.json")
    }

    private func decodeAndValidate(from url: URL) throws -> KeyPilotConfiguration {
        let data = try Data(contentsOf: url)
        let configuration = try decoder.decode(KeyPilotConfiguration.self, from: data)
        try validator.validate(configuration)
        return configuration
    }
}

public enum ConfigurationStoreError: LocalizedError, Sendable {
    case primaryAndBackupInvalid(primary: String, backup: String)

    public var errorDescription: String? {
        switch self {
        case .primaryAndBackupInvalid(let primary, let backup):
            return "主配置和备份均不可用。主配置：\(primary)；备份：\(backup)"
        }
    }
}
