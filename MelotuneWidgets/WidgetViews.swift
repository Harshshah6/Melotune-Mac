import SwiftUI
import WidgetKit
import AppIntents

// MARK: - Shared Widget Helpers

private extension Image {
    @ViewBuilder
    func fullColorWidgetRendering() -> some View {
        if #available(macOS 15.0, *) {
            self.widgetAccentedRenderingMode(.fullColor)
        } else {
            self
        }
    }
}

private struct WidgetArtwork: View {
    let artworkURL: URL?
    let size: CGFloat
    let cornerRadius: CGFloat

    var body: some View {
        Group {
            if let artworkURL, let nsImage = NSImage(contentsOf: artworkURL) {
                Image(nsImage: nsImage)
                    .resizable()
                    .fullColorWidgetRendering()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.75)
                    )
                    .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.primary.opacity(0.1))
                    .frame(width: size, height: size)
                    .overlay(
                        Image(systemName: "music.note")
                            .font(.system(size: size * 0.36, weight: .semibold))
                            .foregroundStyle(.secondary)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                    )
            }
        }
    }
}

private struct WidgetTrackProgress: View {
    let snapshot: WidgetSnapshot
    var showLabels: Bool = true

    var body: some View {
        let start = snapshot.timestamp.addingTimeInterval(-snapshot.elapsedSeconds)
        let end = start.addingTimeInterval(snapshot.durationSeconds)
        let canLiveTick = snapshot.durationSeconds > 0 && snapshot.isPlaying && end > Date()

        VStack(spacing: 4) {
            if canLiveTick {
                ProgressView(timerInterval: start...end, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .progressViewStyle(.linear)
                .tint(Color.accentColor)

                if showLabels {
                    HStack {
                        Text(timerInterval: start...end, countsDown: false)
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(formatTime(snapshot.durationSeconds))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                let fraction = snapshot.durationSeconds > 0
                    ? min(max(snapshot.elapsedSeconds / snapshot.durationSeconds, 0), 1)
                    : 0
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.primary.opacity(0.18))
                        Capsule()
                            .fill(Color.accentColor)
                            .frame(width: max(0, geo.size.width * fraction))
                    }
                }
                .frame(height: 4)

                if showLabels {
                    HStack {
                        Text(formatTime(snapshot.elapsedSeconds))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(formatTime(snapshot.durationSeconds))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds > 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - 1. Melotune Player Widget (Small & Medium)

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
            HStack(alignment: .top) {
                WidgetArtwork(artworkURL: entry.artworkURL, size: 52, cornerRadius: 10)
                Spacer()
                Image(systemName: entry.snapshot.isPlaying ? "waveform" : "music.note")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(entry.snapshot.isPlaying ? Color.accentColor : .secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.snapshot.title)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                Text(entry.snapshot.artist)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            HStack(spacing: 0) {
                Button(intent: PreviousTrackIntent()) {
                    Image(systemName: "backward.fill")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)

                Button(intent: TogglePlayPauseIntent()) {
                    Image(systemName: entry.snapshot.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(Color.accentColor)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)

                Button(intent: NextTrackIntent()) {
                    Image(systemName: "forward.fill")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
    }

    private var mediumLayout: some View {
        HStack(spacing: 14) {
            WidgetArtwork(artworkURL: entry.artworkURL, size: 88, cornerRadius: 12)

            VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.snapshot.title)
                        .font(.headline)
                        .lineLimit(1)
                    Text(entry.snapshot.artist)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                WidgetTrackProgress(snapshot: entry.snapshot, showLabels: true)

                HStack(spacing: 16) {
                    Button(intent: ToggleShuffleIntent()) {
                        Image(systemName: "shuffle")
                            .font(.caption.weight(.semibold))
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
                            .font(.system(size: 28))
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
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(entry.snapshot.repeatModeRaw != 0 ? Color.accentColor : .secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(2)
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
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                WidgetArtwork(artworkURL: entry.artworkURL, size: 60, cornerRadius: 10)

                VStack(alignment: .leading, spacing: 2) {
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
                Spacer(minLength: 0)
            }

            WidgetTrackProgress(snapshot: entry.snapshot, showLabels: true)

            HStack(spacing: 26) {
                Button(intent: PreviousTrackIntent()) {
                    Image(systemName: "backward.fill")
                        .font(.body)
                }
                .buttonStyle(.plain)

                Button(intent: TogglePlayPauseIntent()) {
                    Image(systemName: entry.snapshot.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 28))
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
        .padding(2)
    }

    private var largeLayout: some View {
        VStack(spacing: 10) {
            Spacer(minLength: 2)

            WidgetArtwork(artworkURL: entry.artworkURL, size: 124, cornerRadius: 14)

            VStack(spacing: 3) {
                Text(entry.snapshot.title)
                    .font(.title3.weight(.bold))
                    .lineLimit(1)
                Text(entry.snapshot.artist)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                if !entry.snapshot.album.isEmpty {
                    Text(entry.snapshot.album)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
            .multilineTextAlignment(.center)

            WidgetTrackProgress(snapshot: entry.snapshot, showLabels: true)
                .padding(.horizontal, 6)

            HStack(spacing: 24) {
                Button(intent: ToggleShuffleIntent()) {
                    Image(systemName: "shuffle")
                        .font(.subheadline)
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
                        .font(.system(size: 38))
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
                        .font(.subheadline)
                        .foregroundStyle(entry.snapshot.repeatModeRaw != 0 ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 2)
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - 3. Melotune Vinyl Widget (Medium)

public struct MelotuneVinylWidgetView: View {
    @Environment(\.widgetRenderingMode) var renderingMode
    let entry: MelotuneEntry

    public init(entry: MelotuneEntry) {
        self.entry = entry
    }

    public var body: some View {
        HStack(spacing: 16) {
            // Grooved Vinyl Record Disc supporting both Full Color and Desktop Clear/Accented Glass
            ZStack {
                // Vinyl base disc (translucent in accented glass mode so grooves remain visible)
                Circle()
                    .fill(renderingMode == .fullColor ? Color(white: 0.08) : Color.primary.opacity(0.18))
                    .frame(width: 102, height: 102)
                    .widgetAccentable(false)

                // Outer edge rim + concentric vinyl grooves
                Circle()
                    .strokeBorder(Color.primary.opacity(renderingMode == .fullColor ? 0.25 : 0.45), lineWidth: 1.5)
                    .frame(width: 102, height: 102)
                Circle()
                    .strokeBorder(Color.primary.opacity(renderingMode == .fullColor ? 0.14 : 0.30), lineWidth: 0.8)
                    .frame(width: 86, height: 86)
                Circle()
                    .strokeBorder(Color.primary.opacity(renderingMode == .fullColor ? 0.12 : 0.26), lineWidth: 0.8)
                    .frame(width: 70, height: 70)
                Circle()
                    .strokeBorder(Color.primary.opacity(renderingMode == .fullColor ? 0.10 : 0.22), lineWidth: 0.8)
                    .frame(width: 54, height: 54)

                // Full-color center album label sticker + spindle cutout
                ZStack {
                    if let artURL = entry.artworkURL,
                       let nsImage = NSImage(contentsOf: artURL) {
                        Image(nsImage: nsImage)
                            .resizable()
                            .fullColorWidgetRendering()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 40, height: 40)
                            .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(Color.accentColor.opacity(0.8))
                            .frame(width: 40, height: 40)
                    }

                    Circle()
                        .fill(Color.black.opacity(0.85))
                        .frame(width: 7, height: 7)
                        .overlay(
                            Circle().strokeBorder(Color.white.opacity(0.5), lineWidth: 0.6)
                        )
                        .widgetAccentable(false)
                }
            }
            .shadow(color: .black.opacity(0.28), radius: 8, y: 4)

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

                WidgetTrackProgress(snapshot: entry.snapshot, showLabels: false)

                HStack(spacing: 18) {
                    Button(intent: PreviousTrackIntent()) {
                        Image(systemName: "backward.fill")
                            .font(.body)
                    }
                    .buttonStyle(.plain)

                    Button(intent: TogglePlayPauseIntent()) {
                        Image(systemName: entry.snapshot.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 30))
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
        .padding(2)
    }
}
