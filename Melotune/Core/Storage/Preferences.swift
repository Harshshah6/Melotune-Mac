import Foundation
import Observation

/// Native macOS preferences store keeping all logical keys and clean Apple defaults.
@Observable
@MainActor
public final class Preferences {
    public static let shared = Preferences()

    private enum Key {
        static let trackQuality = "track_quality"
        static let homeLanguage = "home_language_filter"
        static let isAutoplayEnabled = "autoplay_recommendations"
        static let playInBackground = "play_in_background"
        static let highQualityTrack = "high_quality_track"
        static let storeInCache = "store_in_cache"
        static let explicitContent = "explicit"
        static let theme = "theme" // "system", "dark", "light"
        static let showMenuBarExtra = "show_menu_bar_extra"
        static let eqEnabled = "eq_enabled"
        static let eqPreset = "eq_preset"
        static let eqBands = "eq_bands"

        static let likedSongs = "user_liked_songs"
        static let recentlyPlayed = "user_recently_played_songs"
        static let savedLibraries = "saved_libraries"
        static let searchHistory = "queries"
        static let lastArtistId = "last_played_artist_id"
        static let lastArtistName = "last_played_artist_name"
    }

    private let defaults = UserDefaults.standard
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private static let maxHistory = 10
    private static let maxRecentlyPlayed = 40

    // Settings
    public var trackQuality: String { didSet { defaults.set(trackQuality, forKey: Key.trackQuality) } }
    public var homeLanguage: String { didSet { defaults.set(homeLanguage, forKey: Key.homeLanguage) } }
    public var isAutoplayEnabled: Bool { didSet { defaults.set(isAutoplayEnabled, forKey: Key.isAutoplayEnabled) } }
    public var playInBackground: Bool { didSet { defaults.set(playInBackground, forKey: Key.playInBackground) } }
    public var highQualityTrack: Bool { didSet { defaults.set(highQualityTrack, forKey: Key.highQualityTrack) } }
    public var storeInCache: Bool { didSet { defaults.set(storeInCache, forKey: Key.storeInCache) } }
    public var explicitContent: Bool { didSet { defaults.set(explicitContent, forKey: Key.explicitContent) } }
    public var theme: String { didSet { defaults.set(theme, forKey: Key.theme) } }
    public var showMenuBarExtra: Bool { didSet { defaults.set(showMenuBarExtra, forKey: Key.showMenuBarExtra) } }

    // Equalizer
    public var eqEnabled: Bool { didSet { defaults.set(eqEnabled, forKey: Key.eqEnabled) } }
    public var eqPreset: String { didSet { defaults.set(eqPreset, forKey: Key.eqPreset) } }
    public var eqBands: [Float] { didSet { defaults.set(eqBands, forKey: Key.eqBands) } }

    // Collections
    public private(set) var recentlyPlayed: [SavedLibrary.SavedSong] { didSet { persist(recentlyPlayed, Key.recentlyPlayed) } }
    public private(set) var likedSongs: [SavedLibrary.SavedSong] { didSet { persist(likedSongs, Key.likedSongs) } }
    public var savedLibraries: [SavedLibrary] { didSet { persist(savedLibraries, Key.savedLibraries) } }
    public private(set) var searchHistory: [String] { didSet { defaults.set(searchHistory, forKey: Key.searchHistory) } }

    public var lastPlayedArtistId: String? { didSet { defaults.set(lastPlayedArtistId, forKey: Key.lastArtistId) } }
    public var lastPlayedArtistName: String? { didSet { defaults.set(lastPlayedArtistName, forKey: Key.lastArtistName) } }

    private init() {
        let d = UserDefaults.standard
        trackQuality = d.string(forKey: Key.trackQuality) ?? "320kbps"
        homeLanguage = d.string(forKey: Key.homeLanguage) ?? "All"
        isAutoplayEnabled = d.object(forKey: Key.isAutoplayEnabled) as? Bool ?? true
        playInBackground = d.object(forKey: Key.playInBackground) as? Bool ?? true
        highQualityTrack = d.object(forKey: Key.highQualityTrack) as? Bool ?? true
        storeInCache = d.object(forKey: Key.storeInCache) as? Bool ?? true
        explicitContent = d.object(forKey: Key.explicitContent) as? Bool ?? true
        theme = d.string(forKey: Key.theme) ?? "system"
        showMenuBarExtra = d.object(forKey: Key.showMenuBarExtra) as? Bool ?? true

        eqEnabled = d.bool(forKey: Key.eqEnabled)
        eqPreset = d.string(forKey: Key.eqPreset) ?? "Flat"
        if let storedBands = d.array(forKey: Key.eqBands) as? [Float], storedBands.count == 10 {
            eqBands = storedBands
        } else {
            eqBands = Array(repeating: 0.0, count: 10)
        }

        recentlyPlayed = Self.load([SavedLibrary.SavedSong].self, from: d.string(forKey: Key.recentlyPlayed)) ?? []
        likedSongs = Self.load([SavedLibrary.SavedSong].self, from: d.string(forKey: Key.likedSongs)) ?? []
        savedLibraries = Self.load([SavedLibrary].self, from: d.string(forKey: Key.savedLibraries)) ?? []
        searchHistory = d.stringArray(forKey: Key.searchHistory) ?? []
        lastPlayedArtistId = d.string(forKey: Key.lastArtistId)
        lastPlayedArtistName = d.string(forKey: Key.lastArtistName)
    }

    // MARK: - Recently Played

    public func addRecentlyPlayed(_ song: SavedLibrary.SavedSong, artistId: String? = nil, artistName: String? = nil) {
        guard !song.id.isEmpty else { return }
        var list = recentlyPlayed.filter { $0.id != song.id }
        list.insert(song, at: 0)
        if list.count > Self.maxRecentlyPlayed {
            list = Array(list.prefix(Self.maxRecentlyPlayed))
        }
        recentlyPlayed = list
        if let artistId, !artistId.isEmpty { lastPlayedArtistId = artistId }
        if let artistName, !artistName.isEmpty { lastPlayedArtistName = artistName }
    }

    // MARK: - Liked Songs

    public func isSongLiked(_ id: String?) -> Bool {
        guard let id else { return false }
        return likedSongs.contains { $0.id == id }
    }

    @discardableResult
    public func toggleLikedSong(_ song: SavedLibrary.SavedSong) -> Bool {
        if let index = likedSongs.firstIndex(where: { $0.id == song.id }) {
            likedSongs.remove(at: index)
            return false
        }
        likedSongs.insert(song, at: 0)
        return true
    }

    // MARK: - Playlists

    public func createPlaylist(name: String) -> SavedLibrary {
        let id = "#" + String(Int(Date().timeIntervalSince1970 * 1000))
        let lib = SavedLibrary(
            id: id,
            isCreatedByUser: true,
            isAlbum: false,
            name: name,
            image: "",
            description: "Created on " + DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short),
            songs: []
        )
        savedLibraries.insert(lib, at: 0)
        return lib
    }

    public func addLibrary(_ library: SavedLibrary) {
        var list = savedLibraries
        if let index = list.firstIndex(where: { $0.id == library.id }) {
            list[index] = library
        } else {
            list.insert(library, at: 0)
        }
        savedLibraries = list
    }

    public func removeLibrary(id: String) {
        savedLibraries.removeAll { $0.id == id }
    }

    public func addSongToPlaylist(playlistId: String, song: SavedLibrary.SavedSong) {
        guard let index = savedLibraries.firstIndex(where: { $0.id == playlistId }) else { return }
        var lib = savedLibraries[index]
        if !lib.songs.contains(where: { $0.id == song.id }) {
            lib.songs.append(song)
            if lib.image.isEmpty, !song.image.isEmpty {
                lib.image = song.image
            }
            savedLibraries[index] = lib
        }
    }

    public func removeSongFromPlaylist(playlistId: String, songId: String) {
        guard let index = savedLibraries.firstIndex(where: { $0.id == playlistId }) else { return }
        var lib = savedLibraries[index]
        lib.songs.removeAll { $0.id == songId }
        savedLibraries[index] = lib
    }

    // MARK: - Search History

    public func addSearchQuery(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var history = searchHistory.filter { $0.caseInsensitiveCompare(trimmed) != .orderedSame }
        history.insert(trimmed, at: 0)
        if history.count > Self.maxHistory {
            history = Array(history.prefix(Self.maxHistory))
        }
        searchHistory = history
    }

    public func clearSearchHistory() {
        searchHistory = []
    }

    // MARK: - Helpers

    private func persist<T: Encodable>(_ value: T, _ key: String) {
        guard let data = try? encoder.encode(value), let json = String(data: data, encoding: .utf8) else {
            defaults.removeObject(forKey: key)
            return
        }
        defaults.set(json, forKey: key)
    }

    private static func load<T: Decodable>(_ type: T.Type, from json: String?) -> T? {
        guard let json, let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
