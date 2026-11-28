import Foundation

public struct WidgetSnapshot: Codable, Sendable {
    public var trackId: String?
    public var title: String
    public var artist: String
    public var album: String
    public var artworkFilename: String?
    public var isPlaying: Bool
    public var isShuffleEnabled: Bool
    public var repeatModeRaw: Int // 0: off, 1: one, 2: all
    public var elapsedSeconds: Double
    public var durationSeconds: Double
    public var timestamp: Date

    public init(
        trackId: String? = nil,
        title: String = "Not Playing",
        artist: String = "Melotune",
        album: String = "",
        artworkFilename: String? = nil,
        isPlaying: Bool = false,
        isShuffleEnabled: Bool = false,
        repeatModeRaw: Int = 0,
        elapsedSeconds: Double = 0,
        durationSeconds: Double = 0,
        timestamp: Date = Date()
    ) {
        self.trackId = trackId
        self.title = title
        self.artist = artist
        self.album = album
        self.artworkFilename = artworkFilename
        self.isPlaying = isPlaying
        self.isShuffleEnabled = isShuffleEnabled
        self.repeatModeRaw = repeatModeRaw
        self.elapsedSeconds = elapsedSeconds
        self.durationSeconds = durationSeconds
        self.timestamp = timestamp
    }
}

public enum WidgetSharedStore {
    public static let appGroupIdentifier = "group.com.harsh.shah.melotune"
    public static let snapshotKey = "melotune_now_playing_snapshot"

    public static let notifyTogglePlayPause = "com.harsh.shah.melotune.togglePlayPause"
    public static let notifyNextTrack       = "com.harsh.shah.melotune.nextTrack"
    public static let notifyPrevTrack       = "com.harsh.shah.melotune.prevTrack"
    public static let notifyToggleShuffle   = "com.harsh.shah.melotune.toggleShuffle"
    public static let notifyCycleRepeat     = "com.harsh.shah.melotune.cycleRepeat"

    private static var userDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? UserDefaults.standard
    }

    public static func saveSnapshot(_ snapshot: WidgetSnapshot) {
        if let data = try? JSONEncoder().encode(snapshot) {
            userDefaults.set(data, forKey: snapshotKey)
        }
    }

    public static func loadSnapshot() -> WidgetSnapshot {
        guard let data = userDefaults.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            return WidgetSnapshot()
        }
        return snapshot
    }

    public static var sharedContainerURL: URL {
        if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            return container
        }
        return FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("MelotuneShared")
    }

    public static func saveArtworkData(_ data: Data, filename: String = "now_playing_art.jpg") {
        let dir = sharedContainerURL
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let fileURL = dir.appendingPathComponent(filename)
        try? data.write(to: fileURL, options: .atomic)
    }

    public static func artworkURL(filename: String = "now_playing_art.jpg") -> URL? {
        let fileURL = sharedContainerURL.appendingPathComponent(filename)
        return FileManager.default.fileExists(atPath: fileURL.path) ? fileURL : nil
    }

    public static func postCommandNotification(_ name: String) {
        DistributedNotificationCenter.default().postNotificationName(
            NSNotification.Name(rawValue: name),
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    }
}
