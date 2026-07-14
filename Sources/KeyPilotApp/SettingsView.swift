import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Form {
            Section("运行状态") {
                LabeledContent("Karabiner 后端", value: backendStatusText)
                LabeledContent("映射状态", value: model.isPaused ? "已暂停" : "运行中")
                Button("重新检查") { Task { await model.refreshBackend() } }
            }

            Section("功能键") {
                Text("KeyPilot 通过 Karabiner 在系统亮度处理之前接管实体 F1。无需修改“将 F1、F2 等键用作标准功能键”设置。")
                    .foregroundStyle(.secondary)
                Button("打开键盘设置") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }

            Section("隐私") {
                Text("KeyPilot 不保存普通文本输入；配置默认只存储在本机 Application Support 目录。")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    private var backendStatusText: String {
        switch model.karabinerStatus {
        case .notInstalled: "未安装"
        case .needsInitialSetup: "等待首次设置"
        case .ready: "已就绪"
        }
    }
}
