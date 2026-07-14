import SwiftUI

@main
struct KeyPilotDesktopApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("KeyPilot", id: "main") {
            MainWindowView()
                .environmentObject(model)
                .task { await model.startIfNeeded() }
        }
        .defaultSize(width: 640, height: 480)

        MenuBarExtra("KeyPilot", systemImage: model.isPaused ? "keyboard.badge.ellipsis" : "keyboard") {
            MenuContentView()
                .environmentObject(model)
                .task { await model.startIfNeeded() }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(model)
                .frame(width: 520, height: 360)
        }
    }
}
