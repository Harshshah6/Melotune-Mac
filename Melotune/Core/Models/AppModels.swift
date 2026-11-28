import Foundation

/// General presentation item for grid cards and rows.
public struct MediaItemModel: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let image: String

    public init(id: String?, title: String?, subtitle: String?, image: String?) {
        self.id = id ?? ""
        self.title = title ?? ""
        self.subtitle = subtitle ?? ""
        self.image = image ?? ""
    }
}

/// User or saved album/playlist library record.
public struct SavedLibrary: Codable, Identifiable, Sendable {
    public var id: String
    public var isCreatedByUser: Bool
    public var isAlbum: Bool
    public var name: String
    public var image: String
    public var description: String
    public var songs: [SavedSong]

    public init(
        id: String,
        isCreatedByUser: Bool,
        isAlbum: Bool,
        name: String,
        image: String,
        description: String,
        songs: [SavedSong]
    ) {
        self.id = id
        self.isCreatedByUser = isCreatedByUser
        self.isAlbum = isAlbum
        self.name = name
        self.image = image
        self.description = description
        self.songs = songs
    }

    public struct SavedSong: Codable, Identifiable, Hashable, Sendable {
        public var id: String
        public var title: String
        public var description: String
        public var image: String

        public init(id: String, title: String, description: String, image: String) {
            self.id = id
            self.title = title
            self.description = description
            self.image = image
        }
    }
}

/// Global search category filter tabs.
public enum SearchCategory: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case songs = "Songs"
    case albums = "Albums"
    case artists = "Artists"
    case playlists = "Playlists"

    public var id: String { rawValue }
}

/// Home screen language filter chips.
public enum HomeLanguage: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case hindi = "Hindi"
    case english = "English"
    case punjabi = "Punjabi"
    case tamil = "Tamil"
    case telugu = "Telugu"
    case malayalam = "Malayalam"
    case kannada = "Kannada"
    case bhojpuri = "Bhojpuri"
    case gujarati = "Gujarati"
    case marathi = "Marathi"
    case bengali = "Bengali"

    public var id: String { rawValue }
}

/// Detail destination routing.
public enum DetailTarget: Hashable, Sendable {
    case album(id: String, title: String)
    case playlist(id: String, title: String)
    case artist(id: String, title: String)
}
