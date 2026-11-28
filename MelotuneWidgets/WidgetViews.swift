import SwiftUI
import WidgetKit
import AppIntents

// MARK: - 1. Melotune Player Widget (Compact & Medium)

public struct MelotunePlayerWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: MelotuneEntry

    public init(entry: MelotuneEntry) {
        self.entry = entry
    }

    public var body: some View {
        switch family {
        case .systemSmall:
            smallLayout
        default:
            mediumLayout
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            artworkView(size: 54, cornerRadius: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.snapshot.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(entry.snapshot.artist)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                Button(intent: PreviousTrackIntent()) {
                    Image(systemName: "backward.fill")
                        .font(.caption)
                }
                .buttonStyle(.plain)

                Button(intent: TogglePlayPauseIntent()) {
                    Image(systemName: entry.snapshot.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)

                Button(intent: NextTrackIntent()) {
                    Image(systemName: "forward.fill")
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var mediumLayout: some View {
        HStack(spacing: 14) {
            artworkView(size: 80, cornerRadius: 12)

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.snapshot.title)
                        .font(.headline)
                        .lineLimit(1)
                    Text(entry.snapshot.artist)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                // Progress Bar
                progressView

                // Controls
                HStack(spacing: 18) {
                    Button(intent: ToggleShuffleIntent()) {
                        Image(systemName: "shuffle")
                            .font(.caption)
                            .foregroundStyle(entry.snapshot.isShuffleEnabled ? Color.accentColor : .secondary)
                    }
                    .buttonStyle(.plain)

                    Button(intent: PreviousTrackIntent()) {
                        Image(systemName: "backward.fill")
                            .font(.body)
                    }
                    .buttonStyle(.plain)

                    Button(intent: TogglePlayPauseIntent()) {
                        Image(systemName: entry.snapshot.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title)
                            .foregroundStyle(Color.accentColor)
                    }
                    .buttonStyle(.plain)

                    Button(intent: NextTrackIntent()) {
                        Image(systemName: "forward.fill")
                            .font(.body)
                    }
                    .buttonStyle(.plain)

                    Button(intent: CycleRepeatIntent()) {
                        Image(systemName: entry.snapshot.repeatModeRaw == 1 ? "repeat.1" : "repeat")
                            .font(.caption)
                            .foregroundStyle(entry.snapshot.repeatModeRaw != 0 ? Color.accentColor : .secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var progressView: some View {
        if entry.snapshot.durationSeconds > 0 && entry.snapshot.isPlaying {
            let start = entry.snapshot.timestamp.addingTimeInterval(-entry.snapshot.elapsedSeconds)
            let end = start.addingTimeInterval(entry.snapshot.durationSeconds)
            ProgressView(timerInterval: start...end, countsDown: false)
                .tint(Color.accentColor)
        } else {
            let fraction = entry.snapshot.durationSeconds > 0
                ? min(max(entry.snapshot.elapsedSeconds / entry.snapshot.durationSeconds, 0), 1)
                : 0
            ProgressView(value: fraction)
                .tint(Color.accentColor)
        }
    }

    @ViewBuilder
    private func artworkView(size: CGFloat, cornerRadius: CGFloat) -> some View {
        if let artURL = entry.artworkURL,
           let nsImage = NSImage(contentsOf: artURL) {
            Image(nsImage: nsImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
        } else {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color.accentColor.opacity(0.15))
                .frame(width: size, height: size)
                .overlay(
                    Image(systemName: "music.note")
                        .font(.title2)
                        .foregroundStyle(Color.accentColor)
                )
        }
    }
}

// MARK: - 2. Melotune Card Widget (Medium & Large)

public struct MelotuneCardWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: MelotuneEntry

    public init(entry: MelotuneEntry) {
        self.entry = entry
    }

    public var body: some View {
        switch family {
        case .systemLarge:
            largeLayout
        default:
            mediumLayout
        }
    }

    private var mediumLayout: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                artworkView(size: 64, cornerRadius: 10)

                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.snapshot.title)
                        .font(.headline)
                        .lineLimit(1)
                    Text(entry.snapshot.artist)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    if !entry.snapshot.album.isEmpty {
                        Text(entry.snapshot.album)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                    }
                }
                Spacer()
            }

            // Live progress
            if entry.snapshot.durationSeconds > 0 && entry.snapshot.isPlaying {
                let start = entry.snapshot.timestamp.addingTimeInterval(-entry.snapshot.elapsedSeconds)
                let end = start.addingTimeInterval(entry.snapshot.durationSeconds)
                ProgressView(timerInterval: start...end, countsDown: false)
                    .tint(Color.accentColor)
            } else {
                let fraction = entry.snapshot.durationSeconds > 0
                    ? min(max(entry.snapshot.elapsedSeconds / entry.snapshot.durationSeconds, 0), 1)
                    : 0
                ProgressView(value: fraction)
                    .tint(Color.accentColor)
            }

            HStack(spacing: 24) {
                Button(intent: PreviousTrackIntent()) {
                    Image(systemName: "backward.fill")
                        .font(.body)
                }
                .buttonStyle(.plain)

                Button(intent: TogglePlayPauseIntent()) {
                    Image(systemName: entry.snapshot.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.title)
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)

                Button(intent: NextTrackIntent()) {
                    Image(systemName: "forward.fill")
                        .font(.body)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var largeLayout: some View {
        VStack(spacing: 16) {
            artworkView(size: 160, cornerRadius: 16)

            VStack(spacing: 4) {
                Text(entry.snapshot.title)
                    .font(.title3.weight(.bold))
                    .lineLimit(1)
                Text(entry.snapshot.artist)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                if !entry.snapshot.album.isEmpty {
                    Text(entry.snapshot.album)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            // Progress
            if entry.snapshot.durationSeconds > 0 && entry.snapshot.isPlaying {
                let start = entry.snapshot.timestamp.addingTimeInterval(-entry.snapshot.elapsedSeconds)
                let end = start.addingTimeInterval(entry.snapshot.durationSeconds)
                ProgressView(timerInterval: start...end, countsDown: false)
                    .tint(Color.accentColor)
            } else {
                let fraction = entry.snapshot.durationSeconds > 0
                    ? min(max(entry.snapshot.elapsedSeconds / entry.snapshot.durationSeconds, 0), 1)
                    : 0
                ProgressView(value: fraction)
                    .tint(Color.accentColor)
            }

            HStack(spacing: 28) {
                Button(intent: ToggleShuffleIntent()) {
                    Image(systemName: "shuffle")
                        .font(.body)
                        .foregroundStyle(entry.snapshot.isShuffleEnabled ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)

                Button(intent: PreviousTrackIntent()) {
                    Image(systemName: "backward.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)

                Button(intent: TogglePlayPauseIntent()) {
                    Image(systemName: entry.snapshot.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)

                Button(intent: NextTrackIntent()) {
                    Image(systemName: "forward.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)

                Button(intent: CycleRepeatIntent()) {
                    Image(systemName: entry.snapshot.repeatModeRaw == 1 ? "repeat.1" : "repeat")
                        .font(.body)
                        .foregroundStyle(entry.snapshot.repeatModeRaw != 0 ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func artworkView(size: CGFloat, cornerRadius: CGFloat) -> some View {
        if let artURL = entry.artworkURL,
           let nsImage = NSImage(contentsOf: artURL) {
            Image(nsImage: nsImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
        } else {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color.accentColor.opacity(0.15))
                .frame(width: size, height: size)
                .overlay(
                    Image(systemName: "music.note")
                        .font(.system(size: size * 0.4))
                        .foregroundStyle(Color.accentColor)
                )
        }
    }
}

// MARK: - 3. Melotune Vinyl Widget (Medium & Large)

public struct MelotuneVinylWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: MelotuneEntry

    public init(entry: MelotuneEntry) {
        self.entry = entry
    }

    public var body: some View {
        HStack(spacing: 16) {
            // Vinyl Record Disc
            ZStack {
                // Black grooved vinyl disc
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(white: 0.15), Color(white: 0.05), Color.black],
                            center: .center,
                            startRadius: 8,
                            endRadius: 50
                        )
                    )
                    .frame(width: 100, height: 100)
                    .overlay(
                        Circle().stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )
                    .overlay(
                        Circle().stroke(Color.white.opacity(0.06), lineWidth: 1)
                            .frame(width: 76, height: 76)
                    )
                    .overlay(
                        Circle().stroke(Color.white.opacity(0.05), lineWidth: 1)
                            .frame(width: 54, height: 54)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 4)

                // Center spindle sticker
                if let artURL = entry.artworkURL,
                   let nsImage = NSImage(contentsOf: artURL) {
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 36, height: 36)
                        .clipShape(Circle())
                        .overlay(
                            Circle().fill(Color.black).frame(width: 6, height: 6)
                        )
                } else {
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 36, height: 36)
                        .overlay(
                            Circle().fill(Color.black).frame(width: 6, height: 6)
                        )
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.snapshot.title)
                        .font(.headline)
                        .lineLimit(1)
                    Text(entry.snapshot.artist)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 18) {
                    Button(intent: PreviousTrackIntent()) {
                        Image(systemName: "backward.fill")
                            .font(.body)
                    }
                    .buttonStyle(.plain)

                    Button(intent: TogglePlayPauseIntent()) {
                        Image(systemName: entry.snapshot.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title)
                            .foregroundStyle(Color.accentColor)
                    }
                    .buttonStyle(.plain)

                    Button(intent: NextTrackIntent()) {
                        Image(systemName: "forward.fill")
                            .font(.body)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
