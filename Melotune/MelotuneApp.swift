import SwiftUI
import WidgetKit

@main
struct MelotuneApp: App {
    @State private var player = AudioPlayer.shared
    @State private var preferences = Preferences.shared
    @State private var equalizer = EqualizerEngine.shared
    @State private var sleepTimer = SleepTimerManager.shared

    var body: some Scene {
        WindowGroup {
            RootSplitView()
                .environment(player)
                .environment(preferences)
                .environment(equalizer)
                .environment(sleepTimer)
                .preferredColorScheme(resolvedColorScheme)
                .frame(minWidth: 960, minHeight: 640)
                .onAppear {
                    WidgetCenter.shared.reloadAllTimelines()
                }
        }
        .defaultSize(width: 1180, height: 780)
        .windowToolbarStyle(.unified)
        .commands {
            AppCommands(player: player)
        }

        Settings {
            SettingsView()
                .environment(preferences)
                .preferredColorScheme(resolvedColorScheme)
                .frame(width: 540, height: 480)
        }
    }

    private var resolvedColorScheme: ColorScheme? {
        switch preferences.theme {
        case "dark": return .dark
        case "light": return .light
        default: return nil
        }
    }
}
