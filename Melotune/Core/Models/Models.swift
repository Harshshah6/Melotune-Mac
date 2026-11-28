import Foundation

// MARK: - Shared Primitives

public struct JImage: Codable, Sendable {
    public let quality: String?
    public let url: String?

    public init(quality: String? = nil, url: String? = nil) {
        self.quality = quality
        self.url = url
    }
}

public struct JDownloadUrl: Codable, Sendable {
    public let quality: String?
    public let url: String?

    public init(quality: String? = nil, url: String? = nil) {
        self.quality = quality
        self.url = url
    }
}

public struct ArtistEntry: Codable, Sendable {
    public let id: String?
    public let name: String?
    public let url: String?
    public let role: String?
    public let type: String?
    public let image: [JImage]?

    public init(id: String? = nil, name: String? = nil, url: String? = nil, role: String? = nil, type: String? = nil, image: [JImage]? = nil) {
        self.id = id
        self.name = name
        self.url = url
        self.role = role
        self.type = type
        self.image = image
    }
}

public struct ArtistSet: Codable, Sendable {
    public let primary: [ArtistEntry]?
    public let featured: [ArtistEntry]?
    public let all: [ArtistEntry]?

    public init(primary: [ArtistEntry]? = nil, featured: [ArtistEntry]? = nil, all: [ArtistEntry]? = nil) {
        self.primary = primary
        self.featured = featured
        self.all = all
    }
}

// MARK: - Song Model

public struct Song: Codable, Identifiable, Sendable {
    public let id: String?
    public let name: String?
    public let type: String?
    public let year: String?
    public let releaseDate: String?
    public let duration: Double?
    public let label: String?
    public let explicitContent: Bool?
    public let playCount: Int?
    public let language: String?
    public let hasLyrics: Bool?
    public let lyricsId: String?
    public let lyrics: Lyrics?
    public let url: String?
    public let copyright: String?
    public let album: AlbumRef?
    public let artists: ArtistSet?
    public let image: [JImage]?
    public let downloadUrl: [JDownloadUrl]?

    public var displayName: String { HtmlText.parse(name) }
    public var artworkURL: String? { image?.last?.url }
    public var displayArtists: String {
        var seen = Set<String>()
        var unique: [String] = []
        let source = (artists?.primary ?? []) + (artists?.all ?? [])
        for artist in source {
            if let raw = artist.name {
                let parsed = HtmlText.parse(raw).trimmingCharacters(in: .whitespacesAndNewlines)
                if !parsed.isEmpty, seen.insert(parsed.lowercased()).inserted {
                    unique.append(parsed)
                }
            }
        }
        return unique.joined(separator: ", ")
    }

    public struct Lyrics: Codable, Sendable {
        public let lyrics: String?
        public let copyright: String?
        public let snippet: String?

        public init(lyrics: String? = nil, copyright: String? = nil, snippet: String? = nil) {
            self.lyrics = lyrics
            self.copyright = copyright
            self.snippet = snippet
        }
    }

    public struct AlbumRef: Codable, Sendable {
        public let id: String?
        public let name: String?
        public let url: String?

        public init(id: String? = nil, name: String? = nil, url: String? = nil) {
            self.id = id
            self.name = name
            self.url = url
        }
    }
}

// MARK: - Song API Responses

public struct SongResponse: Codable, Sendable {
    public let success: Bool?
    public let data: [Song]?

    public init(success: Bool? = nil, data: [Song]? = nil) {
        self.success = success
        self.data = data
    }
}

public struct SongSearch: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let total: Int?
        public let start: Int?
        public let results: [Song]?
    }
}

public struct LyricsSearch: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let lyrics: String?
        public let copyright: String?
        public let snippet: String?
    }
}

// MARK: - Albums

public struct AlbumsSearch: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let total: Int?
        public let start: Int?
        public let results: [Result]?
    }

    public struct Result: Codable, Sendable {
        public let id: String?
        public let name: String?
        public let description: String?
        public let url: String?
        public let year: Int?
        public let type: String?
        public let playCount: Int?
        public let language: String?
        public let explicitContent: Bool?
        public let artists: ArtistSet?
        public let image: [JImage]?

        public var displayName: String { HtmlText.parse(name) }
        public var artworkURL: String? { image?.last?.url }
    }
}

public struct AlbumSearch: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let id: String?
        public let name: String?
        public let url: String?
        public let description: String?
        public let year: Int?
        public let playCount: Int?
        public let language: String?
        public let explicitContent: Bool?
        public let artists: ArtistSet?
        public let image: [JImage]?
        public let songs: [Song]?

        public var displayName: String { HtmlText.parse(name) }
        public var artworkURL: String? { image?.last?.url }
    }
}

// MARK: - Artists

public struct ArtistsSearch: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let total: Int?
        public let start: Int?
        public let results: [Result]?
    }

    public struct Result: Codable, Sendable {
        public let id: String?
        public let name: String?
        public let role: String?
        public let type: String?
        public let url: String?
        public let image: [JImage]?

        public var displayName: String { HtmlText.parse(name) }
        public var artworkURL: String? { image?.last?.url }
    }
}

public struct ArtistSearch: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let id: String?
        public let name: String?
        public let url: String?
        public let type: String?
        public let followerCount: Int?
        public let fanCount: Int?
        public let isVerified: Bool?
        public let dominantLanguage: String?
        public let dominantType: String?
        public let bio: [Bio]?
        public let image: [JImage]?
        public let topSongs: [Song]?
        public let topAlbums: [AlbumsSearch.Result]?
        public let singles: [Song]?

        public var displayName: String { HtmlText.parse(name) }
        public var artworkURL: String? { image?.last?.url }

        public struct Bio: Codable, Sendable {
            public let text: String?
            public let title: String?
            public let sequence: Int?
        }
    }
}

public struct ArtistAllSongs: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let total: Int?
        public let songs: [Song]?
    }
}

public struct ArtistAllAlbum: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let total: Int?
        public let albums: [AlbumsSearch.Result]?
    }
}

// MARK: - Playlists

public struct PlaylistsSearch: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let total: Int?
        public let start: Int?
        public let results: [Result]?
    }

    public struct Result: Codable, Sendable {
        public let id: String?
        public let name: String?
        public let type: String?
        public let url: String?
        public let image: [JImage]?
        public let songCount: Int?
        public let language: String?
        public let explicitContent: Bool?

        public var displayName: String { HtmlText.parse(name) }
        public var artworkURL: String? { image?.last?.url }
    }
}

public struct PlaylistSearch: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let id: String?
        public let name: String?
        public let url: String?
        public let description: String?
        public let type: String?
        public let year: Int?
        public let playCount: Int?
        public let songCount: Int?
        public let language: String?
        public let explicitContent: Bool?
        public let artists: [ArtistEntry]?
        public let image: [JImage]?
        public let songs: [Song]?

        public var displayName: String { HtmlText.parse(name) }
        public var artworkURL: String? { image?.last?.url }
    }
}

// MARK: - Global Search

public struct GlobalSearch: Codable, Sendable {
    public let success: Bool?
    public let data: Data?

    public struct Data: Codable, Sendable {
        public let topQuery: Section<TopQueryResult>?
        public let songs: Section<SongResult>?
        public let albums: Section<AlbumResult>?
        public let artists: Section<ArtistResult>?
        public let playlists: Section<PlaylistResult>?
    }

    public struct Section<T: Codable & Sendable>: Codable, Sendable {
        public let results: [T]?
        public let position: Int?
    }

    public struct TopQueryResult: Codable, Sendable {
        public let id: String?
        public let title: String?
        public let image: [JImage]?
        public let url: String?
        public let type: String?
        public let description: String?

        public var displayTitle: String { HtmlText.parse(title) }
        public var artworkURL: String? { image?.last?.url }
    }

    public struct SongResult: Codable, Sendable {
        public let id: String?
        public let title: String?
        public let image: [JImage]?
        public let album: String?
        public let url: String?
        public let type: String?
        public let description: String?
        public let primaryArtists: String?
        public let singers: String?
        public let language: String?

        public var displayTitle: String { HtmlText.parse(title) }
        public var artworkURL: String? { image?.last?.url }
    }

    public struct AlbumResult: Codable, Sendable {
        public let id: String?
        public let title: String?
        public let image: [JImage]?
        public let artist: String?
        public let url: String?
        public let type: String?
        public let description: String?
        public let year: String?
        public let songIds: String?
        public let language: String?

        public var displayTitle: String { HtmlText.parse(title) }
        public var artworkURL: String? { image?.last?.url }
    }

    public struct ArtistResult: Codable, Sendable {
        public let id: String?
        public let title: String?
        public let image: [JImage]?
        public let type: String?
        public let description: String?

        public var displayTitle: String { HtmlText.parse(title) }
        public var artworkURL: String? { image?.last?.url }
    }

    public struct PlaylistResult: Codable, Sendable {
        public let id: String?
        public let title: String?
        public let image: [JImage]?
        public let url: String?
        public let type: String?
        public let language: String?
        public let description: String?

        public var displayTitle: String { HtmlText.parse(title) }
        public var artworkURL: String? { image?.last?.url }
    }
}

// MARK: - Contributors

public struct Contributors: Codable, Sendable {
    public let contributors: [Contributor]?

    public struct Contributor: Codable, Sendable, Identifiable {
        public let login: String?
        public let avatar_url: String?
        public let html_url: String?

        public var id: String { login ?? UUID().uuidString }
        public var name: String { login ?? "Contributor" }
        public var avatar: String { avatar_url ?? "" }
        public var profile: String { html_url ?? "https://github.com" }
    }
}
