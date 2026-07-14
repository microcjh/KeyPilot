import CoreGraphics
import XCTest
@testable import KeyPilotCore
@testable import KeyPilotMacOS

final class MacOSKeyCodeMapperTests: XCTestCase {
    func testFunctionKeyNormalizationDropsHardwareFunctionFlag() {
        let shortcut = MacOSKeyCodeMapper().shortcut(keyCode: 122, flags: [.maskSecondaryFn])
        XCTAssertEqual(shortcut, Shortcut(key: .f1))
    }

    func testLetterKeepsCommandModifier() {
        let shortcut = MacOSKeyCodeMapper().shortcut(keyCode: 0, flags: [.maskCommand])
        XCTAssertEqual(shortcut, Shortcut(key: .keyA, modifiers: [.command]))
    }
}

