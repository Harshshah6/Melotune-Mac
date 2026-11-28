import AVFoundation
import AppKit
import MediaPlayer
import Observation

/// Core audio player engine for macOS Melotune.
/// Built on AVPlayer with system media keys, Now Playing integration,
/// WidgetKit snapshot sharing, and sleep timer integration.
@MainActor
@Observable
public final class AudioPlayer {
    public static let shared = AudioPlayer()

    public enum RepeatMode: Int, Sendable {
        case off = 0
        case one = 1
        case all = 2

        public var next: RepeatMode {
            switch self {
            case .off: return .all
            case .all: return .one
            case .one: return .off
            }
        }
    }

    // MARK: - Observable State

    public private(set) var currentTrack: Song?
    public private(set) var isPlaying = false
    public private(set) var isBuffering = false
    public private(set) var currentTime: Double = 0
    public private(set) var duration: Double = 0
    public private(set) var queue: [String] = []
    public private(set) var queuePosition = -1

    public var isShuffleEnabled = false {
        didSet { syncWidgetSnapshot() }
    }

    public var repeatMode: RepeatMode = .off {
        didSet { syncWidgetSnapshot() }
    }

    public var playbackSpeed: Float = 1.0 {
        didSet { applyRate() }
    }

    public var volume: Float = 1.0 {
        didSet {
            player.volume = max(0, min(1, volume))
        }
    }

    // MARK: - Private Properties

    private let player = AVPlayer()
    private var timeObserver: Any?
    private var itemStatusObservation: NSKeyValueObservation?
    private var timeControlObservation: NSKeyValueObservation?
    private var endObserver: NSObjectProtocol?
    private var artworkTask: Task<Void, Never>?
    private var autoplayTask: Task<Void, Never>?
    private var isTransitioning = false
    private var artworkCache: [String: NSImage] = [:]

    private init() {
        configurePlayer()
        configureRemoteCommands()
        observeWidgetNotifications()
    }

    // MARK: - Player Setup

    private func configurePlayer() {
        player.actionAtItemEnd = .none
        timeControlObservation = player.observe(\.timeControlStatus, options: [.initial, .new]) { [weak self] player, _ in
            Task { @MainActor in
                guard let self else { return }
                self.isPlaying = (player.timeControlStatus == .playing)
                if self.isPlaying { self.isBuffering = false }
                self.updateNowPlaying()
                self.syncWidgetSnapshot()
            }
        }

        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                self.currentTime = time.seconds.isFinite ? time.seconds : 0
                if let itemDuration = self.player.currentItem?.duration.seconds, itemDuration.isFinite, itemDuration > 0 {
                    self.duration = itemDuration
                }
                self.refreshNowPlayingElapsed()
            }
        }
    }

    // MARK: - Remote Commands (Media Keys & macOS Control Center)

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.isEnabled = true
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.resume() }
            return .success
        }

        center.pauseCommand.isEnabled = true
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }

        center.togglePlayPauseCommand.isEnabled = true
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }

        center.nextTrackCommand.isEnabled = true
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.next() }
            return .success
        }

        center.previousTrackCommand.isEnabled = true
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previous() }
            return .success
        }

        center.changePlaybackPositionCommand.isEnabled = true
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            Task { @MainActor in self?.seek(to: event.positionTime) }
            return .success
        }
    }

    // MARK: - Widget Notifications

    private func observeWidgetNotifications() {
        let center = DistributedNotificationCenter.default()

        center.addObserver(forName: NSNotification.Name(WidgetSharedStore.notifyTogglePlayPause), object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
        }
        center.addObserver(forName: NSNotification.Name(WidgetSharedStore.notifyNextTrack), object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.next() }
        }
        center.addObserver(forName: NSNotification.Name(WidgetSharedStore.notifyPrevTrack), object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.previous() }
        }
        center.addObserver(forName: NSNotification.Name(WidgetSharedStore.notifyToggleShuffle), object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.toggleShuffle() }
        }
        center.addObserver(forName: NSNotification.Name(WidgetSharedStore.notifyCycleRepeat), object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.cycleRepeat() }
        }
    }

    public func toggleShuffle() {
        isShuffleEnabled.toggle()
    }

    public func cycleRepeat() {
        repeatMode = repeatMode.next
    }

    // MARK: - Queue Management

    public func setQueue(_ ids: [String], startAt index: Int = 0, autoPlay: Bool = true) {
        queue = ids
        guard !ids.isEmpty else {
            queuePosition = -1
            return
        }
        queuePosition = min(max(index, 0), ids.count - 1)
        if autoPlay {
            playTrack(id: ids[queuePosition])
        }
    }

    public func playNext(id: String) {
        guard !id.isEmpty else { return }
        cancelAutoplay()
        var updated = queue
        updated.removeAll { $0 == id }
        let insertPosition = queuePosition == -1 ? 0 : queuePosition + 1
        if insertPosition >= updated.count {
            updated.append(id)
        } else {
            updated.insert(id, at: insertPosition)
        }
        queue = updated
        if queuePosition == -1 {
            queuePosition = 0
            playTrack(id: id)
        }
    }

    public func addToQueue(id: String) {
        guard !id.isEmpty else { return }
        cancelAutoplay()
        var updated = queue
        if !updated.contains(id) { updated.append(id) }
        queue = updated
        if queuePosition == -1 {
            queuePosition = 0
            playTrack(id: id)
        }
    }

    public func removeFromQueue(at offsets: IndexSet) {
        let playingId = queuePosition >= 0 && queuePosition < queue.count ? queue[queuePosition] : nil
        queue.remove(atOffsets: offsets)
        if let playingId, let newIndex = queue.firstIndex(of: playingId) {
            queuePosition = newIndex
        } else if queue.isEmpty {
            queuePosition = -1
        } else {
            queuePosition = min(queuePosition, queue.count - 1)
        }
    }

    public func moveInQueue(from source: IndexSet, to destination: Int) {
        guard queuePosition >= 0, queuePosition < queue.count else {
            queue.move(fromOffsets: source, toOffset: destination)
            return
        }
        let playingId = queue[queuePosition]
        queue.move(fromOffsets: source, toOffset: destination)
        if let newIndex = queue.firstIndex(of: playingId) {
            queuePosition = newIndex
        }
    }

    // MARK: - Transport

    public func playTrack(id: String) {
        guard !id.isEmpty else {
            isTransitioning = false
            return
        }
        cancelAutoplay()
        isTransitioning = true
        isBuffering = true

        Task { @MainActor in
            do {
                let response = try await ApiClient.shared.retrieveSongById(id)
                guard response.success == true, let first = response.data?.first else {
                    self.isTransitioning = false
                    self.isBuffering = false
                    return
                }
                self.currentTrack = first
                let urlString = self.streamURL(from: first.downloadUrl)
                guard !urlString.isEmpty, let url = URL(string: urlString) else {
                    self.isTransitioning = false
                    self.isBuffering = false
                    return
                }
                if let cached = AudioCache.shared.cachedFile(for: url) {
                    self.load(url: cached, track: first)
                } else {
                    AudioCache.shared.cache(url)
                    self.load(url: url, track: first)
                }
                self.recordHistory(for: first)
            } catch {
                print("AudioPlayer: playTrack failed – \(error.localizedDescription)")
                self.isTransitioning = false
                self.isBuffering = false
            }
        }
    }

    private func load(url: URL, track: Song) {
        let item = AVPlayerItem(url: url)
        itemStatusObservation?.invalidate()
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }

        itemStatusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor in
                guard let self else { return }
                switch item.status {
                case .readyToPlay:
                    self.isTransitioning = false
                    self.isBuffering = false
                    if item.duration.seconds.isFinite { self.duration = item.duration.seconds }
                case .failed:
                    self.isTransitioning = false
                    self.isBuffering = false
                default:
                    break
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.handleTrackEnded() }
        }

        player.replaceCurrentItem(with: item)
        player.play()
        applyRate()
        duration = track.duration ?? 0
        currentTime = 0
        updateNowPlaying(artwork: nil)
        refreshArtwork(for: track)
        syncWidgetSnapshot()
    }

    public func togglePlayPause() {
        if isPlaying {
            player.pause()
        } else if player.currentItem == nil {
            if let id = currentTrack?.id { playTrack(id: id) }
        } else {
            player.play()
            applyRate()
        }
        updateNowPlaying()
        syncWidgetSnapshot()
    }

    public func resume() {
        guard player.currentItem != nil else { return }
        player.play()
        applyRate()
        syncWidgetSnapshot()
    }

    public func pause() {
        player.pause()
        syncWidgetSnapshot()
    }

    public func seek(to seconds: Double) {
        let clamped = max(0, seconds)
        player.seek(to: CMTime(seconds: clamped, preferredTimescale: 600))
        currentTime = clamped
        refreshNowPlayingElapsed()
        syncWidgetSnapshot()
    }

    public func next() {
        guard !queue.isEmpty, queuePosition < queue.count else { return }
        if queuePosition >= queue.count - 1 {
            switch repeatMode {
            case .one:
                seek(to: 0)
                resume()
                return
            case .all:
                queuePosition = 0
            case .off:
                if Preferences.shared.isAutoplayEnabled, let current = currentTrack {
                    fetchAutoplay(from: current)
                    return
                }
                seek(to: 0)
                resume()
                return
            }
        } else {
            if isShuffleEnabled, queue.count > 1 {
                var candidate = queuePosition
                while candidate == queuePosition { candidate = Int.random(in: 0..<queue.count) }
                queuePosition = candidate
            } else {
                queuePosition += 1
            }
        }
        playTrack(id: queue[queuePosition])
    }

    public func previous() {
        guard !queue.isEmpty else {
            seek(to: 0)
            return
        }
        if currentTime > 3 {
            seek(to: 0)
            resume()
            return
        }
        if queuePosition <= 0 {
            if repeatMode == .all {
                queuePosition = queue.count - 1
            } else {
                seek(to: 0)
                resume()
                return
            }
        } else {
            if isShuffleEnabled, queue.count > 1 {
                queuePosition = Int.random(in: 0..<queue.count)
            } else {
                queuePosition -= 1
            }
        }
        playTrack(id: queue[queuePosition])
    }

    // MARK: - Autoplay & End of Track

    private func handleTrackEnded() {
        SleepTimerManager.shared.handleTrackFinished()
        if repeatMode == .one {
            seek(to: 0)
            resume()
        } else {
            next()
        }
    }

    private func cancelAutoplay() {
        autoplayTask?.cancel()
        autoplayTask = nil
    }

    private func fetchAutoplay(from song: Song) {
        guard autoplayTask == nil else { return }
        let snapshotPosition = queuePosition
        let snapshotId = song.id
        autoplayTask = Task { @MainActor in
            let recommendations = await RecommendationService.recommendations(for: song, limit: 10)
            defer { self.autoplayTask = nil }
            guard !Task.isCancelled else { return }
            guard self.queuePosition == snapshotPosition, self.currentTrack?.id == snapshotId else { return }
            let newIds = recommendations.compactMap { $0.id }.filter { !self.queue.contains($0) }
            guard !newIds.isEmpty else {
                self.seek(to: 0)
                self.resume()
                return
            }
            self.queue.append(contentsOf: newIds)
            if self.queuePosition < self.queue.count - 1 {
                self.queuePosition += 1
                self.playTrack(id: self.queue[self.queuePosition])
            }
        }
    }

    // MARK: - Stream URL Resolution

    private func streamURL(from list: [JDownloadUrl]?) -> String {
        guard let list, !list.isEmpty else { return "" }
        let quality = Preferences.shared.trackQuality
        var best = ""
        for item in list {
            guard let url = item.url else { continue }
            if url.hasPrefix("https:") && item.quality == quality { return url }
            if item.quality == quality { best = url }
        }
        if !best.isEmpty {
            return best.replacingOccurrences(of: "http:", with: "https:")
        }
        guard let last = list.last?.url else { return "" }
        return last.replacingOccurrences(of: "http:", with: "https:")
    }

    // MARK: - Now Playing / Control Center

    private func updateNowPlaying(artwork: NSImage? = nil) {
        guard let track = currentTrack else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.displayName,
            MPMediaItemPropertyArtist: track.displayArtists,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? Double(playbackSpeed) : 0,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime
        ]
        let resolvedDuration = duration > 0 ? duration : (track.duration ?? 0)
        if resolvedDuration > 0 { info[MPMediaItemPropertyPlaybackDuration] = resolvedDuration }
        if let artwork {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: artwork.size) { _ in artwork }
        } else if let existing = MPNowPlayingInfoCenter.default().nowPlayingInfo?[MPMediaItemPropertyArtwork] {
            info[MPMediaItemPropertyArtwork] = existing
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused
    }

    private func refreshNowPlayingElapsed() {
        guard var info = MPNowPlayingInfoCenter.default().nowPlayingInfo else { return }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? Double(playbackSpeed) : 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func refreshArtwork(for track: Song) {
        guard let urlString = track.artworkURL, let url = URL(string: urlString) else { return }
        if let cached = artworkCache[urlString] {
            updateNowPlaying(artwork: cached)
            return
        }
        artworkTask?.cancel()
        artworkTask = Task { @MainActor in
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  let image = NSImage(data: data), !Task.isCancelled else { return }
            self.artworkCache[urlString] = image
            self.updateNowPlaying(artwork: image)
            WidgetSharedStore.saveArtworkData(data)
        }
    }

    private func applyRate() {
        guard isPlaying else { return }
        player.rate = playbackSpeed
    }

    // MARK: - History

    private func recordHistory(for song: Song) {
        let artists = song.displayArtists
        let entry = SavedLibrary.SavedSong(
            id: song.id ?? "",
            title: song.displayName,
            description: artists,
            image: song.artworkURL ?? ""
        )
        let primaryArtist = song.artists?.primary?.first
        Preferences.shared.addRecentlyPlayed(entry, artistId: primaryArtist?.id, artistName: primaryArtist?.name)
    }

    // MARK: - Widget Shared Store Sync

    public func handleAppWillTerminate() {
        player.pause()
        isPlaying = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        syncWidgetSnapshot()
    }

    private func syncWidgetSnapshot() {
        let snapshot = WidgetSnapshot(
            trackId: currentTrack?.id,
            title: currentTrack?.displayName ?? "Not Playing",
            artist: currentTrack.map { $0.displayArtists.isEmpty ? "Melotune" : $0.displayArtists } ?? "Melotune",
            album: currentTrack?.album?.name ?? "",
            artworkFilename: "now_playing_art.jpg",
            isPlaying: isPlaying,
            isShuffleEnabled: isShuffleEnabled,
            repeatModeRaw: repeatMode.rawValue,
            elapsedSeconds: currentTime,
            durationSeconds: duration > 0 ? duration : (currentTrack?.duration ?? 0),
            timestamp: Date()
        )
        WidgetSharedStore.saveSnapshot(snapshot)
    }
}
