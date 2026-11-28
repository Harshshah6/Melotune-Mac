import Foundation

public final class ApiClient: @unchecked Sendable {
    public static let shared = ApiClient()

    private let session: URLSession
    private let decoder = JSONDecoder()

    public static let baseURL = "https://melotune.harshbits.com/api/"
    public static let searchURL = baseURL + "search"
    public static let songsURL = baseURL + "songs"
    public static let albumsURL = baseURL + "albums"
    public static let artistsURL = baseURL + "artists"
    public static let playlistsURL = baseURL + "playlists"
    public static let contributorsURL = "https://androsketchui.vercel.app/api/github/harshshah6/saavnmp3-android/contributors"

    public enum SortBy: String, Sendable {
        case popularity, latest, alphabetical
    }

    public enum SortOrder: String, Sendable {
        case asc, desc
    }

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 40
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    // MARK: - Search

    public func globalSearch(_ query: String) async throws -> GlobalSearch {
        try await get(Self.searchURL, params: ["query": query])
    }

    public func searchSongs(_ query: String, page: Int? = nil, limit: Int? = nil) async throws -> SongSearch {
        try await get(Self.searchURL + "/songs", params: params(page: page, limit: limit, query: query))
    }

    public func searchAlbums(_ query: String, page: Int? = nil, limit: Int? = nil) async throws -> AlbumsSearch {
        try await get(Self.searchURL + "/albums", params: params(page: page, limit: limit, query: query))
    }

    public func searchArtists(_ query: String, page: Int? = nil, limit: Int? = nil) async throws -> ArtistsSearch {
        try await get(Self.searchURL + "/artists", params: params(page: page, limit: limit, query: query))
    }

    public func searchPlaylists(_ query: String, page: Int? = nil, limit: Int? = nil) async throws -> PlaylistsSearch {
        try await get(Self.searchURL + "/playlists", params: params(page: page, limit: limit, query: query))
    }

    // MARK: - Songs

    public func retrieveSongsByIds(_ ids: String) async throws -> SongResponse {
        try await get(Self.songsURL, params: ["ids": ids])
    }

    public func retrieveSongByLink(_ link: String) async throws -> SongResponse {
        try await get(Self.songsURL, params: ["link": link])
    }

    public func retrieveSongById(_ id: String, lyrics: Bool? = nil) async throws -> SongResponse {
        var p: [String: String] = [:]
        if let lyrics { p["lyrics"] = lyrics ? "true" : "false" }
        return try await get("\(Self.songsURL)/\(id)", params: p)
    }

    public func retrieveLyricsById(_ id: String) async throws -> LyricsSearch {
        try await get("\(Self.songsURL)/\(id)/lyrics", params: [:])
    }

    public func retrieveSongSuggestions(_ id: String, limit: Int? = nil) async throws -> SongResponse {
        var p: [String: String] = [:]
        if let limit { p["limit"] = String(limit) }
        return try await get("\(Self.songsURL)/\(id)/suggestions", params: p)
    }

    // MARK: - Albums

    public func retrieveAlbumById(_ id: String) async throws -> AlbumSearch {
        try await get(Self.albumsURL, params: ["id": id])
    }

    public func retrieveAlbumByLink(_ link: String) async throws -> AlbumSearch {
        try await get(Self.albumsURL, params: ["link": link])
    }

    // MARK: - Artists

    public func retrieveArtistById(
        _ id: String,
        page: Int? = nil,
        songCount: Int? = nil,
        albumCount: Int? = nil,
        sortBy: SortBy? = nil,
        sortOrder: SortOrder? = nil
    ) async throws -> ArtistSearch {
        var p: [String: String] = [:]
        if let page { p["page"] = String(page) }
        if let songCount { p["songCount"] = String(songCount) }
        if let albumCount { p["albumCount"] = String(albumCount) }
        if let sortBy { p["sortBy"] = sortBy.rawValue }
        if let sortOrder { p["sortOrder"] = sortOrder.rawValue }
        return try await get("\(Self.artistsURL)/\(id)", params: p)
    }

    public func retrieveArtistSongs(
        _ id: String,
        page: Int = 0,
        sortBy: SortBy? = nil,
        sortOrder: SortOrder? = nil
    ) async throws -> ArtistAllSongs {
        var p: [String: String] = ["page": String(page < 0 ? 0 : page)]
        if let sortBy { p["sortBy"] = sortBy.rawValue }
        if let sortOrder { p["sortOrder"] = sortOrder.rawValue }
        return try await get("\(Self.artistsURL)/\(id)/songs", params: p)
    }

    public func retrieveArtistAlbums(
        _ id: String,
        page: Int = 0,
        sortBy: SortBy? = nil,
        sortOrder: SortOrder? = nil
    ) async throws -> ArtistAllAlbum {
        var p: [String: String] = ["page": String(page < 0 ? 0 : page)]
        if let sortBy { p["sortBy"] = sortBy.rawValue }
        if let sortOrder { p["sortOrder"] = sortOrder.rawValue }
        return try await get("\(Self.artistsURL)/\(id)/albums", params: p)
    }

    // MARK: - Playlists

    public func retrievePlaylistById(_ id: String, page: Int? = nil, limit: Int? = nil) async throws -> PlaylistSearch {
        var p: [String: String] = ["id": id]
        if let page { p["page"] = String(page) }
        if let limit { p["limit"] = String(limit) }
        return try await get(Self.playlistsURL, params: p)
    }

    public func retrievePlaylistByLink(_ link: String, page: Int? = nil, limit: Int? = nil) async throws -> PlaylistSearch {
        var p: [String: String] = ["link": link]
        if let page { p["page"] = String(page) }
        if let limit { p["limit"] = String(limit) }
        return try await get(Self.playlistsURL, params: p)
    }

    // MARK: - Contributors

    public func contributors() async throws -> Contributors {
        guard let url = URL(string: Self.contributorsURL) else {
            throw ApiError.invalidURL(Self.contributorsURL)
        }
        return try await get(url)
    }

    // MARK: - Transport

    private func params(page: Int?, limit: Int?, query: String) -> [String: String] {
        var p: [String: String] = ["query": query]
        if let page { p["page"] = String(page) }
        if let limit { p["limit"] = String(limit) }
        return p
    }

    private func get<T: Decodable>(_ urlString: String, params: [String: String]) async throws -> T {
        guard var components = URLComponents(string: urlString) else {
            throw ApiError.invalidURL(urlString)
        }
        if !params.isEmpty {
            components.queryItems = params
                .sorted { $0.key < $1.key }
                .map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        return try await get(components.url ?? URL(string: urlString)!)
    }

    private static var isOfflineMode: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-offlineMode")
        #else
        return false
        #endif
    }

    private func get<T: Decodable>(_ url: URL) async throws -> T {
        if Self.isOfflineMode {
            if let cached = ResponseCache.shared.data(for: url),
               let value = try? decoder.decode(T.self, from: cached) {
                return value
            }
            throw ApiError.noResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Melotune-Mac/1.0", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        do {
            let (body, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw ApiError.noResponse
            }
            guard (200..<300).contains(http.statusCode) else {
                throw ApiError.badStatus(http.statusCode)
            }
            data = body
        } catch {
            if let cached = ResponseCache.shared.data(for: url),
               let value = try? decoder.decode(T.self, from: cached) {
                return value
            }
            throw error
        }

        do {
            let value = try decoder.decode(T.self, from: data)
            ResponseCache.shared.store(data, for: url)
            return value
        } catch {
            throw ApiError.decoding(error)
        }
    }
}

public enum ApiError: LocalizedError {
    case invalidURL(String)
    case noResponse
    case badStatus(Int)
    case decoding(Error)

    public var errorDescription: String? {
        switch self {
        case .invalidURL(let url): return "Invalid URL: \(url)"
        case .noResponse: return "No response from server"
        case .badStatus(let code): return "Server returned status \(code)"
        case .decoding(let error): return "Could not read response: \(error.localizedDescription)"
        }
    }
}
