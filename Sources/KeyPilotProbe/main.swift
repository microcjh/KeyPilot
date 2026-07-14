import CoreGraphics
import Foundation
import KeyPilotMacOS

struct Options {
    var requestPermission = false
    var listen = false
    var useHIDEventTap = false
    var runHIDF1Experiment = false
    var interceptKeyCode: Int64?
    var remapKeyCode: CGKeyCode?
    var synthesizeKeyCode: CGKeyCode?

    init(arguments: [String]) throws {
        var iterator = arguments.dropFirst().makeIterator()
        while let argument = iterator.next() {
            switch argument {
            case "--request-permission":
                requestPermission = true
            case "--listen":
                listen = true
            case "--hid-tap":
                useHIDEventTap = true
                listen = true
            case "--hid-f1-experiment":
                runHIDF1Experiment = true
                listen = true
            case "--intercept-keycode":
                guard let value = iterator.next(), let keyCode = Int64(value) else {
                    throw OptionError.missingValue(argument)
                }
                interceptKeyCode = keyCode
                listen = true
            case "--remap-keycode":
                guard
                    let sourceValue = iterator.next(), let sourceKeyCode = Int64(sourceValue),
                    let targetValue = iterator.next(), let targetKeyCode = UInt16(targetValue)
                else {
                    throw OptionError.missingValue(argument)
                }
                interceptKeyCode = sourceKeyCode
                remapKeyCode = targetKeyCode
                listen = true
            case "--synthesize-keycode":
                guard let value = iterator.next(), let keyCode = UInt16(value) else {
                    throw OptionError.missingValue(argument)
                }
                synthesizeKeyCode = keyCode
                listen = true
            case "--help", "-h":
                printUsage()
                exit(EXIT_SUCCESS)
            default:
                throw OptionError.unknownArgument(argument)
            }
        }
    }
}

enum OptionError: LocalizedError {
    case missingValue(String)
    case unknownArgument(String)

    var errorDescription: String? {
        switch self {
        case .missingValue(let option): return "\(option) 缺少有效的数字键码"
        case .unknownArgument(let argument): return "未知参数：\(argument)"
        }
    }
}

func printUsage() {
    print("""
    KeyPilot M0 input probe

    Usage:
      swift run KeyPilotProbe [options]

    Options:
      --request-permission          请求辅助功能权限
      --listen                      监听并输出脱敏键盘事件，Control-C 退出
      --hid-tap                     在更早的 HID Event Tap 层监听（实验）
      --hid-f1-experiment           临时将 HID F1 映射为 F13，退出时恢复
      --intercept-keycode <code>    拦截指定 macOS 虚拟键码（实验）
      --remap-keycode <from> <to>   拦截源键码并合成目标键码（实验）
      --synthesize-keycode <code>   启动 2 秒后合成指定键码
      --help                        显示帮助

    Examples:
      swift run KeyPilotProbe --request-permission
      swift run KeyPilotProbe --listen
      swift run KeyPilotProbe --listen --synthesize-keycode 0
      swift run KeyPilotProbe --remap-keycode 122 0
      swift run KeyPilotProbe --hid-f1-experiment
    """)
}

do {
    let options = try Options(arguments: CommandLine.arguments)
    print("KeyPilot M0 input probe")
    print("Accessibility permission: \(AccessibilityPermission.isTrusted ? "granted" : "not granted")")
    print("Synthetic event marker: \(MacOSPlatform.syntheticEventMarker)")

    if options.requestPermission && !AccessibilityPermission.isTrusted {
        AccessibilityPermission.requestIfNeeded()
    }

    guard options.listen else {
        printUsage()
        exit(EXIT_SUCCESS)
    }

    let probe = MacOSInputProbe(
        interceptKeyCode: options.interceptKeyCode,
        remapKeyCode: options.remapKeyCode,
        useHIDEventTap: options.useHIDEventTap
    ) { event in
        print(event.logLine)
    }
    try probe.start()
    print("Listening. Output never includes typed characters. Press Control-C to stop.")

    let hidExperiment = options.runHIDF1Experiment ? try HIDF1Experiment.install() : nil
    if hidExperiment != nil {
        print("Temporary HID mapping installed: F1 usage -> F13 usage")
        print("Press the physical F1 key once, observe brightness, then press Control-C to restore.")
    }

    if let keyCode = options.synthesizeKeyCode {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            do {
                try MacOSInputProbe.postKey(keyCode: keyCode)
                print("Synthetic key posted: keyCode=\(keyCode)")
            } catch {
                fputs("Synthetic event failed: \(error.localizedDescription)\n", stderr)
            }
        }
    }
    var interruptSource: DispatchSourceSignal?
    if let hidExperiment {
        signal(SIGINT, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
        source.setEventHandler {
            do {
                try hidExperiment.restore()
                print("Temporary HID mapping restored.")
            } catch {
                fputs("IMPORTANT: HID mapping restore failed: \(error.localizedDescription)\n", stderr)
            }
            probe.stop()
            exit(EXIT_SUCCESS)
        }
        source.resume()
        interruptSource = source
    }
    withExtendedLifetime(interruptSource) {
        RunLoop.current.run()
    }
} catch {
    fputs("Error: \(error.localizedDescription)\n", stderr)
    printUsage()
    exit(EXIT_FAILURE)
}
