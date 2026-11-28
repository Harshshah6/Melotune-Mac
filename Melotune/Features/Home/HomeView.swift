import SwiftUI

/// macOS Home view featuring animated Liquid Glass language pills, spotlight hero banner, and carousels.
public struct HomeView: View {
    @Environment(AudioPlayer.self) private var player
    @State private var model = HomeViewModel()
    @Namespace private var langNamespace

    public init() {}

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 30) {
                languageChips

                if model.isLoading && !model.hasData {
                    loadingPlaceholder
                } else {
                    if let spotlight = spotlightItem {
                        heroSpotlight(spotlight)
                    }
                    sections
                }
            }
            .padding(.vertical, 20)
            .padding(.bottom, 16)
        }
        .navigationTitle("Home")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await model.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Refresh Home")
                .disabled(model.isLoading)
            }
        }
        .task {
            if !model.hasData {
                await model.refresh()
            }
        }
    }

    private var spotlightItem: (item: MediaItemModel, queue: [String], index: Int, badge: String)? {
        if let first = model.recommended.first {
            return (first, model.recommended.map { $0.id }, 0, model.recommendedTitle.uppercased())
        }
        if let first = model.popularSongs.first {
            return (first, model.popularSongs.map { $0.id }, 0, "TRENDING NOW")
        }
        return nil
    }

    private func heroSpotlight(_ spotlight: (item: MediaItemModel, queue: [String], index: Int, badge: String)) -> some View {
        ZStack(alignment: .leading) {
            // Blurred ambient artwork fill inside the hero card
            RemoteImage(urlString: spotlight.item.image, cornerRadius: Theme.cornerLarge)
                .frame(height: 220)
                .frame(maxWidth: .infinity)
                .blur(radius: 55)
                .saturation(1.3)
                .opacity(0.45)
                .overlay(
                    LinearGradient(
                        colors: [Color.black.opacity(0.45), Color.black.opacity(0.15)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous))

            HStack(spacing: 24) {
                RemoteImage(urlString: spotlight.item.image, cornerRadius: Theme.corner)
                    .frame(width: 172, height: 172)
                    .shadow(color: .black.opacity(0.35), radius: 16, y: 8)

                VStack(alignment: .leading, spacing: 8) {
                    Text(spotlight.badge)
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(Color.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.16), in: Capsule())

                    Text(spotlight.item.title)
                        .font(.system(size: 28, weight: .bold))
                        .lineLimit(2)

                    if !spotlight.item.subtitle.isEmpty {
                        Text(spotlight.item.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    HStack(spacing: 12) {
                        Button {
                            player.setQueue(spotlight.queue, startAt: spotlight.index)
                        } label: {
                            Label("Play Now", systemImage: "play.fill")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 9)
                                .background(Color.accentColor, in: Capsule())
                        }
                        .buttonStyle(TactileButtonStyle())

                        GlassButton {
                            player.isShuffleEnabled = true
                            player.setQueue(spotlight.queue.shuffled(), startAt: 0)
                        } label: {
                            Label("Shuffle Mix", systemImage: "shuffle")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 5)
                        }
                    }
                    .padding(.top, 6)
                }

                Spacer()
            }
            .padding(24)
        }
        .frame(height: 220)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous))
        .padding(.horizontal, 28)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var languageChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(HomeLanguage.allCases) { language in
                    let isSelected = (model.language == language)
                    Button {
                        guard model.language != language else { return }
                        withAnimation(Theme.springSnappy) {
                            model.language = language
                        }
                        Task { await model.refresh() }
                    } label: {
                        Text(language.rawValue)
                            .font(.subheadline.weight(isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? Color.white : Color.primary.opacity(0.85))
                            .padding(.horizontal, 15)
                            .padding(.vertical, 7)
                            .background {
                                if isSelected {
                                    Capsule()
                                        .fill(Color.accentColor)
                                        .matchedGeometryEffect(id: "ActiveLangChip", in: langNamespace)
                                } else {
                                    Capsule()
                                        .fill(Color.primary.opacity(0.07))
                                }
                            }
                    }
                    .buttonStyle(TactileButtonStyle(pressedScale: 0.94))
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 2)
        }
    }

    @ViewBuilder
    private var sections: some View {
        if !model.recentlyPlayed.isEmpty {
            songRow("Recently Played", items: model.recentlyPlayed)
        }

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
                    .buttonStyle(TactileButtonStyle(pressedScale: 0.97))
                }
            }
        }

        if !model.popularAlbums.isEmpty {
            HorizontalSection(title: "Popular Albums") {
                ForEach(model.popularAlbums) { album in
                    NavigationLink(value: DetailTarget.album(id: album.id, title: album.title)) {
                        MediaCard(item: album)
                    }
                    .buttonStyle(TactileButtonStyle(pressedScale: 0.97))
                }
            }
        }

        if !model.playlists.isEmpty {
            HorizontalSection(title: "Curated Playlists") {
                ForEach(model.playlists) { list in
                    NavigationLink(value: DetailTarget.playlist(id: list.id, title: list.title)) {
                        MediaCard(item: list)
                    }
                    .buttonStyle(TactileButtonStyle(pressedScale: 0.97))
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
        VStack(alignment: .leading, spacing: 28) {
            RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous)
                .fill(Color.primary.opacity(0.06))
                .frame(height: 220)
                .shimmer()
                .padding(.horizontal, 28)

            ForEach(0..<2, id: \.self) { _ in
                HorizontalSection(title: "Discovering music…") {
                    ForEach(0..<6, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 8) {
                            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                                .fill(Color.primary.opacity(0.07))
                                .frame(width: 166, height: 166)
                                .shimmer()
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.primary.opacity(0.07))
                                .frame(width: 120, height: 14)
                                .shimmer()
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.primary.opacity(0.06))
                                .frame(width: 80, height: 10)
                                .shimmer()
                        }
                    }
                }
            }
        }
    }
}
