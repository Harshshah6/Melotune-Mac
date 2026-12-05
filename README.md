# Melotune for Mac 🎵

A native macOS music player with Apple **Liquid Glass** design, a 10-band graphic equalizer,
synchronized LRC lyrics, offline caching, and interactive desktop widgets.

Built with Swift and SwiftUI, tailored exclusively for macOS. It is the desktop counterpart to
[Melotune for iOS](https://github.com/harshshah6/Melotune-IOS) and
[Melotune for Android](https://github.com/harshshah6/SaavnMp3-Android), and talks to the **same**
Melotune / JioSaavn API (`https://melotune.harshbits.com/api/`) with the same endpoints and query
parameters, so every platform surfaces the same catalogue and behaviour.

Source: **https://github.com/harshshah6/Melotune-Mac**

![macOS Version](https://img.shields.io/badge/macOS-14.0%2B%20Universal%20(Intel%20%2B%20Apple%20Silicon)-blue?logo=apple)
![Swift](https://img.shields.io/badge/Swift-6.0%2B-orange?logo=swift)
![License](https://img.shields.io/badge/License-MIT-green)

---

## 📸 Screenshots

Captured on macOS 26 Tahoe with Liquid Glass enabled.

<div align="center">
  <img style="border-radius:8px;" src="Screenshots/home.jpg" alt="Home" width="400"/>
  <img style="border-radius:8px;" src="Screenshots/search.jpg" alt="Search" width="400"/>
  <img style="border-radius:8px;" src="Screenshots/library.jpg" alt="Library" width="400"/>
  <img style="border-radius:8px;" src="Screenshots/lyrics.jpg" alt="Synchronized lyrics inspector" width="400"/>
  <img style="border-radius:8px;" src="Screenshots/queue.jpg" alt="Play queue inspector" width="400"/>
  <img style="border-radius:8px;" src="Screenshots/equalizer.jpg" alt="10-band equalizer" width="400"/>
  <img style="border-radius:8px;" src="Screenshots/settings.jpg" alt="Settings" width="400"/>
  <img style="border-radius:8px;" src="Screenshots/about.jpg" alt="About" width="400"/>
</div>

---

## ✨ Features

- **Liquid Glass Design System**: Native Apple styling using macOS 26 Tahoe `.glassEffect()` with
  light/dark vibrancy and a `.ultraThinMaterial` fallback on macOS 14–15. Ambient artwork backdrops
  tint the whole window as tracks change.
- **Interactive Desktop Widgets**: Three WidgetKit widgets powered by AppIntents for instant playback
  control directly on your desktop:
  - **Melotune Player**: Compact & Medium widgets with quick controls.
  - **Melotune Card**: Medium & Large widgets with live timer progress and album details.
  - **Melotune Vinyl**: Turntable grooved vinyl disc visualization with interactive buttons.
- **10-Band Graphic Equalizer**: Precise frequency tuning (32 Hz to 16 kHz), preamp gain, live response
  curve, and 10 built-in presets (*Bass Boost, Treble Boost, Rock, Pop, Jazz, Classical, Vocal,
  Electronic, Acoustic, Flat*).
- **Synchronized LRC Lyrics**: Real-time line highlighting from LrcLib with auto-scroll and
  tap-to-seek, available in the slide-in inspector and the immersive Now Playing theater.
- **Persistent Player Dock**: Bottom floating glass dock with smooth, interactive scrub bar, volume
  slider, and auxiliary controls. Click the artwork to open the full Now Playing overlay.
- **Recommendation Engine**: Autoplay and *"Recommended For You"* personalized suggestions based on
  your listening history.
- **Library Management**: Liked songs, recently played, custom playlists, and JSON playlist
  import/export — including the Android backup schema.
- **Search & Discovery**: Live debounced search-as-you-type across songs, albums, artists and
  playlists, with recent-query pills and category filters.
- **Queue & Playback Controls**: Reorderable Up Next queue, shuffle, repeat (off/all/one), playback
  speed (0.75×–2×), stream quality from 320 kbps down to 12 kbps, and a sleep timer with
  end-of-track mode.
- **Media Keys & Control Center**: Full integration with Apple keyboard media keys, the macOS
  Control Center, and the Lock Screen Now Playing center.
- **Theme Modes**: System, light, and dark appearance that follows the rest of macOS.
- **Offline Caching**: API responses, artwork, and played audio are cached on disk so the app keeps
  working without a connection.
- **No Account Required**: No account, no ads, and no in-app analytics.

---

## 🛠️ Building from Source

### Requirements

- macOS 14.0 Sonoma or later (Universal: Intel + Apple Silicon; Liquid Glass enhanced on macOS 26
  Tahoe)
- Xcode 16.0 or later (built and verified with Xcode 26.5)
- No third-party dependencies — playback uses `AVPlayer`, networking uses `URLSession`, widgets use
  WidgetKit / AppIntents

### Build & Run

```bash
# Clone the repository
git clone https://github.com/harshshah6/Melotune-Mac.git
cd Melotune-Mac

# Build a release binary
xcodebuild -project Melotune.xcodeproj \
           -scheme Melotune \
           -configuration Release \
           -derivedDataPath build \
           CODE_SIGN_IDENTITY="-" \
           build

# Open the compiled application
open build/Build/Products/Release/Melotune.app
```

Or open the project in Xcode and press Run:

```bash
open Melotune.xcodeproj
```

Release builds are unsigned unless you provide your own signing identity. To distribute the app,
sign it with your Developer ID certificate and notarize it.

---

## 🏗️ Architecture

```
Melotune/
  MelotuneApp.swift                App entry, shared state, debug launch flags
  AppCommands.swift                Playback menu + keyboard shortcuts
  Core/
    API/ApiClient.swift            Melotune / JioSaavn API client
    Models/                        Codable song, album, artist, playlist models
    Player/AudioPlayer.swift       AVPlayer queue, media keys, Now Playing
    Player/EqualizerEngine.swift   10-band EQ and presets
    Player/LyricsService.swift     LrcLib + API lyrics fallback
    Player/RecommendationService.swift  Autoplay + personalized home
    Player/SleepTimerManager.swift Sleep timer
    Storage/Preferences.swift      UserDefaults-backed settings and libraries
    Storage/ResponseCache.swift    On-disk API response cache
    Storage/AudioCache.swift       400 MB LRU audio cache
    Storage/LibraryBackupCodec.swift   Android-compatible playlist JSON
  Features/
    RootSplitView.swift            Sidebar, detail column, inspector, player dock
    Home/                          Home carousels + album/playlist/artist detail
    Search/                        Live search with history and category filters
    Library/                       Liked, recently played, playlists, import/export
    Player/                        Dock, Now Playing, lyrics, queue, EQ, sleep timer
    Settings/                      Settings and About
  Components/                      Cards, rows, artwork loader, progress bar
  Theme/Theme.swift                Liquid Glass surfaces with material fallback
MelotuneWidgets/                   Three WidgetKit widgets + AppIntents
MelotuneShared/                    Widget/app shared snapshot store
```

---

## 💾 Caching & Offline

- **API responses** are written to
  `~/Library/Caches/com.harsh.shah.melotune.mac/api-cache` and used as a fallback whenever a
  request fails, so browsing, search, and detail screens keep working offline.
- **Audio** that has been played is downloaded into
  `~/Library/Caches/com.harsh.shah.melotune.mac/audio-cache` (400 MB LRU), so recently played
  tracks work offline.
- **Artwork** is loaded with `AsyncImage` and benefits from the shared `URLCache`.
- **Settings → Storage & Cache** shows the total cache size and clears API, audio, and image caches.

---

## ⌨️ Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `Space` | Play / pause |
| `⌘ →` / `⌘ ←` | Next / previous track |
| `⌘ S` | Toggle shuffle |
| `⌘ R` | Cycle repeat mode |
| `⌘ ↑` / `⌘ ↓` | Volume up / down |
| `⌘ F` | Focus search |

---

## 📦 Releases

Download pre-built Universal (Intel + Apple Silicon) `.dmg` and `.zip` builds from the
[GitHub Releases](https://github.com/harshshah6/Melotune-Mac/releases) page.

The release workflow builds on every version tag (`v*`):

```bash
git tag v0.1.0
git push origin v0.1.0
```

---

## 🧪 Debug Launch Flags

DEBUG builds accept these arguments (ignored in release) so screens can be driven for screenshots
and UI checks without tapping:

| Flag | Effect |
| --- | --- |
| `-section <name>` | Start on `home`, `search`, `library`, `liked`, `recent`, `settings`, or `about` |
| `-searchQuery <text>` | Prefill and submit a search (with `-section search`) |
| `-autoplayId <songId>` / `-autoplayDemo` | Start playback of a track |
| `-inspector <lyrics\|queue>` | Open the right inspector with lyrics or the play queue |
| `-showEqualizer` | Present the equalizer sheet |
| `-showSleepTimer` | Present the sleep timer sheet |
| `-offlineMode` | Serve API responses from cache only (verify offline behaviour) |

Example:

```bash
open .build/Build/Products/Debug/Melotune.app --args \
  -section home -autoplayId rjkrTnma -inspector lyrics
```

---

## 🙏 Credits

- [saavn.sumit.co](https://github.com/sumitkolhe/jiosaavn-api) — the unofficial JioSaavn API.
- [LrcLib](https://lrclib.net/) — synchronized lyrics.
- [Melotune for iOS](https://github.com/harshshah6/Melotune-IOS) and
  [Melotune for Android](https://github.com/harshshah6/SaavnMp3-Android), which this app mirrors
  feature-for-feature.

---

## 📜 License

Melotune is released under the [MIT License](LICENSE).
Melotune is not affiliated with JioSaavn.
