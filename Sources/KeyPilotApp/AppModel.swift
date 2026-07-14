import AppKit
import Foundation
import KeyPilotApplication
import KeyPilotCore
import KeyPilotMacOS

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var mappings: [KeyMapping] = []
    @Published private(set) var permissionGranted = AccessibilityPermission.isTrusted
    @Published private(set) var karabinerStatus: KarabinerBackendStatus = .notInstalled
    @Published private(set) var isStarted = false
    @Published var isPaused = false {
        didSet {
            engine.setPaused(isPaused)
            guard karabinerStatus == .ready else { return }
            let enabled = !isPaused
            Task {
                do { try await karabinerBackend.setEnabled(enabled) }
                catch { errorMessage = error.localizedDescription }
            }
        }
    }
    @Published var errorMessage: String?

    private let store: JSONConfigurationStore
    private let engine: MacOSEventEngine
    private let karabinerBackend: KarabinerBackend
    private lazy var applicationMonitor = FrontmostApplicationMonitor(engine: engine)

    init() {
        store = JSONConfigurationStore()
        engine = MacOSEventEngine()
        karabinerBackend = KarabinerBackend()
    }

    func startIfNeeded() async {
        guard !isStarted else { return }
        isStarted = true
        do {
            var configuration = try await store.loadConfiguration()
            mappings = configuration.mappings
            if migrateLegacySnipastePreset() {
                configuration.mappings = mappings
                try await store.saveConfiguration(configuration)
            }
            isPaused = configuration.settings.startPaused
        } catch {
            errorMessage = error.localizedDescription
        }

        karabinerStatus = await karabinerBackend.status()
        if karabinerStatus == .ready {
            do {
                try await karabinerBackend.synchronize(mappings: mappings)
                try await karabinerBackend.setEnabled(!isPaused)
            } catch {
                errorMessage = error.localizedDescription
                isPaused = true
            }
        } else {
            isPaused = true
        }
    }

    func refreshPermission() {
        permissionGranted = AccessibilityPermission.isTrusted
    }

    func requestPermission() {
        AccessibilityPermission.requestIfNeeded()
        refreshPermission()
    }

    func retryEngine() {
        Task { await refreshBackend() }
    }

    func togglePaused() {
        isPaused.toggle()
    }

    func addSnipastePreset() async {
        let preset = KeyMapping(
            name: "Snipaste 截图",
            trigger: Shortcut(key: .f1),
            action: .sendShortcut(Shortcut(key: .f1, modifiers: [.function]))
        )
        let detector = ConflictDetector(knownSystemShortcuts: MacOSKnownShortcutCatalog.defaults)
        let blocking = detector.conflicts(for: preset, among: mappings).contains { $0.severity == .blocking }
        guard !blocking else {
            errorMessage = "F1 已存在全局映射，请先删除或修改现有规则。"
            return
        }
        mappings.append(preset)
        await persistMappings()
    }

    func conflicts(for candidate: KeyMapping) -> [MappingConflict] {
        ConflictDetector(knownSystemShortcuts: MacOSKnownShortcutCatalog.defaults)
            .conflicts(for: candidate, among: mappings)
    }

    func saveMapping(_ mapping: KeyMapping) async -> Bool {
        errorMessage = nil
        let conflicts = conflicts(for: mapping)
        guard !conflicts.contains(where: { $0.severity == .blocking }) else {
            errorMessage = conflicts.first(where: { $0.severity == .blocking })?.message
            return false
        }
        var updatedMappings = mappings
        if let index = updatedMappings.firstIndex(where: { $0.id == mapping.id }) {
            updatedMappings[index] = mapping
        } else {
            updatedMappings.append(mapping)
        }
        do {
            var configuration = (try? await store.loadConfiguration()) ?? KeyPilotConfiguration()
            configuration.mappings = updatedMappings
            try ConfigurationValidator().validate(configuration)
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
        mappings = updatedMappings
        await persistMappings()
        return errorMessage == nil
    }

    func currentApplicationBundleIdentifier() async -> String? {
        await FrontmostApplicationProvider().bundleIdentifier()
    }

    func refreshBackend() async {
        karabinerStatus = await karabinerBackend.status()
        guard karabinerStatus == .ready else {
            isPaused = true
            return
        }
        do {
            try await karabinerBackend.synchronize(mappings: mappings)
            try await karabinerBackend.setEnabled(!isPaused)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteMapping(id: UUID) async {
        mappings.removeAll { $0.id == id }
        await persistMappings()
    }

    func setMappingEnabled(id: UUID, enabled: Bool) async {
        guard let index = mappings.firstIndex(where: { $0.id == id }) else { return }
        mappings[index].isEnabled = enabled
        await persistMappings()
    }

    func clearError() {
        errorMessage = nil
    }

    private func persistMappings() async {
        do {
            var configuration = (try? await store.loadConfiguration()) ?? KeyPilotConfiguration()
            configuration.mappings = mappings
            configuration.settings.startPaused = isPaused
            try await store.saveConfiguration(configuration)
            if karabinerStatus == .ready {
                try await karabinerBackend.synchronize(mappings: mappings)
                try await karabinerBackend.setEnabled(!isPaused)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func migrateLegacySnipastePreset() -> Bool {
        var changed = false
        for index in mappings.indices where mappings[index].name.lowercased().contains("snipaste") {
            let legacyAction = MappingAction.sendShortcut(Shortcut(key: .keyA, modifiers: [.control, .option]))
            if mappings[index].action == legacyAction || mappings[index].action == .passThrough {
                mappings[index].name = "Snipaste 截图"
                mappings[index].trigger = Shortcut(key: .f1)
                mappings[index].action = .sendShortcut(Shortcut(key: .f1, modifiers: [.function]))
                changed = true
            }
        }
        return changed
    }
}
