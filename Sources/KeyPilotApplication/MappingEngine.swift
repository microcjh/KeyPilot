import KeyPilotCore

public actor MappingEngine {
    private let matcher: RuleMatcher
    private var mappings: [KeyMapping] = []
    private var isPaused = false

    public init(matcher: RuleMatcher = RuleMatcher()) {
        self.matcher = matcher
    }

    public func replaceMappings(_ mappings: [KeyMapping]) {
        self.mappings = mappings
    }

    public func setPaused(_ paused: Bool) {
        isPaused = paused
    }

    public func action(
        for shortcut: Shortcut,
        frontmostApplicationBundleIdentifier: String?
    ) -> MappingAction? {
        guard !isPaused else { return nil }
        return matcher.match(
            shortcut: shortcut,
            frontmostApplicationBundleIdentifier: frontmostApplicationBundleIdentifier,
            mappings: mappings
        )?.action
    }
}

