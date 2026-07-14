@preconcurrency import CoreGraphics
import Foundation
import KeyPilotApplication
import KeyPilotCore

public final class MacOSEventEngine: EventSource, @unchecked Sendable {
    private let state = State()
    private let keyCodeMapper: MacOSKeyCodeMapper
    private let actionExecutor: any ActionExecuting
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    public init(
        keyCodeMapper: MacOSKeyCodeMapper = MacOSKeyCodeMapper(),
        actionExecutor: any ActionExecuting = MacOSActionExecutor()
    ) {
        self.keyCodeMapper = keyCodeMapper
        self.actionExecutor = actionExecutor
    }

    public func replaceMappings(_ mappings: [KeyMapping]) {
        state.replaceMappings(mappings)
    }

    public func setPaused(_ paused: Bool) {
        state.setPaused(paused)
        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: !paused)
        }
    }

    public func updateFrontmostApplication(bundleIdentifier: String?) {
        state.updateFrontmostApplication(bundleIdentifier)
    }

    public func start() throws {
        guard eventTap == nil else { return }
        let mask = Self.mask(for: [.keyDown, .keyUp])
        let userInfo = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: Self.callback,
            userInfo: userInfo
        ) else {
            throw MacOSEventEngineError.eventTapCreationFailed
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        eventTap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: !state.isPaused)
    }

    public func stop() {
        state.clearSuppressedKeys()
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
        if let eventTap { CGEvent.tapEnable(tap: eventTap, enable: false) }
        runLoopSource = nil
        eventTap = nil
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let eventTap { CGEvent.tapEnable(tap: eventTap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        if event.getIntegerValueField(.eventSourceUserData) == MacOSPlatform.syntheticEventMarker {
            return Unmanaged.passUnretained(event)
        }

        let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        if type == .keyUp, state.consumeSuppressedKey(keyCode) {
            return nil
        }
        guard type == .keyDown,
              let shortcut = keyCodeMapper.shortcut(keyCode: keyCode, flags: event.flags),
              let action = state.action(for: shortcut)
        else {
            return Unmanaged.passUnretained(event)
        }

        if case .passThrough = action {
            return Unmanaged.passUnretained(event)
        }
        state.markSuppressed(keyCode)
        let executor = actionExecutor
        Task { try? await executor.execute(action) }
        return nil
    }

    private static let callback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else { return Unmanaged.passUnretained(event) }
        let engine = Unmanaged<MacOSEventEngine>.fromOpaque(userInfo).takeUnretainedValue()
        return engine.handle(type: type, event: event)
    }

    private static func mask(for types: [CGEventType]) -> CGEventMask {
        types.reduce(0) { $0 | (CGEventMask(1) << $1.rawValue) }
    }
}

private final class State: @unchecked Sendable {
    private let lock = NSLock()
    private let matcher = RuleMatcher()
    private var mappings: [KeyMapping] = []
    private var frontmostApplicationBundleIdentifier: String?
    private var paused = false
    private var suppressedKeys = Set<CGKeyCode>()

    var isPaused: Bool {
        lock.withLock { paused }
    }

    func replaceMappings(_ value: [KeyMapping]) {
        lock.withLock { mappings = value }
    }

    func setPaused(_ value: Bool) {
        lock.withLock {
            paused = value
            if value { suppressedKeys.removeAll() }
        }
    }

    func updateFrontmostApplication(_ value: String?) {
        lock.withLock { frontmostApplicationBundleIdentifier = value }
    }

    func action(for shortcut: Shortcut) -> MappingAction? {
        lock.withLock {
            guard !paused else { return nil }
            return matcher.match(
                shortcut: shortcut,
                frontmostApplicationBundleIdentifier: frontmostApplicationBundleIdentifier,
                mappings: mappings
            )?.action
        }
    }

    func markSuppressed(_ keyCode: CGKeyCode) {
        lock.withLock { _ = suppressedKeys.insert(keyCode) }
    }

    func consumeSuppressedKey(_ keyCode: CGKeyCode) -> Bool {
        lock.withLock { suppressedKeys.remove(keyCode) != nil }
    }

    func clearSuppressedKeys() {
        lock.withLock { suppressedKeys.removeAll() }
    }
}

public enum MacOSEventEngineError: LocalizedError, Sendable {
    case eventTapCreationFailed

    public var errorDescription: String? {
        "无法创建正式键盘事件监听器，请确认辅助功能权限"
    }
}
