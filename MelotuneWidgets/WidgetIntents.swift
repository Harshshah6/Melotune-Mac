import AppIntents
import Foundation

public struct TogglePlayPauseIntent: AppIntent {
    public static var title: LocalizedStringResource = "Toggle Play / Pause"
    public static var description = IntentDescription("Play or pause Melotune playback")

    public init() {}

    public func perform() async throws -> some IntentResult {
        var snapshot = WidgetSharedStore.loadSnapshot()
        snapshot.isPlaying.toggle()
        WidgetSharedStore.saveSnapshot(snapshot)
        WidgetSharedStore.postCommandNotification(WidgetSharedStore.notifyTogglePlayPause)
        return .result()
    }
}

public struct NextTrackIntent: AppIntent {
    public static var title: LocalizedStringResource = "Next Track"
    public static var description = IntentDescription("Skip to next track in queue")

    public init() {}

    public func perform() async throws -> some IntentResult {
        WidgetSharedStore.postCommandNotification(WidgetSharedStore.notifyNextTrack)
        return .result()
    }
}

public struct PreviousTrackIntent: AppIntent {
    public static var title: LocalizedStringResource = "Previous Track"
    public static var description = IntentDescription("Return to previous track or start of current")

    public init() {}

    public func perform() async throws -> some IntentResult {
        WidgetSharedStore.postCommandNotification(WidgetSharedStore.notifyPrevTrack)
        return .result()
    }
}

public struct ToggleShuffleIntent: AppIntent {
    public static var title: LocalizedStringResource = "Toggle Shuffle"
    public static var description = IntentDescription("Toggle queue shuffle mode")

    public init() {}

    public func perform() async throws -> some IntentResult {
        var snapshot = WidgetSharedStore.loadSnapshot()
        snapshot.isShuffleEnabled.toggle()
        WidgetSharedStore.saveSnapshot(snapshot)
        WidgetSharedStore.postCommandNotification(WidgetSharedStore.notifyToggleShuffle)
        return .result()
    }
}

public struct CycleRepeatIntent: AppIntent {
    public static var title: LocalizedStringResource = "Cycle Repeat"
    public static var description = IntentDescription("Cycle repeat mode between Off, All, and One")

    public init() {}

    public func perform() async throws -> some IntentResult {
        var snapshot = WidgetSharedStore.loadSnapshot()
        snapshot.repeatModeRaw = (snapshot.repeatModeRaw + 1) % 3
        WidgetSharedStore.saveSnapshot(snapshot)
        WidgetSharedStore.postCommandNotification(WidgetSharedStore.notifyCycleRepeat)
        return .result()
    }
}
