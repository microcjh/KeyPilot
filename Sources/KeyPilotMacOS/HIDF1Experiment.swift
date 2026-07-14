import Foundation

public struct HIDF1Experiment: Sendable {
    public static let sourceUsage = "0x70000003A" // Keyboard F1
    public static let destinationUsage = "0x700000068" // Keyboard F13

    public static func install() throws -> HIDF1Experiment {
        let current = try runHIDUtil(arguments: ["property", "--get", "UserKeyMapping"])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard current == "(null)" || current == "null" else {
            throw HIDF1ExperimentError.existingMapping(current)
        }

        let mapping = """
        {"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":\(sourceUsage),"HIDKeyboardModifierMappingDst":\(destinationUsage)}]}
        """
        _ = try runHIDUtil(arguments: ["property", "--set", mapping])
        return HIDF1Experiment()
    }

    public func restore() throws {
        _ = try Self.runHIDUtil(arguments: ["property", "--set", "{\"UserKeyMapping\":[]}"])
    }

    public static func currentMapping() throws -> String {
        try runHIDUtil(arguments: ["property", "--get", "UserKeyMapping"])
    }

    private static func runHIDUtil(arguments: [String]) throws -> String {
        let process = Process()
        let stdout = Pipe()
        let stderr = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
        process.arguments = arguments
        process.standardOutput = stdout
        process.standardError = stderr
        try process.run()
        process.waitUntilExit()

        let output = String(decoding: stdout.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        let error = String(decoding: stderr.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        guard process.terminationStatus == 0 else {
            throw HIDF1ExperimentError.commandFailed(error.isEmpty ? output : error)
        }
        return output
    }
}

public enum HIDF1ExperimentError: LocalizedError, Sendable {
    case existingMapping(String)
    case commandFailed(String)

    public var errorDescription: String? {
        switch self {
        case .existingMapping:
            return "检测到已有 UserKeyMapping。为避免覆盖用户设置，实验已取消。"
        case .commandFailed(let message):
            return "hidutil 执行失败：\(message)"
        }
    }
}

