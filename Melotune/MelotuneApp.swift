import SwiftUI
import WidgetKit
import AppKit

final class MelotuneAppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillTerminate(_ notification: Notification) {
        AudioPlayer.shared.handleAppWillTerminate()
        // Allow WidgetCenter XPC reload message to dispatch before exit
        RunLoop.current.run(until: Date().addingTimeInterval(0.12))
    }
}

@main
struct MelotuneApp: App {
    @NSApplicationDelegateAdaptor(MelotuneAppDelegate.self) private var appDelegate

    @State private var player = AudioPlayer.shared
    @State private var preferences = Preferences.shared
    @State private var equalizer = EqualizerEngine.shared
    @State private var sleepTimer = SleepTimerManager.shared

    init() {
        #if DEBUG
        // Debug-only: `-autoplayDemo` (or `-autoplayId <songId>`) starts a track so
        // the player, lyrics inspector and widgets can be inspected without tapping.
        let args = ProcessInfo.processInfo.arguments
        var demoId: String?
        if let index = args.firstIndex(of: "-autoplayId"), index + 1 < args.count {
            demoId = args[index + 1]
        } else if args.contains("-autoplayDemo") {
            demoId = "qPSAZiFW"
        }
        if let demoId {
            Task { @MainActor in
                AudioPlayer.shared.setQueue([demoId], startAt: 0)
            }
        }
        #endif
    }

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
