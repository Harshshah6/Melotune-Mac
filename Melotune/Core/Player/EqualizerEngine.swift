import Foundation
import Observation

/// 10-Band Graphic Equalizer Engine for macOS Melotune.
/// Manages frequency band gains, presets, and syncs with Preferences.
@MainActor
@Observable
public final class EqualizerEngine {
    public static let shared = EqualizerEngine()

    public static let frequencies: [String] = [
        "32 Hz", "64 Hz", "125 Hz", "250 Hz", "500 Hz",
        "1 kHz", "2 kHz", "4 kHz", "8 kHz", "16 kHz"
    ]

    public static let presets: [String: [Float]] = [
        "Flat": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        "Bass Boost": [5, 4, 3, 2, 0, 0, 0, 0, 0, 0],
        "Treble Boost": [0, 0, 0, 0, 0, 1, 2, 3, 4, 5],
        "Rock": [4, 3, 1, 0, -1, 0, 2, 3, 4, 4],
        "Pop": [-1, 1, 3, 4, 3, 0, -1, 0, 2, 3],
        "Jazz": [3, 2, 0, 2, -1, -1, 0, 1, 2, 3],
        "Classical": [4, 3, 2, 1, -1, -1, 0, 2, 3, 4],
        "Vocal": [-2, -1, 0, 2, 4, 4, 3, 1, -1, -2],
        "Electronic": [4, 4, 2, 0, -2, 2, 1, 2, 4, 4],
        "Acoustic": [3, 2, 1, 1, 1, 1, 2, 3, 3, 2]
    ]

    public var isEnabled: Bool {
        didSet {
            Preferences.shared.eqEnabled = isEnabled
        }
    }

    public var currentPreset: String {
        didSet {
            Preferences.shared.eqPreset = currentPreset
        }
    }

    public var bands: [Float] {
        didSet {
            Preferences.shared.eqBands = bands
        }
    }

    public var preamp: Float = 0.0

    private init() {
        let prefs = Preferences.shared
        self.isEnabled = prefs.eqEnabled
        self.currentPreset = prefs.eqPreset
        if prefs.eqBands.count == 10 {
            self.bands = prefs.eqBands
        } else {
            self.bands = Array(repeating: 0.0, count: 10)
        }
    }

    public func setBandGain(index: Int, gain: Float) {
        guard index >= 0, index < bands.count else { return }
        bands[index] = max(-12, min(12, gain))
        currentPreset = "Custom"
    }

    public func applyPreset(_ name: String) {
        guard let values = Self.presets[name] else { return }
        bands = values
        currentPreset = name
    }

    public func reset() {
        applyPreset("Flat")
    }
}
