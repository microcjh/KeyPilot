import KeyPilotCore
import SwiftUI

struct MappingEditorView: View {
    enum ActionKind: String, CaseIterable, Identifiable {
        case sendShortcut = "发送快捷键"
        case openApplication = "打开应用"
        case openURL = "打开 URL"
        case passThrough = "保持系统默认"
        var id: Self { self }

        static let standardCases: [ActionKind] = [.sendShortcut, .openApplication, .openURL]
    }

    @EnvironmentObject private var model: AppModel
    @State private var id: UUID
    @State private var name: String
    @State private var trigger: Shortcut?
    @State private var actionKind: ActionKind
    @State private var targetShortcut: Shortcut?
    @State private var targetBundleIdentifier: String
    @State private var targetURL: String
    @State private var applicationScoped: Bool
    @State private var scopeBundleIdentifier: String
    @State private var isEnabled: Bool
    @State private var isSaving = false

    let onDismiss: () -> Void

    init(mapping: KeyMapping?, onDismiss: @escaping () -> Void) {
        let actionKind: ActionKind
        var targetShortcut: Shortcut?
        var targetBundleIdentifier = ""
        var targetURL = ""
        switch mapping?.action {
        case .sendShortcut(let shortcut): actionKind = .sendShortcut; targetShortcut = shortcut
        case .openApplication(let identifier): actionKind = .openApplication; targetBundleIdentifier = identifier
        case .openURL(let value): actionKind = .openURL; targetURL = value
        case .passThrough: actionKind = .passThrough
        case nil: actionKind = .sendShortcut
        }
        let applicationScoped: Bool
        let scopeBundleIdentifier: String
        if case .application(let identifier) = mapping?.scope {
            applicationScoped = true
            scopeBundleIdentifier = identifier
        } else {
            applicationScoped = false
            scopeBundleIdentifier = ""
        }

        _id = State(initialValue: mapping?.id ?? UUID())
        _name = State(initialValue: mapping?.name ?? "")
        _trigger = State(initialValue: mapping?.trigger)
        _actionKind = State(initialValue: actionKind)
        _targetShortcut = State(initialValue: targetShortcut)
        _targetBundleIdentifier = State(initialValue: targetBundleIdentifier)
        _targetURL = State(initialValue: targetURL)
        _applicationScoped = State(initialValue: applicationScoped)
        _scopeBundleIdentifier = State(initialValue: scopeBundleIdentifier)
        _isEnabled = State(initialValue: mapping?.isEnabled ?? true)
        self.onDismiss = onDismiss
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("基本信息") {
                    TextField("名称", text: $name)
                    LabeledContent("触发快捷键") { ShortcutRecorder(shortcut: $trigger) }
                    Toggle("启用规则", isOn: $isEnabled)
                }

                Section("目标动作") {
                    Picker("动作", selection: $actionKind) {
                        ForEach(ActionKind.standardCases) { Text($0.rawValue).tag($0) }
                        if actionKind == .passThrough {
                            Text(ActionKind.passThrough.rawValue).tag(ActionKind.passThrough)
                        }
                    }
                    actionEditor
                }

                Section("作用范围") {
                    Toggle("仅在指定应用中生效", isOn: $applicationScoped)
                    if applicationScoped {
                        TextField("应用 Bundle ID，例如 com.apple.Terminal", text: $scopeBundleIdentifier)
                        Button("使用当前前台应用") {
                            Task {
                                if let identifier = await model.currentApplicationBundleIdentifier() {
                                    scopeBundleIdentifier = identifier
                                }
                            }
                        }
                    }
                }

                if let candidate {
                    conflictSection(candidate)
                }
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                Button("取消", action: onDismiss)
                if let validationMessage {
                    Text(validationMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("保存") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!isValid || isSaving || hasBlockingConflict)
            }
            .padding()
        }
        .frame(width: 560, height: 590)
        .onChange(of: trigger) { _, newValue in
            applyDefaults(for: newValue)
        }
    }

    @ViewBuilder
    private var actionEditor: some View {
        switch actionKind {
        case .sendShortcut:
            LabeledContent("目标快捷键") { ShortcutRecorder(shortcut: $targetShortcut) }
        case .openApplication:
            TextField("应用 Bundle ID", text: $targetBundleIdentifier)
        case .openURL:
            TextField("https://example.com", text: $targetURL)
        case .passThrough:
            Text("保留系统或前台应用的原始处理。")
                .foregroundStyle(.secondary)
        }
    }

    private func conflictSection(_ mapping: KeyMapping) -> some View {
        let conflicts = model.conflicts(for: mapping)
        return Section("冲突检查") {
            if conflicts.isEmpty {
                Label("未发现确定冲突", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                ForEach(Array(conflicts.enumerated()), id: \.offset) { _, conflict in
                    Label(conflict.message, systemImage: icon(for: conflict.severity))
                        .foregroundStyle(color(for: conflict.severity))
                }
            }
        }
    }

    private var candidate: KeyMapping? {
        guard let trigger, let action else { return nil }
        return KeyMapping(
            id: id,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            trigger: trigger,
            action: action,
            scope: applicationScoped ? .application(bundleIdentifier: scopeBundleIdentifier) : .global,
            isEnabled: isEnabled
        )
    }

    private var action: MappingAction? {
        switch actionKind {
        case .sendShortcut: return targetShortcut.map(MappingAction.sendShortcut)
        case .openApplication:
            return targetBundleIdentifier.isEmpty ? nil : .openApplication(bundleIdentifier: targetBundleIdentifier)
        case .openURL: return targetURL.isEmpty ? nil : .openURL(targetURL)
        case .passThrough: return .passThrough
        }
    }

    private var isValid: Bool {
        guard candidate != nil, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        return !applicationScoped || !scopeBundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var validationMessage: String? {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "请输入名称" }
        if trigger == nil { return "请选择或录入触发键" }
        if action == nil { return "请设置目标动作" }
        if applicationScoped && scopeBundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "请指定生效应用"
        }
        if hasBlockingConflict { return "存在确定冲突，无法保存" }
        return nil
    }

    private var hasBlockingConflict: Bool {
        guard let candidate else { return false }
        return model.conflicts(for: candidate).contains { $0.severity == .blocking }
    }

    private func save() {
        guard let candidate else { return }
        isSaving = true
        Task {
            if await model.saveMapping(candidate) { onDismiss() }
            isSaving = false
        }
    }

    private func applyDefaults(for shortcut: Shortcut?) {
        guard let shortcut else { return }
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            name = "\(ShortcutFormatter.string(shortcut)) 映射"
        }
        if actionKind == .sendShortcut, targetShortcut == nil, isFunctionKey(shortcut.key) {
            targetShortcut = Shortcut(key: shortcut.key, modifiers: [.function])
        }
    }

    private func isFunctionKey(_ key: KeyIdentifier) -> Bool {
        switch key {
        case .f1, .f2, .f3, .f4, .f5, .f6, .f7, .f8, .f9, .f10, .f11, .f12: true
        default: false
        }
    }

    private func icon(for severity: ConflictSeverity) -> String {
        switch severity {
        case .blocking: "xmark.octagon.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .informational: "info.circle.fill"
        }
    }

    private func color(for severity: ConflictSeverity) -> Color {
        switch severity {
        case .blocking: .red
        case .warning: .orange
        case .informational: .secondary
        }
    }
}
