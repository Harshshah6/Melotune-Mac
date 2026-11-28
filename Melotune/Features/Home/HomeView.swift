import SwiftUI

/// macOS Home view featuring language chips and horizontal music carousels.
public struct HomeView: View {
    @Environment(AudioPlayer.self) private var player
    @State private var model = HomeViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 32) {
                languageChips
                sections
            }
            .padding(.vertical, 20)
        }
        .navigationTitle("Home")
        .task {
            if !model.hasData {
                await model.refresh()
            }
        }
    }

    private var languageChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(HomeLanguage.allCases) { language in
                    let isSelected = (model.language == language)
                    Button {
                        guard model.language != language else { return }
                        model.language = language
                        Task { await model.refresh() }
                    } label: {
                        Text(language.rawValue)
                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? Color.white : Color.primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .background(
                        Capsule()
                            .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.08))
                    )
                }
            }
            .padding(.horizontal, 24)
        }
    }

    @ViewBuilder
    private var sections: some View {
        if !model.recentlyPlayed.isEmpty {
            songRow("Recently Played", items: model.recentlyPlayed)
        }

        if model.isLoading && !model.hasData {
            loadingPlaceholder
        } else {
            if !model.recommended.isEmpty {
                songRow(model.recommendedTitle, subtitle: model.recommendedSubtitle, items: model.recommended)
            }

            if !model.popularSongs.isEmpty {
                songRow("Popular Songs", items: model.popularSongs)
            }

            if !model.popularArtists.isEmpty {
                HorizontalSection(title: "Popular Artists") {
                    ForEach(model.popularArtists) { artist in
                        NavigationLink(value: DetailTarget.artist(id: artist.id, title: artist.title)) {
                            ArtistCard(item: artist)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if !model.popularAlbums.isEmpty {
                HorizontalSection(title: "Popular Albums") {
                    ForEach(model.popularAlbums) { album in
                        NavigationLink(value: DetailTarget.album(id: album.id, title: album.title)) {
                            MediaCard(item: album)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if !model.playlists.isEmpty {
                HorizontalSection(title: "Playlists") {
                    ForEach(model.playlists) { list in
                        NavigationLink(value: DetailTarget.playlist(id: list.id, title: list.title)) {
                            MediaCard(item: list)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func songRow(_ title: String, subtitle: String? = nil, items: [MediaItemModel]) -> some View {
        HorizontalSection(title: title, subtitle: subtitle) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                MediaCard(item: item) {
                    player.setQueue(items.map { $0.id }, startAt: index)
                }
                .onTapGesture {
                    player.setQueue(items.map { $0.id }, startAt: index)
                }
            }
        }
    }

    private var loadingPlaceholder: some View {
        HorizontalSection(title: "Discovering music…") {
            ForEach(0..<6, id: \.self) { _ in
                VStack(alignment: .leading, spacing: 8) {
                    RoundedRectangle(cornerRadius: Theme.corner)
                        .fill(Color.primary.opacity(0.06))
                        .frame(width: 160, height: 160)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.primary.opacity(0.06))
                        .frame(width: 120, height: 14)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.primary.opacity(0.06))
                        .frame(width: 80, height: 10)
                }
            }
        }
    }
}
