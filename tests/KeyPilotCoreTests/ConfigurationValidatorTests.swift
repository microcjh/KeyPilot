import XCTest
@testable import KeyPilotCore

final class ConfigurationValidatorTests: XCTestCase {
    func testValidConfigurationPasses() throws {
        let mapping = KeyMapping(
            name: "Website",
            trigger: Shortcut(key: .f1),
            action: .openURL("https://example.com")
        )
        XCTAssertNoThrow(try ConfigurationValidator().validate(.init(mappings: [mapping])))
    }

    func testUnsupportedSchemaIsRejected() {
        XCTAssertThrowsError(try ConfigurationValidator().validate(.init(schemaVersion: 99)))
    }

    func testDuplicateIDsAreRejected() {
        let id = UUID()
        let first = KeyMapping(id: id, name: "First", trigger: .init(key: .f1), action: .passThrough)
        let second = KeyMapping(id: id, name: "Second", trigger: .init(key: .f2), action: .passThrough)

        XCTAssertThrowsError(try ConfigurationValidator().validate(.init(mappings: [first, second])))
    }
}

