@preconcurrency import CoreGraphics
import Foundation

public struct ProbeEvent: Sendable, Equatable {
    public let type: String
    public let keyCode: Int64
    public let modifiers: [String]
    public let isRepeat: Bool
    public let isSynthetic: Bool

    public init(eventType: CGEventType, event: CGEvent) {
        type = Self.eventTypeName(eventType)
        keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        modifiers = Self.modifierNames(event.flags)
        isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
        isSynthetic = event.getIntegerValueField(.eventSourceUserData) == MacOSPlatform.syntheticEventMarker
    }

    public var logLine: String {
        let modifierText = modifiers.isEmpty ? "none" : modifiers.joined(separator: "+")
        return "type=\(type) keyCode=\(keyCode) modifiers=\(modifierText) repeat=\(isRepeat) synthetic=\(isSynthetic)"
    }

    private static func eventTypeName(_ type: CGEventType) -> String {
        switch type {
        case .keyDown: return "keyDown"
        case .keyUp: return "keyUp"
        case .flagsChanged: return "flagsChanged"
        case .tapDisabledByTimeout: return "tapDisabledByTimeout"
        case .tapDisabledByUserInput: return "tapDisabledByUserInput"
        default: return "event(\(type.rawValue))"
        }
    }

    private static func modifierNames(_ flags: CGEventFlags) -> [String] {
        var names: [String] = []
        if flags.contains(.maskCommand) { names.append("command") }
        if flags.contains(.maskAlternate) { names.append("option") }
        if flags.contains(.maskControl) { names.append("control") }
        if flags.contains(.maskShift) { names.append("shift") }
        if flags.contains(.maskSecondaryFn) { names.append("function") }
        return names
    }
}

public final class MacOSInputProbe: @unchecked Sendable {
    public typealias EventHandler = @Sendable (ProbeEvent) -> Void

    private let interceptKeyCode: Int64?
    private let remapKeyCode: CGKeyCode?
    private let tapLocation: CGEventTapLocation
    private let eventHandler: EventHandler
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    public init(
        interceptKeyCode: Int64? = nil,
        remapKeyCode: CGKeyCode? = nil,
        useHIDEventTap: Bool = false,
        eventHandler: @escaping EventHandler
    ) {
        self.interceptKeyCode = interceptKeyCode
        self.remapKeyCode = remapKeyCode
        tapLocation = useHIDEventTap ? .cghidEventTap : .cgSessionEventTap
        self.eventHandler = eventHandler
    }

    public func start() throws {
        guard eventTap == nil else { return }

        let mask = Self.mask(for: [.keyDown, .keyUp, .flagsChanged])
        let userInfo = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: tapLocation,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: Self.callback,
            userInfo: userInfo
        ) else {
            throw MacOSInputProbeError.eventTapCreationFailed
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        eventTap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    public func stop() {
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
        }
        runLoopSource = nil
        eventTap = nil
    }

    public static func postKey(keyCode: CGKeyCode, flags: CGEventFlags = []) throws {
        guard
            let down = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true),
            let up = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false)
        else {
            throw MacOSInputProbeError.syntheticEventCreationFailed
        }

        for event in [down, up] {
            event.flags = flags
            event.setIntegerValueField(.eventSourceUserData, value: MacOSPlatform.syntheticEventMarker)
        }
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            eventHandler(ProbeEvent(eventType: type, event: event))
            if let eventTap { CGEvent.tapEnable(tap: eventTap, enable: true) }
            return Unmanaged.passUnretained(event)
        }

        let probeEvent = ProbeEvent(eventType: type, event: event)
        eventHandler(probeEvent)
        if probeEvent.isSynthetic { return Unmanaged.passUnretained(event) }

        if interceptKeyCode == probeEvent.keyCode && (type == .keyDown || type == .keyUp) {
            if type == .keyDown, let remapKeyCode {
                try? Self.postKey(keyCode: remapKeyCode)
            }
            return nil
        }
        return Unmanaged.passUnretained(event)
    }

    private static let callback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else { return Unmanaged.passUnretained(event) }
        let probe = Unmanaged<MacOSInputProbe>.fromOpaque(userInfo).takeUnretainedValue()
        return probe.handle(type: type, event: event)
    }

    private static func mask(for types: [CGEventType]) -> CGEventMask {
        types.reduce(0) { $0 | (CGEventMask(1) << $1.rawValue) }
    }
}

public enum MacOSInputProbeError: LocalizedError {
    case eventTapCreationFailed
    case syntheticEventCreationFailed

    public var errorDescription: String? {
        switch self {
        case .eventTapCreationFailed:
            return "无法创建 CGEventTap。请确认已授予辅助功能权限后重新运行。"
        case .syntheticEventCreationFailed:
            return "无法创建合成键盘事件。"
        }
    }
}
