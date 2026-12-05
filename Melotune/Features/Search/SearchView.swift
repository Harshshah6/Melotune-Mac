import SwiftUI

/// macOS Search view with live debounced search-as-you-type, multi-section All results, and history pills.
public struct SearchView: View {
    @Environment(AudioPlayer.self) private var player
    @State private var model = SearchViewModel()
    @State private var debounceTask: Task<Void, Never>?
    @FocusState private var isFieldFocused: Bool

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            searchBar
                .padding(.horizontal, 28)
                .padding(.vertical, 16)

            if model.isLoading {
                ProgressView("Searching…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if model.hasSearched {
                resultsView
            } else {
                historyView
            }
        }
        .navigationTitle("Search")
        .onAppear {
            isFieldFocused = true
            #if DEBUG
            // Debug-only: `-searchQuery <text>` populates the search screen so
            // documentation screenshots can be captured without typing.
            let args = ProcessInfo.processInfo.arguments
            if !model.hasSearched,
               let index = args.firstIndex(of: "-searchQuery"), index + 1 < args.count {
                Task { await model.submit(args[index + 1]) }
            }
            #endif
        }
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.medium))
                .foregroundStyle(.secondary)

            TextField("Search songs, albums, artists, playlists…", text: $model.query)
                .textFieldStyle(.plain)
                .font(.title3)
                .focused($isFieldFocused)
                .onSubmit {
                    debounceTask?.cancel()
                    Task { await model.submit() }
                }
                .onChange(of: model.query) { _, newValue in
                    debounceTask?.cancel()
                    let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.isEmpty {
                        model.reset()
                        return
                    }
                    debounceTask = Task {
                        try? await Task.sleep(for: .milliseconds(350))
                        guard !Task.isCancelled else { return }
                        await model.submit()
                    }
                }

            if !model.query.isEmpty {
                Button {
                    debounceTask?.cancel()
                    model.reset()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
    }

    @ViewBuilder
    private var historyView: some View {
        if model.history.isEmpty {
            ContentUnavailableView(
                "Search Melotune",
                systemImage: "magnifyingglass",
                description: Text("Discover millions of songs, albums, artists, and curated playlists.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("Recent Searches")
                            .font(.headline)
                        Spacer()
                        Button("Clear History") {
                            withAnimation(Theme.springSnappy) {
                                model.clearHistory()
                            }
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.accentColor)
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                        ForEach(model.history, id: \.self) { query in
                            Button {
                                model.query = query
                                Task { await model.submit(query) }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "clock.arrow.circlepath")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text(query)
                                        .font(.subheadline)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous), interactive: true)
                            }
                            .buttonStyle(TactileButtonStyle())
                        }
                    }
                }
                .padding(28)
            }
        }
    }

    private var resultsView: some View {
        VStack(spacing: 0) {
            Picker("Category", selection: $model.category) {
                ForEach(SearchCategory.allCases) { category in
                    Text(category.rawValue).tag(category)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 28)
            .padding(.bottom, 12)

            if model.category == .all {
                allCategoryResults
            } else if model.currentResults.isEmpty {
                ContentUnavailableView(
                    "No \(model.category.rawValue) Found",
                    systemImage: "magnifyingglass",
                    description: Text("Try searching with another keyword or switch category.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(model.currentResults.enumerated()), id: \.element.id) { index, item in
                            resultRow(item, index: index, category: model.category)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                }
            }
        }
    }

    @ViewBuilder
    private var allCategoryResults: some View {
        if model.songs.isEmpty && model.albums.isEmpty && model.artists.isEmpty && model.playlists.isEmpty {
            ContentUnavailableView(
                "No Results Found",
                systemImage: "questionmark.folder",
                description: Text("Try searching with a different keyword.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 28) {
                    if !model.songs.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            sectionHeader("Songs", target: .songs)
                            ForEach(Array(model.songs.prefix(5).enumerated()), id: \.element.id) { index, item in
                                TrackRow(index: nil, item: item, isPlaying: player.currentTrack?.id == item.id) {
                                    player.setQueue(model.songs.map { $0.id }, startAt: index)
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                    }

                    if !model.artists.isEmpty {
                        HorizontalSection(title: "Artists", onSeeMore: { model.category = .artists }) {
                            ForEach(model.artists) { artist in
                                NavigationLink(value: DetailTarget.artist(id: artist.id, title: artist.title)) {
                                    ArtistCard(item: artist)
                                }
                                .buttonStyle(TactileButtonStyle(pressedScale: 0.97))
                            }
                        }
                    }

                    if !model.albums.isEmpty {
                        HorizontalSection(title: "Albums", onSeeMore: { model.category = .albums }) {
                            ForEach(model.albums) { album in
                                NavigationLink(value: DetailTarget.album(id: album.id, title: album.title)) {
                                    MediaCard(item: album)
                                }
                                .buttonStyle(TactileButtonStyle(pressedScale: 0.97))
                            }
                        }
                    }

                    if !model.playlists.isEmpty {
                        HorizontalSection(title: "Playlists", onSeeMore: { model.category = .playlists }) {
                            ForEach(model.playlists) { playlist in
                                NavigationLink(value: DetailTarget.playlist(id: playlist.id, title: playlist.title)) {
                                    MediaCard(item: playlist)
                                }
                                .buttonStyle(TactileButtonStyle(pressedScale: 0.97))
                            }
                        }
                    }
                }
                .padding(.vertical, 12)
                .padding(.bottom, 24)
            }
        }
    }

    private func sectionHeader(_ title: String, target: SearchCategory) -> some View {
        HStack {
            Text(title)
                .font(.title2.weight(.bold))
            Spacer()
            Button("See All") {
                withAnimation(Theme.springSnappy) {
                    model.category = target
                }
            }
            .buttonStyle(.plain)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.accentColor)
        }
        .padding(.horizontal, 28)
    }

    @ViewBuilder
    private func resultRow(_ item: MediaItemModel, index: Int, category: SearchCategory) -> some View {
        switch category {
        case .all, .songs:
            TrackRow(index: nil, item: item, isPlaying: player.currentTrack?.id == item.id) {
                player.setQueue(model.songs.map { $0.id }, startAt: index)
            }
        case .albums:
            NavigationLink(value: DetailTarget.album(id: item.id, title: item.title)) {
                SearchLinkRow(item: item, circular: false)
            }
            .buttonStyle(TactileButtonStyle(pressedScale: 0.99))
        case .artists:
            NavigationLink(value: DetailTarget.artist(id: item.id, title: item.title)) {
                SearchLinkRow(item: item, circular: true)
            }
            .buttonStyle(TactileButtonStyle(pressedScale: 0.99))
        case .playlists:
            NavigationLink(value: DetailTarget.playlist(id: item.id, title: item.title)) {
                SearchLinkRow(item: item, circular: false)
            }
            .buttonStyle(TactileButtonStyle(pressedScale: 0.99))
        }
    }
}

private struct SearchLinkRow: View {
    let item: MediaItemModel
    let circular: Bool
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 14) {
            RemoteImage(urlString: item.image, cornerRadius: circular ? 24 : Theme.cornerSmall)
                .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                if !item.subtitle.isEmpty {
                    Text(item.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous)
                .fill(isHovered ? Color.primary.opacity(0.07) : Color.primary.opacity(0.03))
        )
        .onHover { hovering in
            withAnimation(Theme.springSnappy) {
                isHovered = hovering
            }
        }
    }
}
