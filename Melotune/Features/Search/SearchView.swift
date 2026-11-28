import SwiftUI

/// macOS Search view with category picker, history tags, and responsive results.
public struct SearchView: View {
    @Environment(AudioPlayer.self) private var player
    @State private var model = SearchViewModel()
    @FocusState private var isFieldFocused: Bool

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            searchBar
                .padding(.horizontal, 24)
                .padding(.vertical, 16)

            Divider()

            if model.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if model.hasSearched {
                resultsView
            } else {
                historyView
            }
        }
        .navigationTitle("Search")
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("Search songs, albums, artists, playlists…", text: $model.query)
                .textFieldStyle(.plain)
                .font(.body)
                .focused($isFieldFocused)
                .onSubmit {
                    Task { await model.submit() }
                }

            if !model.query.isEmpty {
                Button {
                    model.reset()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
    }

    @ViewBuilder
    private var historyView: some View {
        if model.history.isEmpty {
            ContentUnavailableView("Search Melotune", systemImage: "magnifyingglass", description: Text("Discover millions of songs, albums, and playlists."))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Recent Searches")
                        .font(.headline)
                    Spacer()
                    Button("Clear History") {
                        model.clearHistory()
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(model.history, id: \.self) { query in
                            Button {
                                model.query = query
                                Task { await model.submit(query) }
                            } label: {
                                HStack {
                                    Image(systemName: "clock.arrow.circlepath")
                                        .foregroundStyle(.secondary)
                                    Text(query)
                                        .font(.body)
                                    Spacer()
                                    Image(systemName: "arrow.up.left")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24)
                }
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
            .padding(.horizontal, 24)
            .padding(.vertical, 12)

            if model.currentResults.isEmpty {
                ContentUnavailableView("No Results Found", systemImage: "questionmark.folder", description: Text("Try searching with a different term or category."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(model.currentResults.enumerated()), id: \.element.id) { index, item in
                            resultRow(item, index: index)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                }
            }
        }
    }

    @ViewBuilder
    private func resultRow(_ item: MediaItemModel, index: Int) -> some View {
        switch model.category {
        case .all, .songs:
            TrackRow(index: nil, item: item, isPlaying: player.currentTrack?.id == item.id) {
                player.setQueue(model.songs.map { $0.id }, startAt: index)
            }
        case .albums:
            NavigationLink(value: DetailTarget.album(id: item.id, title: item.title)) {
                itemRow(item, icon: "square.stack")
            }
            .buttonStyle(.plain)
        case .artists:
            NavigationLink(value: DetailTarget.artist(id: item.id, title: item.title)) {
                itemRow(item, icon: "person.circle", circular: true)
            }
            .buttonStyle(.plain)
        case .playlists:
            NavigationLink(value: DetailTarget.playlist(id: item.id, title: item.title)) {
                itemRow(item, icon: "music.note.list")
            }
            .buttonStyle(.plain)
        }
    }

    private func itemRow(_ item: MediaItemModel, icon: String, circular: Bool = false) -> some View {
        HStack(spacing: 14) {
            RemoteImage(urlString: item.image, cornerRadius: circular ? 22 : Theme.cornerSmall)
                .frame(width: 44, height: 44)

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
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous)
                .fill(Color.primary.opacity(0.04))
        )
    }
}
