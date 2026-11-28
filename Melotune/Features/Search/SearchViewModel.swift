import Foundation
import Observation

/// Search state for macOS Melotune.
@Observable
@MainActor
public final class SearchViewModel {
    public var query = ""
    public var category: SearchCategory = .songs

    public private(set) var songs: [MediaItemModel] = []
    public private(set) var albums: [MediaItemModel] = []
    public private(set) var artists: [MediaItemModel] = []
    public private(set) var playlists: [MediaItemModel] = []
    public private(set) var isLoading = false
    public private(set) var hasSearched = false

    public var history: [String] { Preferences.shared.searchHistory }

    public init() {}

    public var currentResults: [MediaItemModel] {
        switch category {
        case .all, .songs: return songs
        case .albums: return albums
        case .artists: return artists
        case .playlists: return playlists
        }
    }

    public func submit(_ text: String? = nil) async {
        if let text { query = text }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        Preferences.shared.addSearchQuery(trimmed)
        isLoading = true
        hasSearched = true
        defer { isLoading = false }

        guard let response = try? await ApiClient.shared.globalSearch(trimmed),
              response.success == true, let data = response.data else { return }

        songs = (data.songs?.results ?? []).map { result in
            MediaItemModel(
                id: result.id,
                title: result.displayTitle,
                subtitle: [result.primaryArtists, result.singers, result.album]
                    .compactMap { $0 }.first { !$0.isEmpty } ?? "",
                image: result.artworkURL
            )
        }
        albums = (data.albums?.results ?? []).map { result in
            MediaItemModel(id: result.id, title: result.displayTitle, subtitle: result.artist ?? "", image: result.artworkURL)
        }
        artists = (data.artists?.results ?? []).map { result in
            MediaItemModel(id: result.id, title: result.displayTitle, subtitle: result.description ?? "", image: result.artworkURL)
        }
        playlists = (data.playlists?.results ?? []).map { result in
            MediaItemModel(id: result.id, title: result.displayTitle, subtitle: result.description ?? "", image: result.artworkURL)
        }
    }

    public func clearHistory() {
        Preferences.shared.clearSearchHistory()
    }

    public func reset() {
        query = ""
        hasSearched = false
    }
}
