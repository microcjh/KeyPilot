import AppKit
import KeyPilotCore
import SwiftUI

struct MenuContentView: View {
    @EnvironmentObject private var model: AppModel
    @State private var isEditorPresented = false
    @State private var editingMapping: KeyMapping?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()

            if model.karabinerStatus != .ready {
                backendCard
            } else if model.mappings.isEmpty {
                emptyState
            } else {
                mappingList
            }

            if let error = model.errorMessage {
                errorCard(error)
            }

            Divider()
            footer
        }
        .padding(14)
        .frame(width: 360)
        .sheet(isPresented: $isEditorPresented) {
            MappingEditorView(mapping: editingMapping) {
                isEditorPresented = false
                editingMapping = nil
            }
            .environmentObject(model)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("KeyPilot").font(.headline)
                Text(model.isPaused ? "映射已暂停" : "映射已启用")
                    .font(.caption)
                    .foregroundStyle(model.isPaused ? .orange : .secondary)
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { !model.isPaused },
                set: { model.isPaused = !$0 }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
            .disabled(model.karabinerStatus != .ready)
        }
    }

    private var backendCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("需要 Karabiner 键盘引擎", systemImage: "keyboard.badge.ellipsis")
                .font(.subheadline.weight(.semibold))
            Text(model.karabinerStatus == .notInstalled ? "请先安装 Karabiner-Elements。" : "请打开 Karabiner-Elements 完成首次系统授权。")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("重新检查") { Task { await model.refreshBackend() } }
        }
        .padding(10)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("还没有快捷键映射").font(.subheadline.weight(.semibold))
            Text("可以先添加 F1 → 标准 F1 的 Snipaste 示例。")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("添加 Snipaste 示例") {
                Task { await model.addSnipastePreset() }
            }
            Button("自定义映射…") { presentEditor() }
        }
    }

    private var mappingList: some View {
        VStack(spacing: 6) {
            ForEach(model.mappings) { mapping in
                MappingRow(mapping: mapping) {
                    editingMapping = mapping
                    isEditorPresented = true
                }
                    .environmentObject(model)
            }
            HStack {
                Button("添加映射…") { presentEditor() }
                Button("Snipaste 示例") {
                    Task { await model.addSnipastePreset() }
                }
            }
            .buttonStyle(.link)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func errorCard(_ message: String) -> some View {
        HStack(alignment: .top) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            Text(message).font(.caption).textSelection(.enabled)
            Spacer()
            Button { model.clearError() } label: { Image(systemName: "xmark") }
                .buttonStyle(.plain)
        }
        .padding(8)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }

    private var footer: some View {
        HStack {
            SettingsLink { Label("设置", systemImage: "gearshape") }
            Spacer()
            Button("退出") { NSApplication.shared.terminate(nil) }
        }
        .buttonStyle(.plain)
    }

    private func presentEditor() {
        editingMapping = nil
        isEditorPresented = true
    }
}

private struct MappingRow: View {
    @EnvironmentObject private var model: AppModel
    let mapping: KeyMapping
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(ShortcutFormatter.string(mapping.trigger))
                .font(.system(.body, design: .rounded).weight(.semibold))
                .frame(width: 74, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(mapping.name).lineLimit(1)
                Text(ShortcutFormatter.action(mapping.action))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { mapping.isEnabled },
                set: { enabled in Task { await model.setMappingEnabled(id: mapping.id, enabled: enabled) } }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
            Button {
                onEdit()
            } label: {
                Image(systemName: "pencil")
            }
            .buttonStyle(.plain)
            Button {
                Task { await model.deleteMapping(id: mapping.id) }
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}
