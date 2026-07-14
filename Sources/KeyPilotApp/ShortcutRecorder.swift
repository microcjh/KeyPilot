import AppKit
import KeyPilotCore
import SwiftUI

@MainActor
private final class ShortcutRecorderController: ObservableObject {
    @Published var isRecording = false
    private var monitor: Any?

    func start(onCapture: @escaping (Shortcut) -> Void) {
        stop()
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.isRecording else { return event }
            guard let key = MacKeyNames.identifier(for: event.keyCode) else { return nil }
            let shortcut = Shortcut(key: key, modifiers: MacKeyNames.modifiers(for: event.modifierFlags, key: key))
            onCapture(shortcut)
            self.stop()
            return nil
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        isRecording = false
    }

}

struct ShortcutRecorder: View {
    @Binding var shortcut: Shortcut?
    @StateObject private var controller = ShortcutRecorderController()

    var body: some View {
        HStack {
            Button(controller.isRecording ? "请按快捷键…" : shortcut.map(ShortcutFormatter.string) ?? "录入快捷键") {
                controller.start { shortcut = $0 }
            }
            Menu("选择 F 键") {
                ForEach(functionKeys, id: \.rawValue) { key in
                    Button(key.rawValue.uppercased()) {
                        controller.stop()
                        shortcut = Shortcut(key: key)
                    }
                }
            }
            if shortcut != nil {
                Button {
                    shortcut = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
        }
        .onDisappear { controller.stop() }
    }

    private let functionKeys: [KeyIdentifier] = [
        .f1, .f2, .f3, .f4, .f5, .f6, .f7, .f8, .f9, .f10, .f11, .f12,
    ]
}

private enum MacKeyNames {
    static func identifier(for keyCode: UInt16) -> KeyIdentifier? {
        switch keyCode {
        case 122: .f1; case 120: .f2; case 99: .f3; case 118: .f4
        case 96: .f5; case 97: .f6; case 98: .f7; case 100: .f8
        case 101: .f9; case 109: .f10; case 103: .f11; case 111: .f12
        case 0: .keyA; case 11: .keyB; case 8: .keyC; case 2: .keyD
        case 14: .keyE; case 3: .keyF; case 5: .keyG; case 4: .keyH
        case 34: .keyI; case 38: .keyJ; case 40: .keyK; case 37: .keyL
        case 46: .keyM; case 45: .keyN; case 31: .keyO; case 35: .keyP
        case 12: .keyQ; case 15: .keyR; case 1: .keyS; case 17: .keyT
        case 32: .keyU; case 9: .keyV; case 13: .keyW; case 7: .keyX
        case 16: .keyY; case 6: .keyZ
        case 29: .digit0; case 18: .digit1; case 19: .digit2; case 20: .digit3
        case 21: .digit4; case 23: .digit5; case 22: .digit6; case 26: .digit7
        case 28: .digit8; case 25: .digit9
        case 53: .escape; case 36: .returnKey; case 49: .space; case 48: .tab
        case 51: .delete; case 126: .arrowUp; case 125: .arrowDown
        case 123: .arrowLeft; case 124: .arrowRight
        default: nil
        }
    }

    static func modifiers(for flags: NSEvent.ModifierFlags, key: KeyIdentifier) -> ModifierSet {
        var result: ModifierSet = []
        if flags.contains(.command) { result.insert(.command) }
        if flags.contains(.option) { result.insert(.option) }
        if flags.contains(.control) { result.insert(.control) }
        if flags.contains(.shift) { result.insert(.shift) }
        if flags.contains(.function), !functionKeys.contains(key) { result.insert(.function) }
        return result
    }

    private static let functionKeys: Set<KeyIdentifier> = [
        .f1, .f2, .f3, .f4, .f5, .f6, .f7, .f8, .f9, .f10, .f11, .f12,
    ]
}
