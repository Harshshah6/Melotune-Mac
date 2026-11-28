import SwiftUI

/// Expanded Now Playing view for macOS featuring large artwork, lyrics toggle,
/// responsive scrubbing seekbar, speed selection, and audio quality settings.
public struct NowPlayingView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs
    @Environment(\.dismiss) private var dismiss

    @State private var showLyrics = false
    @State private var lyrics: [LrcLine] = []
    @State private var lyricsSynced = false
    @State private var lyricsLoading = false
    @State private var showQueue = false
    @State private var showEqualizer = false
    @State private var showSleepTimer = false

    private let qualities = ["320kbps", "160kbps", "96kbps", "48kbps", "12kbps"]
    private let speeds: [Float] = [0.75, 1.0, 1.25, 1.5, 2.0]

    public init() {}

    public var body: some View {
        VStack(spacing: 24) {
            topBar
            centerDisplay
            controlsBlock
        }
        .padding(32)
        .frame(minWidth: 620, minHeight: 680)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous))
        .sheet(isPresented: $showQueue) { QueueView() }
        .sheet(isPresented: $showEqualizer) { EqualizerView() }
        .sheet(isPresented: $showSleepTimer) { SleepTimerView() }
        .task(id: player.currentTrack?.id) { await loadLyrics() }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.headline)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(showLyrics ? "Lyrics" : "Now Playing")
                .font(.headline)
                .foregroundStyle(.secondary)

            Spacer()

            Menu {
                Picker("Track Quality", selection: qualityBinding) {
                    ForEach(qualities, id: \.self) { Text($0).tag($0) }
                }

                Picker("Playback Speed", selection: speedBinding) {
                    ForEach(speeds, id: \.self) { speed in
                        Text(String(format: "%.2fx", speed)).tag(speed)
                    }
                }

                Divider()

                Button {
                    showEqualizer = true
                } label: {
                    Label("Equalizer", systemImage: "slider.vertical.3")
                }

                Button {
                    showSleepTimer = true
                } label: {
                    Label("Sleep Timer", systemImage: "moon.zzz")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
            }
            .buttonStyle(.plain)
        }
    }

    private var qualityBinding: Binding<String> {
        Binding(
            get: { prefs.trackQuality },
            set: {
                prefs.trackQuality = $0
                if let id = player.currentTrack?.id { player.playTrack(id: id) }
            }
        )
    }

    private var speedBinding: Binding<Float> {
        Binding(
            get: { player.playbackSpeed },
            set: { player.playbackSpeed = $0 }
        )
    }

    @ViewBuilder
    private var centerDisplay: some View {
        if showLyrics {
            LyricsView(
                lines: lyrics,
                synced: lyricsSynced,
                currentTime: player.currentTime,
                isLoading: lyricsLoading
            ) { seekTime in
                player.seek(to: seekTime)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 20) {
                Spacer()

                if let track = player.currentTrack {
                    RemoteImage(urlString: track.artworkURL, cornerRadius: 20)
                        .frame(width: 320, height: 320)
                        .shadow(color: .black.opacity(0.3), radius: 24, y: 12)
                } else {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(.quaternary)
                        .frame(width: 320, height: 320)
                }

                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var controlsBlock: some View {
        VStack(spacing: 16) {
            if let track = player.currentTrack {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(track.displayName)
                            .font(.title2.weight(.bold))
                            .lineLimit(1)
                        Text(track.artists?.all?.compactMap { $0.name }.joined(separator: ", ") ?? "")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Button {
                        toggleLike(for: track)
                    } label: {
                        Image(systemName: isLiked(track) ? "heart.fill" : "heart")
                            .font(.title2)
                            .foregroundStyle(isLiked(track) ? Color.accentColor : .secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Scrubber
            VStack(spacing: 6) {
                ScrubberView(
                    currentTime: player.currentTime,
                    duration: player.duration
                ) { targetTime in
                    player.seek(to: targetTime)
                }

                HStack {
                    Text(formatTime(player.currentTime))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(formatTime(player.duration))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            // Transport buttons
            HStack(spacing: 32) {
                Button {
                    player.toggleShuffle()
                } label: {
                    Image(systemName: "shuffle")
                        .font(.title3)
                        .foregroundStyle(player.isShuffleEnabled ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)

                Button {
                    player.previous()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.title2)
                }
                .buttonStyle(.plain)

                Button {
                    player.togglePlayPause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)

                Button {
                    player.next()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.title2)
                }
                .buttonStyle(.plain)

                Button {
                    player.cycleRepeat()
                } label: {
                    Image(systemName: repeatIcon)
                        .font(.title3)
                        .foregroundStyle(player.repeatMode != .off ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)
            }

            // Bottom toolbar toggles
            HStack(spacing: 24) {
                Button {
                    withAnimation { showLyrics.toggle() }
                } label: {
                    Label("Lyrics", systemImage: "quote.bubble")
                        .foregroundStyle(showLyrics ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)

                Button {
                    showQueue = true
                } label: {
                    Label("Queue", systemImage: "list.bullet")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)

                Button {
                    showEqualizer = true
                } label: {
                    Label("EQ", systemImage: "slider.vertical.3")
                        .foregroundStyle(EqualizerEngine.shared.isEnabled ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 8) {
                    Image(systemName: "speaker.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Slider(value: Bindable(player).volume, in: 0...1)
                        .frame(width: 100)
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.top, 8)
        }
    }

    private var repeatIcon: String {
        switch player.repeatMode {
        case .off, .all: return "repeat"
        case .one: return "repeat.1"
        }
    }

    private func isLiked(_ track: Song) -> Bool {
        prefs.isSongLiked(track.id)
    }

    private func toggleLike(for track: Song) {
        prefs.toggleLikedSong(
            SavedLibrary.SavedSong(
                id: track.id ?? "",
                title: track.displayName,
                description: track.artists?.all?.compactMap { $0.name }.joined(separator: ", ") ?? "",
                image: track.artworkURL ?? ""
            )
        )
    }

    private func loadLyrics() async {
        guard let track = player.currentTrack else {
            lyrics = []
            lyricsSynced = false
            return
        }
        lyricsLoading = true
        defer { lyricsLoading = false }
        if let res = await LyricsService.lyrics(for: track) {
            lyrics = res.lines
            lyricsSynced = res.synced
        } else {
            lyrics = []
            lyricsSynced = false
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
