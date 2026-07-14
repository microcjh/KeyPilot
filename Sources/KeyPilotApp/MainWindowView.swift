import AppKit
import KeyPilotCore
import SwiftUI

struct MainWindowView: View {
    @EnvironmentObject private var model: AppModel
    @State private var isEditorPresented = false
    @State private var editingMapping: KeyMapping?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Image(systemName: "keyboard")
                    .font(.system(size: 36))
                    .foregroundStyle(.tint)
                VStack(alignment: .leading) {
                    Text("KeyPilot").font(.largeTitle.bold())
                    Text(model.isPaused ? "快捷键映射已暂停" : "快捷键映射正在运行")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("启用映射", isOn: Binding(
                    get: { !model.isPaused },
                    set: { model.isPaused = !$0 }
                ))
                .toggleStyle(.switch)
                .disabled(model.karabinerStatus != .ready)
            }

            if model.karabinerStatus != .ready {
                GroupBox("需要 Karabiner 键盘引擎") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(backendGuidance)
                        HStack {
                            Button("下载 Karabiner-Elements") {
                                NSWorkspace.shared.open(URL(string: "https://karabiner-elements.pqrs.org/")!)
                            }
                            Button("重新检查") { Task { await model.refreshBackend() } }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            GroupBox("快捷键映射") {
                if model.mappings.isEmpty {
                    ContentUnavailableView(
                        "暂无映射",
                        systemImage: "keyboard.badge.ellipsis",
                        description: Text("创建第一条映射，或从 Snipaste 示例开始。")
                    )
                    .frame(maxWidth: .infinity, minHeight: 150)
                } else {
                    VStack(spacing: 0) {
                        ForEach(model.mappings) { mapping in
                            HStack {
                                Text(ShortcutFormatter.string(mapping.trigger))
                                    .font(.system(.body, design: .rounded).bold())
                                    .frame(width: 100, alignment: .leading)
                                VStack(alignment: .leading) {
                                    Text(mapping.name)
                                    Text(ShortcutFormatter.action(mapping.action))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Toggle("", isOn: Binding(
                                    get: { mapping.isEnabled },
                                    set: { enabled in
                                        Task { await model.setMappingEnabled(id: mapping.id, enabled: enabled) }
                                    }
                                ))
                                .labelsHidden()
                                .toggleStyle(.switch)
                                Button {
                                    editingMapping = mapping
                                    isEditorPresented = true
                                } label: {
                                    Image(systemName: "pencil")
                                }
                                .buttonStyle(.borderless)
                                Button(role: .destructive) {
                                    Task { await model.deleteMapping(id: mapping.id) }
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                            .padding(.vertical, 8)
                            if mapping.id != model.mappings.last?.id { Divider() }
                        }
                    }
                    .padding(.horizontal, 8)
                }
            }

            HStack {
                Button("添加映射…") {
                    editingMapping = nil
                    isEditorPresented = true
                }
                    .keyboardShortcut("n", modifiers: [.command])
                Button("添加 Snipaste 示例") {
                    Task { await model.addSnipastePreset() }
                }
                Spacer()
                Text("关闭窗口后，KeyPilot 仍会在菜单栏运行。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(24)
        .sheet(isPresented: $isEditorPresented) {
            MappingEditorView(mapping: editingMapping) {
                isEditorPresented = false
                editingMapping = nil
            }
                .environmentObject(model)
        }
    }

    private var backendGuidance: String {
        switch model.karabinerStatus {
        case .notInstalled:
            "KeyPilot 需要开源的 Karabiner-Elements 在系统处理亮度键之前接管 F1。安装后无需修改 macOS 功能键设置。"
        case .needsInitialSetup:
            "Karabiner-Elements 已安装，请先打开一次并按系统提示批准后台服务、输入监控和虚拟键盘扩展。"
        case .ready:
            "Karabiner 键盘引擎已就绪。"
        }
    }
}
