import SwiftUI

/// Keyboard commands and main menu bar shortcuts for macOS Melotune.
public struct AppCommands: Commands {
    @Bindable var player: AudioPlayer

    public init(player: AudioPlayer) {
        self.player = player
    }

    public var body: some Commands {
        CommandMenu("Playback") {
            Button(player.isPlaying ? "Pause" : "Play") {
                player.togglePlayPause()
            }
            .keyboardShortcut(.space, modifiers: [])

            Button("Next Track") {
                player.next()
            }
            .keyboardShortcut(.rightArrow, modifiers: .command)

            Button("Previous Track") {
                player.previous()
            }
            .keyboardShortcut(.leftArrow, modifiers: .command)

            Divider()

            Button("Toggle Shuffle") {
                player.toggleShuffle()
            }
            .keyboardShortcut("s", modifiers: .command)

            Button("Cycle Repeat Mode") {
                player.cycleRepeat()
            }
            .keyboardShortcut("r", modifiers: .command)

            Divider()

            Button("Volume Up") {
                player.volume = min(1.0, player.volume + 0.1)
            }
            .keyboardShortcut(.upArrow, modifiers: .command)

            Button("Volume Down") {
                player.volume = max(0.0, player.volume - 0.1)
            }
            .keyboardShortcut(.downArrow, modifiers: .command)
        }
    }
}
