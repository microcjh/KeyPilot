@preconcurrency import AppKit

@MainActor
public final class FrontmostApplicationMonitor {
    private weak var engine: MacOSEventEngine?
    private var observer: NSObjectProtocol?

    public init(engine: MacOSEventEngine) {
        self.engine = engine
    }

    public func start() {
        guard observer == nil else { return }
        engine?.updateFrontmostApplication(
            bundleIdentifier: NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        )
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak engine] notification in
            let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            engine?.updateFrontmostApplication(bundleIdentifier: application?.bundleIdentifier)
        }
    }

    public func stop() {
        if let observer {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        observer = nil
    }

    deinit {
        if let observer {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }
}

