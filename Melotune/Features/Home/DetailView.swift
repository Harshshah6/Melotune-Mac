import SwiftUI

/// Detail view for albums, playlists, and artists on macOS.
public struct DetailView: View {
    @Environment(AudioPlayer.self) private var player
    @State private var model: DetailViewModel
    @State private var confirmRemove = false

    public init(target: DetailTarget) {
        _model = State(initialValue: DetailViewModel(target: target))
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                content
            }
            .padding(.bottom, 32)
        }
        .navigationTitle(model.title.isEmpty ? "Loading…" : model.title)
        .task { await model.load() }
        .toolbar {
            if model.supportsLibrary {
                ToolbarItem(placement: .automatic) {
                    Button {
                        if model.isInLibrary {
                            confirmRemove = true
                        } else {
                            model.saveToLibrary()
                        }
                    } label: {
                        Image(systemName: model.isInLibrary ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(model.isInLibrary ? Color.accentColor : .secondary)
                    }
                    .help(model.isInLibrary ? "Saved to Library" : "Save to Library")
                    .disabled(model.isLoading)
                }
            }
        }
        .confirmationDialog(
            "Remove from library?",
            isPresented: $confirmRemove,
            titleVisibility: .visible
        ) {
            Button("Remove from Library", role: .destructive) {
                model.removeFromLibrary()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will be removed from your Library.")
        }
    }

    private var header: some View {
        HStack(alignment: .bottom, spacing: 24) {
            RemoteImage(urlString: model.image, cornerRadius: Theme.cornerLarge)
                .frame(width: 220, height: 220)
                .shadow(color: .black.opacity(0.25), radius: 16, y: 8)

            VStack(alignment: .leading, spacing: 10) {
                Text(model.title)
                    .font(.system(size: 32, weight: .bold))
                    .lineLimit(2)

                if !model.subtitle.isEmpty {
                    Text(model.subtitle)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }

                if !model.songs.isEmpty {
                    HStack(spacing: 14) {
                        GlassButton {
                            player.setQueue(model.songs.map { $0.id }, startAt: 0)
                        } label: {
                            Label("Play", systemImage: "play.fill")
                                .font(.headline)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 4)
                        }

                        GlassButton {
                            player.isShuffleEnabled = true
                            let ids = model.songs.map { $0.id }.shuffled()
                            player.setQueue(ids, startAt: 0)
                        } label: {
                            Label("Shuffle", systemImage: "shuffle")
                                .font(.headline)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 4)
                        }
                    }
                    .padding(.top, 8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 28)
        .padding(.top, 16)
    }

    @ViewBuilder
    private var content: some View {
        if model.isLoading && model.songs.isEmpty {
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
        } else {
            if !model.songs.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(model.songs.enumerated()), id: \.offset) { index, item in
                        TrackRow(
                            index: index,
                            item: item,
                            isPlaying: player.currentTrack?.id == item.id
                        ) {
                            player.setQueue(model.songs.map { $0.id }, startAt: index)
                        }
                        .padding(.horizontal, 24)
                    }
                }
            }

            if !model.albums.isEmpty {
                HorizontalSection(title: "Albums") {
                    ForEach(model.albums) { album in
                        NavigationLink(value: DetailTarget.album(id: album.id, title: album.title)) {
                            MediaCard(item: album)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if !model.singles.isEmpty {
                HorizontalSection(title: "Singles") {
                    ForEach(Array(model.singles.enumerated()), id: \.offset) { index, single in
                        Button {
                            player.setQueue(model.singles.map { $0.id }, startAt: index)
                        } label: {
                            MediaCard(item: single)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
