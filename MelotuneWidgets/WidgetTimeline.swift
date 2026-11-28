import Foundation
import WidgetKit

public struct MelotuneEntry: TimelineEntry {
    public let date: Date
    public let snapshot: WidgetSnapshot
    public let artworkURL: URL?

    public init(date: Date, snapshot: WidgetSnapshot, artworkURL: URL? = nil) {
        self.date = date
        self.snapshot = snapshot
        self.artworkURL = artworkURL
    }

    public static var placeholder: MelotuneEntry {
        MelotuneEntry(
            date: Date(),
            snapshot: WidgetSnapshot(
                trackId: "preview",
                title: "Melotune Music",
                artist: "Ad-free streaming",
                album: "Mac Edition",
                isPlaying: false
            )
        )
    }
}

public struct MelotuneTimelineProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> MelotuneEntry {
        .placeholder
    }

    public func getSnapshot(in context: Context, completion: @escaping (MelotuneEntry) -> Void) {
        let snapshot = WidgetSharedStore.loadSnapshot()
        let artURL = WidgetSharedStore.artworkURL()
        completion(MelotuneEntry(date: Date(), snapshot: snapshot, artworkURL: artURL))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<MelotuneEntry>) -> Void) {
        let snapshot = WidgetSharedStore.loadSnapshot()
        let artURL = WidgetSharedStore.artworkURL()
        let entry = MelotuneEntry(date: Date(), snapshot: snapshot, artworkURL: artURL)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}
