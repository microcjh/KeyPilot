import Foundation

public struct RuleMatcher: Sendable {
    public enum Result: Equatable, Sendable {
        case noMatch
        case matched(KeyMapping)
        case ambiguous([UUID])
    }

    public init() {}

    public func match(
        shortcut: Shortcut,
        frontmostApplicationBundleIdentifier: String?,
        mappings: [KeyMapping]
    ) -> KeyMapping? {
        if case .matched(let mapping) = result(
            shortcut: shortcut,
            frontmostApplicationBundleIdentifier: frontmostApplicationBundleIdentifier,
            mappings: mappings
        ) {
            return mapping
        }
        return nil
    }

    public func result(
        shortcut: Shortcut,
        frontmostApplicationBundleIdentifier: String?,
        mappings: [KeyMapping]
    ) -> Result {
        let candidates = mappings.filter { mapping in
            guard mapping.isEnabled, mapping.trigger == shortcut else { return false }
            switch mapping.scope {
            case .global:
                return true
            case .application(let bundleIdentifier):
                return bundleIdentifier == frontmostApplicationBundleIdentifier
            }
        }

        let applicationMatches = candidates.filter {
            if case .application = $0.scope { return true }
            return false
        }
        let preferred = applicationMatches.isEmpty ? candidates : applicationMatches
        switch preferred.count {
        case 0: return .noMatch
        case 1: return .matched(preferred[0])
        default: return .ambiguous(preferred.map(\.id))
        }
    }
}
