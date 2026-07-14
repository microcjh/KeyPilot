@preconcurrency import AppKit

public struct FrontmostApplicationProvider: Sendable {
    public init() {}

    public func bundleIdentifier() async -> String? {
        await MainActor.run {
            NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        }
    }
}

