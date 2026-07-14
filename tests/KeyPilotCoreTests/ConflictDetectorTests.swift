import XCTest
@testable import KeyPilotCore

final class ConflictDetectorTests: XCTestCase {
    func testDuplicateGlobalTriggerIsBlocking() {
        let shortcut = Shortcut(key: .f1)
        let existing = KeyMapping(name: "Existing", trigger: shortcut, action: .passThrough)
        let candidate = KeyMapping(name: "Candidate", trigger: shortcut, action: .passThrough)

        let conflicts = ConflictDetector().conflicts(for: candidate, among: [existing])

        XCTAssertEqual(conflicts.count, 1)
        XCTAssertEqual(conflicts.first?.severity, .blocking)
    }

    func testApplicationRuleCanOverrideGlobalRule() {
        let shortcut = Shortcut(key: .f1)
        let global = KeyMapping(name: "Global", trigger: shortcut, action: .passThrough)
        let app = KeyMapping(
            name: "Editor",
            trigger: shortcut,
            action: .passThrough,
            scope: .application(bundleIdentifier: "com.example.editor")
        )

        let conflicts = ConflictDetector().conflicts(for: app, among: [global])

        XCTAssertEqual(conflicts.first?.severity, .informational)
    }

    func testKnownSystemShortcutIsWarning() {
        let shortcut = Shortcut(key: .space, modifiers: [.command])
        let detector = ConflictDetector(knownSystemShortcuts: [
            KnownSystemShortcut(shortcut: shortcut, name: "Spotlight"),
        ])

        let conflicts = detector.conflicts(
            for: KeyMapping(name: "Search", trigger: shortcut, action: .passThrough),
            among: []
        )

        XCTAssertEqual(conflicts.first?.severity, .warning)
    }
}

