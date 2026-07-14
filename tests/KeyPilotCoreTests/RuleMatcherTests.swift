import XCTest
@testable import KeyPilotCore

final class RuleMatcherTests: XCTestCase {
    private let f1 = Shortcut(key: .f1)

    func testApplicationRuleTakesPriorityOverGlobalRule() {
        let global = KeyMapping(name: "Global", trigger: f1, action: .passThrough)
        let app = KeyMapping(
            name: "Editor",
            trigger: f1,
            action: .openURL("https://example.com"),
            scope: .application(bundleIdentifier: "com.example.editor")
        )

        let result = RuleMatcher().match(
            shortcut: f1,
            frontmostApplicationBundleIdentifier: "com.example.editor",
            mappings: [global, app]
        )

        XCTAssertEqual(result, app)
    }

    func testAmbiguousRulesDoNotMatch() {
        let first = KeyMapping(name: "First", trigger: f1, action: .passThrough)
        let second = KeyMapping(name: "Second", trigger: f1, action: .passThrough)

        XCTAssertNil(RuleMatcher().match(
            shortcut: f1,
            frontmostApplicationBundleIdentifier: nil,
            mappings: [first, second]
        ))
    }

    func testDisabledRuleDoesNotMatch() {
        let mapping = KeyMapping(
            name: "Disabled",
            trigger: f1,
            action: .passThrough,
            isEnabled: false
        )

        XCTAssertNil(RuleMatcher().match(
            shortcut: f1,
            frontmostApplicationBundleIdentifier: nil,
            mappings: [mapping]
        ))
    }
}
