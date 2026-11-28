import XCTest
@testable import Melotune

final class MelotuneTests: XCTestCase {

    func testHtmlTextDecoding() {
        let input = "Rock &amp; Roll &#39;Hits&#39; &quot;2026&quot; &lt;Live&gt;"
        let decoded = HtmlText.parse(input)
        XCTAssertEqual(decoded, "Rock & Roll 'Hits' \"2026\" <Live>")
    }

    func testLrcParser() {
        let lrc = """
        [00:12.50]Line one of song
        [00:25.00]Line two of song
        [01:05.75]Chorus starts here
        """
        let lines = LrcParser.parse(lrc)
        XCTAssertEqual(lines.count, 3)
        XCTAssertEqual(lines[0].text, "Line one of song")
        XCTAssertEqual(lines[0].time, 12.5)
        XCTAssertEqual(lines[1].time, 25.0)
        XCTAssertEqual(lines[2].time, 65.75)
    }

    @MainActor
    func testEqualizerPresets() {
        let eq = EqualizerEngine.shared
        eq.applyPreset("Bass Boost")
        XCTAssertEqual(eq.currentPreset, "Bass Boost")
        XCTAssertEqual(eq.bands[0], 5.0)
        XCTAssertEqual(eq.bands[1], 4.0)

        eq.setBandGain(index: 0, gain: 1.5)
        XCTAssertEqual(eq.currentPreset, "Custom")
        XCTAssertEqual(eq.bands[0], 1.5)

        eq.reset()
        XCTAssertEqual(eq.currentPreset, "Flat")
        XCTAssertEqual(eq.bands[0], 0.0)
    }

    @MainActor
    func testSleepTimer() {
        let timer = SleepTimerManager.shared
        timer.start(duration: 60)
        XCTAssertTrue(timer.isActive)
        XCTAssertFalse(timer.isEndOfTrack)
        XCTAssertEqual(timer.remainingSeconds, 60)

        timer.addMinutes(5)
        XCTAssertEqual(timer.remainingSeconds, 360)

        timer.startEndOfTrack()
        XCTAssertTrue(timer.isActive)
        XCTAssertTrue(timer.isEndOfTrack)

        timer.stop()
        XCTAssertFalse(timer.isActive)
    }

    func testLibraryBackupCodec() throws {
        let testSong = SavedLibrary.SavedSong(
            id: "song_123",
            title: "Test Track",
            description: "Test Artist",
            image: "https://example.com/art.jpg"
        )
        let testLib = SavedLibrary(
            id: "#test_playlist",
            isCreatedByUser: true,
            isAlbum: false,
            name: "Favorites",
            image: "",
            description: "Test description",
            songs: [testSong]
        )

        let data = try LibraryBackupCodec.exportJSON(libraries: [testLib])
        XCTAssertFalse(data.isEmpty)

        let imported = try LibraryBackupCodec.importJSON(from: data)
        XCTAssertEqual(imported.count, 1)
        XCTAssertEqual(imported[0].name, "Favorites")
        XCTAssertEqual(imported[0].songs.count, 1)
        XCTAssertEqual(imported[0].songs[0].id, "song_123")
    }

    func testWidgetSnapshotSerialization() throws {
        let snapshot = WidgetSnapshot(
            trackId: "track_456",
            title: "Summer Vibes",
            artist: "Mac Artist",
            album: "Chillout",
            isPlaying: true,
            isShuffleEnabled: true,
            repeatModeRaw: 1,
            elapsedSeconds: 42,
            durationSeconds: 180
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(WidgetSnapshot.self, from: data)

        XCTAssertEqual(decoded.trackId, "track_456")
        XCTAssertEqual(decoded.title, "Summer Vibes")
        XCTAssertEqual(decoded.isPlaying, true)
        XCTAssertEqual(decoded.isShuffleEnabled, true)
        XCTAssertEqual(decoded.repeatModeRaw, 1)
        XCTAssertEqual(decoded.elapsedSeconds, 42)
    }
}
