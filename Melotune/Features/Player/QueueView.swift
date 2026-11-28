import SwiftUI

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}

@Observable
@MainActor
final class QueueViewModel {
    private(set) var items: [MediaItemModel] = []
    private(set) var isLoading = false
    private var lastLoadedIds: [String] = []

    func load(ids: [String]) async {
        guard ids != lastLoadedIds else { return }
        lastLoadedIds = ids
        guard !ids.isEmpty else {
            items = []
            return
        }
        isLoading = true
        defer { isLoading = false }

        var resolved: [String: Song] = [:]
        for chunk in ids.chunked(into: 25) {
            if let response = try? await ApiClient.shared.retrieveSongsByIds(chunk.joined(separator: ",")),
               let data = response.data {
                for song in data {
                    if let id = song.id { resolved[id] = song }
                }
            }
        }

        items = ids.map { id in
            guard let song = resolved[id] else {
                return MediaItemModel(id: id, title: "Unknown Track", subtitle: "", image: "")
            }
            let artists = song.artists?.all?.compactMap { $0.name }.joined(separator: ", ") ?? ""
            return MediaItemModel(id: id, title: song.displayName, subtitle: artists, image: song.artworkURL)
        }
    }
}

/// Up Next playback queue list usable both inside the right Inspector and as a standalone modal sheet.
public struct QueueView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var model = QueueViewModel()

    public var isEmbedded: Bool

    public init(isEmbedded: Bool = false) {
        self.isEmbedded = isEmbedded
    }

    public var body: some View {
        VStack(spacing: 0) {
            if !isEmbedded {
                header
                Divider()
            }
            queueList
        }
        .frame(minWidth: isEmbedded ? 260 : 360, minHeight: isEmbedded ? 300 : 480)
        .task(id: player.queue) {
            await model.load(ids: player.queue)
        }
    }

    private var header: some View {
        HStack {
            Label("Up Next", systemImage: "list.bullet")
                .font(.headline)
            Spacer()
            Text("\(player.queue.count) tracks")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Done") {
                dismiss()
            }
            .buttonStyle(.bordered)
        }
        .padding(14)
    }

    @ViewBuilder
    private var queueList: some View {
        if model.isLoading && model.items.isEmpty {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if model.items.isEmpty {
            ContentUnavailableView("Queue is Empty", systemImage: "music.note.list", description: Text("Play songs or albums to fill the queue."))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                    let isCurrent = (index == player.queuePosition)
                    TrackRow(
                        index: index,
                        item: item,
                        isPlaying: isCurrent,
                        showsMenu: true
                    ) {
                        player.setQueue(player.queue, startAt: index)
                    }
                    .listRowBackground(
                        RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous)
                            .fill(isCurrent ? Color.accentColor.opacity(0.14) : Color.clear)
                    )
                    .listRowSeparator(.hidden)
                }
                .onMove { source, destination in
                    player.moveInQueue(from: source, to: destination)
                    Task { await model.load(ids: player.queue) }
                }
                .onDelete { offsets in
                    player.removeFromQueue(at: offsets)
                    Task { await model.load(ids: player.queue) }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
    }
}
