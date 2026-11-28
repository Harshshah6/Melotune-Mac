import Foundation
import Observation

/// Sleep timer controller for macOS Melotune.
/// Supports standard durations (15m, 30m, 45m, 60m), End of Track, and custom increments (+5m).
@MainActor
@Observable
public final class SleepTimerManager {
    public static let shared = SleepTimerManager()

    public enum TimerOption: Hashable {
        case minutes(Int)
        case endOfTrack
    }

    public private(set) var isActive = false
    public private(set) var isEndOfTrack = false
    public private(set) var remainingSeconds: TimeInterval = 0

    private var timer: Timer?

    private init() {}

    public func start(duration: TimeInterval) {
        stop()
        guard duration > 0 else { return }
        isEndOfTrack = false
        remainingSeconds = duration
        isActive = true

        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] t in
            Task { @MainActor in
                guard let self else {
                    t.invalidate()
                    return
                }
                if self.remainingSeconds > 1 {
                    self.remainingSeconds -= 1
                } else {
                    self.remainingSeconds = 0
                    self.stop()
                    AudioPlayer.shared.pause()
                }
            }
        }
    }

    public func startEndOfTrack() {
        stop()
        isEndOfTrack = true
        isActive = true
    }

    public func addMinutes(_ minutes: Int) {
        guard isActive, !isEndOfTrack else { return }
        remainingSeconds += TimeInterval(minutes * 60)
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
        isActive = false
        isEndOfTrack = false
        remainingSeconds = 0
    }

    public func handleTrackFinished() {
        if isEndOfTrack && isActive {
            stop()
            AudioPlayer.shared.pause()
        }
    }

    public var formattedRemainingTime: String {
        if isEndOfTrack {
            return "At track end"
        }
        guard isActive else { return "Off" }
        let mins = Int(remainingSeconds) / 60
        let secs = Int(remainingSeconds) % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
