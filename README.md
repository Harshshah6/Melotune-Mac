# Melotune for Mac 🎵

A native macOS music player with Apple Liquid Glass design, 10-band graphic equalizer, synchronized LRC lyrics, offline caching, and interactive desktop widgets.

Built with Swift and SwiftUI, tailored exclusively for macOS.

![macOS Version](https://img.shields.io/badge/macOS-14.0%2B%20Universal%20(Intel%20%2B%20Apple%20Silicon)-blue?logo=apple)
![Swift](https://img.shields.io/badge/Swift-6.0%2B-orange?logo=swift)
![License](https://img.shields.io/badge/License-MIT-green)

---

## ✨ Features

- **Liquid Glass Design System**: Native Apple styling utilizing macOS 26 Tahoe `.glassEffect()` and system materials with light and dark mode vibrancy.
- **Interactive Desktop Widgets**: 3 WidgetKit desktop widgets powered by AppIntents for instant playback control directly on your desktop:
  - **Melotune Player**: Compact & Medium widgets with quick controls.
  - **Melotune Card**: Medium & Large widgets with live timer progress bar and album details.
  - **Melotune Vinyl**: Turntable grooved vinyl disc visualization with interactive buttons.
- **10-Band Graphic Equalizer**: Precise frequency tuning (32 Hz to 16 kHz), preamp gain, and 10 built-in presets (*Bass Boost, Treble Boost, Rock, Pop, Jazz, Classical, Vocal, Electronic, Acoustic, Flat*).
- **Synchronized LRC Lyrics**: Real-time line highlighting from LrcLib with auto-scroll and tap-to-seek support.
- **Persistent Player Dock**: Bottom floating glass dock with smooth, interactive scrub bar, volume slider, and auxiliary controls.
- **Recommendation Engine**: Autoplay and *"Recommended For You"* personalized suggestions based on your listening history.
- **Library Management**: Liked songs, custom playlist creation, and seamless JSON playlist import/export.
- **Media Keys & Control Center**: Full integration with Apple keyboard media keys and macOS Control Center / Lock Screen Now Playing center.

---

## 🛠️ Building from Source

### Requirements
- macOS 14.0 Sonoma or later (Universal: Intel + Apple Silicon; Liquid Glass enhanced on macOS 26 Tahoe)
- Xcode 16.0 or later

### Build & Run
```bash
# Clone the repository
git clone https://github.com/harshshah6/Melotune-Mac.git
cd Melotune-Mac

# Build Release binary
xcodebuild -project Melotune.xcodeproj \
           -scheme Melotune \
           -configuration Release \
           -derivedDataPath build \
           CODE_SIGN_IDENTITY="-" \
           build

# Open the compiled application
open build/Build/Products/Release/Melotune.app
```

---

## 📦 Releases

Download pre-built standalone applications from the [GitHub Releases](https://github.com/harshshah6/Melotune-Mac/releases) page.

---

## 📜 License

Melotune is released under the [MIT License](LICENSE).
Melotune is not affiliated with JioSaavn.
