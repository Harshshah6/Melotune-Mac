import AppKit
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
        let snapshot = resolvedSnapshot()
        let artURL = WidgetSharedStore.artworkURL()
        completion(MelotuneEntry(date: Date(), snapshot: snapshot, artworkURL: artURL))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<MelotuneEntry>) -> Void) {
        let now = Date()
        let snapshot = resolvedSnapshot(referenceDate: now)
        let artURL = WidgetSharedStore.artworkURL()
        var entries = [MelotuneEntry(date: now, snapshot: snapshot, artworkURL: artURL)]

        var reloadDate = Calendar.current.date(byAdding: .minute, value: 15, to: now) ?? now

        // If playing, schedule an entry at track end so the timer stops cleanly instead of overrunning,
        // and check again shortly in case the host app was force-quit without firing termination.
        if snapshot.isPlaying && snapshot.durationSeconds > 0 {
            let remaining = max(0, snapshot.durationSeconds - snapshot.elapsedSeconds)
            let endDate = snapshot.timestamp.addingTimeInterval(snapshot.durationSeconds - snapshot.elapsedSeconds)
            if endDate > now {
                var finishedSnapshot = snapshot
                finishedSnapshot.isPlaying = false
                finishedSnapshot.elapsedSeconds = snapshot.durationSeconds
                finishedSnapshot.timestamp = endDate
                entries.append(MelotuneEntry(date: endDate, snapshot: finishedSnapshot, artworkURL: artURL))
                reloadDate = min(reloadDate, endDate)
            } else if remaining <= 0 {
                reloadDate = Calendar.current.date(byAdding: .minute, value: 5, to: now) ?? now
            }
            if let safetyRefresh = Calendar.current.date(byAdding: .minute, value: 2, to: now) {
                reloadDate = min(reloadDate, safetyRefresh)
            }
        }

        completion(Timeline(entries: entries, policy: .after(reloadDate)))
    }

    private func resolvedSnapshot(referenceDate: Date = Date()) -> WidgetSnapshot {
        var snapshot = WidgetSharedStore.loadSnapshot()
        let isHostRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.harsh.shah.melotune").isEmpty

        if !isHostRunning {
            if snapshot.isPlaying {
                snapshot.isPlaying = false
                snapshot.timestamp = referenceDate
            }
            return snapshot
        }

        if snapshot.isPlaying && snapshot.durationSeconds > 0 {
            let elapsedSinceSave = max(0, referenceDate.timeIntervalSince(snapshot.timestamp))
            let projectedElapsed = snapshot.elapsedSeconds + elapsedSinceSave
            if projectedElapsed >= snapshot.durationSeconds {
                snapshot.elapsedSeconds = snapshot.durationSeconds
                snapshot.isPlaying = false
                snapshot.timestamp = referenceDate
            }
        }

        return snapshot
    }
}
