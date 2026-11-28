import SwiftUI

/// Cinematic Detail view for albums, playlists, and artists on macOS.
public struct DetailView: View {
    @Environment(AudioPlayer.self) private var player
    @State private var model: DetailViewModel
    @State private var confirmRemove = false

    public init(target: DetailTarget) {
        _model = State(initialValue: DetailViewModel(target: target))
    }

    private var kindLabel: String {
        switch model.target {
        case .album: return "ALBUM"
        case .playlist: return "PLAYLIST"
        case .artist: return "ARTIST"
        }
    }

    private var isArtist: Bool {
        if case .artist = model.target { return true }
        return false
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                content
            }
            .padding(.bottom, 36)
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
                            withAnimation(Theme.springSnappy) {
                                _ = model.saveToLibrary()
                            }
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
        ZStack(alignment: .bottomLeading) {
            // Subtle blurred artwork hero backdrop
            RemoteImage(urlString: model.image, cornerRadius: 0)
                .frame(height: 280)
                .frame(maxWidth: .infinity)
                .blur(radius: 65)
                .saturation(1.3)
                .opacity(0.32)
                .mask(
                    LinearGradient(
                        colors: [.white, .white.opacity(0.5), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            HStack(alignment: .bottom, spacing: 26) {
                RemoteImage(urlString: model.image, cornerRadius: isArtist ? 110 : Theme.cornerLarge)
                    .frame(width: 210, height: 210)
                    .overlay(
                        Group {
                            if isArtist {
                                Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
                            } else {
                                RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
                            }
                        }
                    )
                    .shadow(color: .black.opacity(0.32), radius: 20, y: 10)

                VStack(alignment: .leading, spacing: 10) {
                    Text(kindLabel)
                        .font(.caption.weight(.bold))
                        .tracking(1.4)
                        .foregroundStyle(Color.accentColor)

                    Text(model.title.isEmpty ? "Loading…" : model.title)
                        .font(.system(size: 34, weight: .bold))
                        .lineLimit(2)

                    if !model.subtitle.isEmpty {
                        Text(model.subtitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }

                    if !model.songs.isEmpty {
                        HStack(spacing: 12) {
                            Button {
                                player.setQueue(model.songs.map { $0.id }, startAt: 0)
                            } label: {
                                Label("Play", systemImage: "play.fill")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 9)
                                    .background(Color.accentColor, in: Capsule())
                            }
                            .buttonStyle(TactileButtonStyle())

                            GlassButton {
                                player.isShuffleEnabled = true
                                let ids = model.songs.map { $0.id }.shuffled()
                                player.setQueue(ids, startAt: 0)
                            } label: {
                                Label("Shuffle", systemImage: "shuffle")
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 5)
                            }

                            if model.supportsLibrary {
                                GlassButton {
                                    if model.isInLibrary {
                                        confirmRemove = true
                                    } else {
                                        _ = model.saveToLibrary()
                                    }
                                } label: {
                                    Label(model.isInLibrary ? "Saved" : "Save", systemImage: model.isInLibrary ? "bookmark.fill" : "bookmark")
                                        .font(.subheadline.weight(.semibold))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 5)
                                }
                            }
                        }
                        .padding(.top, 8)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 28)
            .padding(.top, 24)
            .padding(.bottom, 12)
        }
    }

    @ViewBuilder
    private var content: some View {
        if model.isLoading && model.songs.isEmpty {
            VStack(spacing: 10) {
                ForEach(0..<6, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                        .frame(height: 52)
                        .shimmer()
                }
            }
            .padding(.horizontal, 28)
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
                        .padding(.horizontal, 20)
                    }
                }
            }

            if !model.albums.isEmpty {
                HorizontalSection(title: "Albums") {
                    ForEach(model.albums) { album in
                        NavigationLink(value: DetailTarget.album(id: album.id, title: album.title)) {
                            MediaCard(item: album)
                        }
                        .buttonStyle(TactileButtonStyle(pressedScale: 0.97))
                    }
                }
            }

            if !model.singles.isEmpty {
                HorizontalSection(title: "Singles & EPs") {
                    ForEach(Array(model.singles.enumerated()), id: \.offset) { index, single in
                        MediaCard(item: single) {
                            player.setQueue(model.singles.map { $0.id }, startAt: index)
                        }
                        .onTapGesture {
                            player.setQueue(model.singles.map { $0.id }, startAt: index)
                        }
                    }
                }
            }
        }
    }
}
