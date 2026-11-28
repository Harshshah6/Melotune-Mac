import SwiftUI

/// Responsive, floating Liquid Glass macOS player dock.
/// Automatically balances layout from compact (960px) to ultrawide windows and drives the right inspector.
public struct MiniPlayerView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs

    @Binding public var inspectorTab: InspectorTab?

    @State private var showNowPlaying = false
    @State private var showEqualizer = false
    @State private var showSleepTimer = false
    @State private var scrubPreviewTime: Double?

    public init(inspectorTab: Binding<InspectorTab?> = .constant(nil)) {
        _inspectorTab = inspectorTab
    }

    public var body: some View {
        HStack(spacing: 14) {
            // Left: Track Info & Artwork
            leftBlock
                .frame(minWidth: 160, idealWidth: 230, maxWidth: 260, alignment: .leading)

            // Center: Playback Controls & Scrubber
            centerBlock
                .frame(maxWidth: .infinity)

            // Right: Aux Controls
            rightBlock
                .layoutPriority(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous), interactive: true)
        .shadow(color: .black.opacity(0.22), radius: 18, y: 8)
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
        .sheet(isPresented: $showNowPlaying) { NowPlayingView() }
        .sheet(isPresented: $showEqualizer) { EqualizerView() }
        .sheet(isPresented: $showSleepTimer) { SleepTimerView() }
    }

    // MARK: - Left Block

    private var leftBlock: some View {
        HStack(spacing: 10) {
            if let track = player.currentTrack {
                Button {
                    showNowPlaying = true
                } label: {
                    RemoteImage(urlString: track.artworkURL, cornerRadius: Theme.cornerSmall)
                        .frame(width: 46, height: 46)
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5)
                        )
                        .shadow(color: .black.opacity(0.22), radius: 5, y: 2)
                        .id(track.artworkURL ?? track.id)
                        .transition(.opacity.combined(with: .scale(scale: 0.92)))
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.94))
                .help("Expand Now Playing")

                VStack(alignment: .leading, spacing: 2) {
                    Text(track.displayName)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)

                    Text(track.artists?.all?.compactMap { $0.name }.joined(separator: ", ") ?? "Melotune")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .frame(minWidth: 60, alignment: .leading)
                .animation(Theme.springSnappy, value: track.id)

                Button {
                    withAnimation(Theme.springSnappy) {
                        toggleLike(for: track)
                    }
                } label: {
                    Image(systemName: isLiked(track) ? "heart.fill" : "heart")
                        .font(.body)
                        .foregroundStyle(isLiked(track) ? Color.accentColor : .secondary)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.85))
                .help(isLiked(track) ? "Remove from Liked" : "Add to Liked")
            } else {
                RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
                    .frame(width: 46, height: 46)
                    .overlay(
                        Image(systemName: "music.note")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text("Ready to Play")
                        .font(.subheadline.weight(.semibold))
                    Text("Select a track")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Center Block

    private var centerBlock: some View {
        VStack(spacing: 4) {
            HStack(spacing: 18) {
                Button {
                    withAnimation(Theme.springSnappy) {
                        player.toggleShuffle()
                    }
                } label: {
                    Image(systemName: "shuffle")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(player.isShuffleEnabled ? Color.accentColor : .secondary)
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.88))
                .disabled(player.currentTrack == nil)
                .help("Shuffle")

                Button {
                    player.previous()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.body)
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.88))
                .disabled(player.currentTrack == nil)
                .help("Previous")

                Button {
                    withAnimation(Theme.springSnappy) {
                        player.togglePlayPause()
                    }
                } label: {
                    ZStack {
                        if player.isBuffering {
                            ProgressView()
                                .controlSize(.small)
                                .frame(width: 32, height: 32)
                        } else {
                            Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(Color.accentColor)
                                .contentTransition(.symbolEffect(.replace))
                        }
                    }
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.9))
                .disabled(player.currentTrack == nil)
                .help(player.isPlaying ? "Pause" : "Play")

                Button {
                    player.next()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.body)
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.88))
                .disabled(player.currentTrack == nil)
                .help("Next")

                Button {
                    withAnimation(Theme.springSnappy) {
                        player.cycleRepeat()
                    }
                } label: {
                    Image(systemName: repeatIcon)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(player.repeatMode != .off ? Color.accentColor : .secondary)
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.88))
                .disabled(player.currentTrack == nil)
                .help("Repeat Mode")
            }

            HStack(spacing: 8) {
                Text(formatTime(scrubPreviewTime ?? player.currentTime))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(scrubPreviewTime != nil ? Color.accentColor : .secondary)
                    .frame(width: 34, alignment: .trailing)

                ScrubberView(
                    currentTime: player.currentTime,
                    duration: player.duration,
                    onScrub: { scrubPreviewTime = $0 },
                    onSeek: { player.seek(to: $0) }
                )
                .frame(minWidth: 140, maxWidth: 340)

                Text(formatTime(player.duration))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 34, alignment: .leading)
            }
        }
    }

    // MARK: - Right Block

    private var rightBlock: some View {
        HStack(spacing: 11) {
            Button {
                withAnimation(Theme.springSnappy) {
                    inspectorTab = (inspectorTab == .lyrics) ? nil : .lyrics
                }
            } label: {
                Image(systemName: inspectorTab == .lyrics ? "quote.bubble.fill" : "quote.bubble")
                    .font(.body)
                    .foregroundStyle(inspectorTab == .lyrics ? Color.accentColor : .secondary)
            }
            .buttonStyle(TactileButtonStyle(pressedScale: 0.9))
            .help("Toggle Lyrics Inspector")

            Button {
                withAnimation(Theme.springSnappy) {
                    inspectorTab = (inspectorTab == .queue) ? nil : .queue
                }
            } label: {
                Image(systemName: "list.bullet")
                    .font(.body)
                    .foregroundStyle(inspectorTab == .queue ? Color.accentColor : .secondary)
            }
            .buttonStyle(TactileButtonStyle(pressedScale: 0.9))
            .help("Toggle Queue Inspector")

            Button {
                showEqualizer = true
            } label: {
                Image(systemName: "slider.vertical.3")
                    .font(.body)
                    .foregroundStyle(EqualizerEngine.shared.isEnabled ? Color.accentColor : .secondary)
            }
            .buttonStyle(TactileButtonStyle(pressedScale: 0.9))
            .help("10-Band Equalizer")

            Button {
                showSleepTimer = true
            } label: {
                Image(systemName: SleepTimerManager.shared.isActive ? "moon.zzz.fill" : "moon.zzz")
                    .font(.body)
                    .foregroundStyle(SleepTimerManager.shared.isActive ? Color.accentColor : .secondary)
            }
            .buttonStyle(TactileButtonStyle(pressedScale: 0.9))
            .help(SleepTimerManager.shared.isActive ? "Timer: \(SleepTimerManager.shared.formattedRemainingTime)" : "Sleep Timer")

            HStack(spacing: 5) {
                Image(systemName: player.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .onTapGesture {
                        withAnimation(Theme.springSnappy) {
                            player.volume = player.volume > 0 ? 0 : 0.8
                        }
                    }

                ScrubberView(
                    currentTime: Double(player.volume),
                    duration: 1.0
                ) { newVol in
                    player.volume = Float(newVol)
                }
                .frame(width: 68)
            }

            Button {
                showNowPlaying = true
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(TactileButtonStyle(pressedScale: 0.9))
            .disabled(player.currentTrack == nil)
            .help("Expand Now Playing Theater")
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
