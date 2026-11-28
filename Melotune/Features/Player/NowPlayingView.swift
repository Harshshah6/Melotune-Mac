import SwiftUI

/// Immersive Now Playing theater overlay with ambient artwork glow, breathing cover art, and live side-by-side lyrics.
public struct NowPlayingView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs
    @Environment(\.dismiss) private var dismiss

    @State private var showLyrics = true
    @State private var lyrics: [LrcLine] = []
    @State private var lyricsSynced = false
    @State private var lyricsLoading = false
    @State private var showQueue = false
    @State private var showEqualizer = false
    @State private var showSleepTimer = false
    @State private var scrubPreviewTime: Double?

    private let qualities = ["320kbps", "160kbps", "96kbps", "48kbps", "12kbps"]
    private let speeds: [Float] = [0.75, 1.0, 1.25, 1.5, 2.0]

    public init() {}

    public var body: some View {
        ZStack {
            AmbientBackdrop(imageURL: player.currentTrack?.artworkURL, intensity: 0.48)

            VStack(spacing: 24) {
                topBar

                HStack(spacing: 36) {
                    leftPlayerColumn
                        .frame(maxWidth: 420)

                    if showLyrics {
                        Divider()
                            .opacity(0.25)

                        LyricsView(
                            lines: lyrics,
                            synced: lyricsSynced,
                            currentTime: player.currentTime,
                            isLoading: lyricsLoading
                        ) { seekTime in
                            player.seek(to: seekTime)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(28)
        }
        .frame(minWidth: showLyrics ? 880 : 520, minHeight: 620)
        .animation(Theme.springGentle, value: showLyrics)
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
                Label("Close", systemImage: "chevron.down")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .glassSurface(in: Capsule(), interactive: true)
            }
            .buttonStyle(TactileButtonStyle())
            .keyboardShortcut(.cancelAction)

            Spacer()

            HStack(spacing: 10) {
                Button {
                    withAnimation(Theme.springGentle) {
                        showLyrics.toggle()
                    }
                } label: {
                    Label("Lyrics", systemImage: showLyrics ? "quote.bubble.fill" : "quote.bubble")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(showLyrics ? Color.accentColor : .primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .glassSurface(in: Capsule(), interactive: true)
                }
                .buttonStyle(TactileButtonStyle())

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
                        showQueue = true
                    } label: {
                        Label("Play Queue", systemImage: "list.bullet")
                    }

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
                    Image(systemName: "ellipsis")
                        .font(.body.weight(.semibold))
                        .frame(width: 32, height: 32)
                        .glassSurface(in: Circle(), interactive: true)
                }
                .menuStyle(.borderlessButton)
            }
        }
    }

    private var leftPlayerColumn: some View {
        VStack(spacing: 22) {
            Spacer(minLength: 0)

            if let track = player.currentTrack {
                RemoteImage(urlString: track.artworkURL, cornerRadius: Theme.cornerLarge)
                    .frame(width: 300, height: 300)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                    )
                    .shadow(
                        color: .black.opacity(player.isPlaying ? 0.42 : 0.2),
                        radius: player.isPlaying ? 30 : 14,
                        y: player.isPlaying ? 16 : 6
                    )
                    .scaleEffect(player.isPlaying ? 1.0 : 0.94)
                    .animation(Theme.springGentle, value: player.isPlaying)
                    .id(track.id)
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
            } else {
                RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous)
                    .fill(.quaternary)
                    .frame(width: 300, height: 300)
            }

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
                        withAnimation(Theme.springSnappy) {
                            toggleLike(for: track)
                        }
                    } label: {
                        Image(systemName: isLiked(track) ? "heart.fill" : "heart")
                            .font(.title2)
                            .foregroundStyle(isLiked(track) ? Color.accentColor : .secondary)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(TactileButtonStyle(pressedScale: 0.85))
                }
            }

            VStack(spacing: 6) {
                ScrubberView(
                    currentTime: player.currentTime,
                    duration: player.duration,
                    onScrub: { scrubPreviewTime = $0 },
                    onSeek: { player.seek(to: $0) }
                )

                HStack {
                    Text(formatTime(scrubPreviewTime ?? player.currentTime))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(scrubPreviewTime != nil ? Color.accentColor : .secondary)
                    Spacer()
                    Text(formatTime(player.duration))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 28) {
                Button {
                    withAnimation(Theme.springSnappy) { player.toggleShuffle() }
                } label: {
                    Image(systemName: "shuffle")
                        .font(.title3)
                        .foregroundStyle(player.isShuffleEnabled ? Color.accentColor : .secondary)
                }
                .buttonStyle(TactileButtonStyle())

                Button { player.previous() } label: {
                    Image(systemName: "backward.fill")
                        .font(.title2)
                }
                .buttonStyle(TactileButtonStyle())

                Button {
                    withAnimation(Theme.springSnappy) { player.togglePlayPause() }
                } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Color.accentColor)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.9))

                Button { player.next() } label: {
                    Image(systemName: "forward.fill")
                        .font(.title2)
                }
                .buttonStyle(TactileButtonStyle())

                Button {
                    withAnimation(Theme.springSnappy) { player.cycleRepeat() }
                } label: {
                    Image(systemName: repeatIcon)
                        .font(.title3)
                        .foregroundStyle(player.repeatMode != .off ? Color.accentColor : .secondary)
                }
                .buttonStyle(TactileButtonStyle())
            }

            HStack(spacing: 10) {
                Image(systemName: "speaker.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ScrubberView(
                    currentTime: Double(player.volume),
                    duration: 1.0
                ) { newVol in
                    player.volume = Float(newVol)
                }
                Image(systemName: "speaker.wave.3.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 240)

            Spacer(minLength: 0)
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
