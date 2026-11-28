import SwiftUI

/// Persistent macOS bottom player dock floating on Liquid Glass.
/// Features a responsive scrubbable progress bar, transport controls, and aux popups.
public struct MiniPlayerView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs

    @State private var showNowPlaying = false
    @State private var showQueue = false
    @State private var showLyrics = false
    @State private var showEqualizer = false
    @State private var showSleepTimer = false

    public init() {}

    public var body: some View {
        HStack(spacing: 16) {
            // Left: Track Info & Artwork
            leftBlock

            Spacer(minLength: 16)

            // Center: Playback Controls & Scrubber
            centerBlock

            Spacer(minLength: 16)

            // Right: Aux Controls (Lyrics, Queue, EQ, Sleep Timer, Volume, Fullscreen)
            rightBlock
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous), interactive: true)
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
        .sheet(isPresented: $showNowPlaying) { NowPlayingView() }
        .sheet(isPresented: $showQueue) { QueueView() }
        .sheet(isPresented: $showEqualizer) { EqualizerView() }
        .sheet(isPresented: $showSleepTimer) { SleepTimerView() }
        .sheet(isPresented: $showLyrics) { LyricsModalView() }
    }

    // MARK: - Left Block

    private var leftBlock: some View {
        HStack(spacing: 12) {
            if let track = player.currentTrack {
                Button {
                    showNowPlaying = true
                } label: {
                    RemoteImage(urlString: track.artworkURL, cornerRadius: Theme.cornerSmall)
                        .frame(width: 48, height: 48)
                        .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 3) {
                    Text(track.displayName)
                        .font(.headline)
                        .lineLimit(1)

                    Text(track.artists?.all?.compactMap { $0.name }.joined(separator: ", ") ?? "Melotune")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: 220, alignment: .leading)

                Button {
                    toggleLike(for: track)
                } label: {
                    Image(systemName: isLiked(track) ? "heart.fill" : "heart")
                        .font(.title3)
                        .foregroundStyle(isLiked(track) ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)
                .help(isLiked(track) ? "Remove from Liked" : "Add to Liked")
            } else {
                RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
                    .frame(width: 48, height: 48)
                    .overlay(
                        Image(systemName: "music.note")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    )

                VStack(alignment: .leading, spacing: 3) {
                    Text("Ready to Play")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("Choose a song or album to begin")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: 220, alignment: .leading)
            }
        }
    }

    // MARK: - Center Block

    private var centerBlock: some View {
        VStack(spacing: 6) {
            // Transport buttons
            HStack(spacing: 22) {
                Button {
                    player.toggleShuffle()
                } label: {
                    Image(systemName: "shuffle")
                        .font(.body)
                        .foregroundStyle(player.isShuffleEnabled ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)
                .disabled(player.currentTrack == nil)
                .help("Shuffle")

                Button {
                    player.previous()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.body)
                }
                .buttonStyle(.plain)
                .disabled(player.currentTrack == nil)
                .help("Previous")

                Button {
                    player.togglePlayPause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .disabled(player.currentTrack == nil)
                .help(player.isPlaying ? "Pause" : "Play")

                Button {
                    player.next()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.body)
                }
                .buttonStyle(.plain)
                .disabled(player.currentTrack == nil)
                .help("Next")

                Button {
                    player.cycleRepeat()
                } label: {
                    Image(systemName: repeatIcon)
                        .font(.body)
                        .foregroundStyle(player.repeatMode != .off ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)
                .disabled(player.currentTrack == nil)
                .help("Repeat Mode")
            }

            // Seekbar with timestamps
            HStack(spacing: 10) {
                Text(formatTime(player.currentTime))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 36, alignment: .trailing)

                ScrubberView(
                    currentTime: player.currentTime,
                    duration: player.duration
                ) { targetTime in
                    player.seek(to: targetTime)
                }
                .frame(maxWidth: 380)

                Text(formatTime(player.duration))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 36, alignment: .leading)
            }
        }
        .frame(maxWidth: 480)
    }

    // MARK: - Right Block

    private var rightBlock: some View {
        HStack(spacing: 14) {
            Button {
                showLyrics = true
            } label: {
                Image(systemName: "quote.bubble")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .disabled(player.currentTrack == nil)
            .help("Lyrics")

            Button {
                showQueue = true
            } label: {
                Image(systemName: "list.bullet")
                    .font(.body)
                    .foregroundStyle(player.queue.isEmpty ? .secondary : Color.primary)
            }
            .buttonStyle(.plain)
            .help("Up Next Queue")

            Button {
                showEqualizer = true
            } label: {
                Image(systemName: "slider.vertical.3")
                    .font(.body)
                    .foregroundStyle(EqualizerEngine.shared.isEnabled ? Color.accentColor : .secondary)
            }
            .buttonStyle(.plain)
            .help("10-Band Equalizer")

            Button {
                showSleepTimer = true
            } label: {
                Image(systemName: SleepTimerManager.shared.isActive ? "moon.zzz.fill" : "moon.zzz")
                    .font(.body)
                    .foregroundStyle(SleepTimerManager.shared.isActive ? Color.accentColor : .secondary)
            }
            .buttonStyle(.plain)
            .help(SleepTimerManager.shared.isActive ? "Timer Active: \(SleepTimerManager.shared.formattedRemainingTime)" : "Sleep Timer")

            // Volume Control
            HStack(spacing: 6) {
                Image(systemName: "speaker.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Slider(value: Bindable(player).volume, in: 0...1)
                    .frame(width: 80)
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Button {
                showNowPlaying = true
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .disabled(player.currentTrack == nil)
            .help("Expand Now Playing")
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

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}


/// Standalone Lyrics sheet when summoned from mini player dock.
struct LyricsModalView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(\.dismiss) private var dismiss

    @State private var lyrics: [LrcLine] = []
    @State private var lyricsSynced = false
    @State private var lyricsLoading = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label("Lyrics", systemImage: "quote.bubble.fill")
                    .font(.headline)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.bordered)
            }
            .padding(16)

            Divider()

            LyricsView(
                lines: lyrics,
                synced: lyricsSynced,
                currentTime: player.currentTime,
                isLoading: lyricsLoading
            ) { seekTime in
                player.seek(to: seekTime)
            }
        }
        .frame(minWidth: 460, minHeight: 520)
        .task(id: player.currentTrack?.id) {
            guard let track = player.currentTrack else { return }
            lyricsLoading = true
            defer { lyricsLoading = false }
            if let res = await LyricsService.lyrics(for: track) {
                lyrics = res.lines
                lyricsSynced = res.synced
            }
        }
    }
}
