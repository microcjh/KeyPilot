import Foundation
import XCTest
@testable import KeyPilotApplication
@testable import KeyPilotCore

final class JSONConfigurationStoreTests: XCTestCase {
    func testRoundTripAndBackupRecovery() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("config.json")
        let store = JSONConfigurationStore(configurationURL: url)

        let first = KeyMapping(name: "First", trigger: .init(key: .f1), action: .passThrough)
        let second = KeyMapping(name: "Second", trigger: .init(key: .f2), action: .passThrough)
        try await store.saveConfiguration(.init(mappings: [first]))
        try await store.saveConfiguration(.init(mappings: [second]))

        try Data("invalid".utf8).write(to: url)
        let recovered = try await store.loadConfiguration()

        XCTAssertEqual(recovered.mappings, [first])
    }
}

