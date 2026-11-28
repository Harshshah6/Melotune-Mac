import SwiftUI

/// Synchronized lyrics panel with auto-scroll and tap-to-seek.
public struct LyricsView: View {
    public let lines: [LrcLine]
    public let synced: Bool
    public let currentTime: Double
    public let isLoading: Bool
    public let onSeek: (Double) -> Void

    public init(
        lines: [LrcLine],
        synced: Bool,
        currentTime: Double,
        isLoading: Bool,
        onSeek: @escaping (Double) -> Void
    ) {
        self.lines = lines
        self.synced = synced
        self.currentTime = currentTime
        self.isLoading = isLoading
        self.onSeek = onSeek
    }

    private var activeIndex: Int? {
        guard synced else { return nil }
        var index: Int?
        for (i, line) in lines.enumerated() where line.time <= currentTime + 0.25 {
            index = i
        }
        return index
    }

    public var body: some View {
        Group {
            if isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Fetching lyrics…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if lines.isEmpty {
                ContentUnavailableView("No Lyrics Available", systemImage: "quote.bubble", description: Text("Synced lyrics could not be found for this song."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                                let isActive = (index == activeIndex)
                                Text(line.text.isEmpty ? "♪" : line.text)
                                    .font(isActive ? .title2.weight(.bold) : .title3.weight(.medium))
                                    .foregroundStyle(isActive ? Color.accentColor : Color.primary.opacity(0.45))
                                    .multilineTextAlignment(.center)
                                    .scaleEffect(isActive ? 1.05 : 1.0)
                                    .animation(.easeInOut(duration: 0.2), value: isActive)
                                    .frame(maxWidth: .infinity)
                                    .id(index)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        if synced { onSeek(line.time) }
                                    }
                            }
                        }
                        .padding(.vertical, 36)
                        .padding(.horizontal, 24)
                    }
                    .onChange(of: activeIndex) { _, newIndex in
                        guard let newIndex else { return }
                        withAnimation(.easeInOut(duration: 0.3)) {
                            proxy.scrollTo(newIndex, anchor: .center)
                        }
                    }
                }
            }
        }
    }
}
