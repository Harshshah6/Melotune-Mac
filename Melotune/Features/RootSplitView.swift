import SwiftUI

public enum SidebarSection: Hashable {
    case home
    case search
    case library
    case likedSongs
    case recentlyPlayed
    case playlist(id: String, name: String)
    case settings
    case about
}

public enum InspectorTab: String, CaseIterable, Identifiable {
    case lyrics = "Lyrics"
    case queue = "Up Next"
    public var id: String { rawValue }
}

/// Primary macOS split navigation view with Liquid Glass sidebar, ambient backdrop, sliding right inspector, and floating dock.
public struct RootSplitView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs

    @State private var selection: SidebarSection? = .home
    @State private var inspectorTab: InspectorTab? = nil
    @State private var showEqualizerSheet = false
    @State private var showSleepTimerSheet = false
    @State private var showNewPlaylistAlert = false
    @State private var newPlaylistName = ""

    public init() {
        #if DEBUG
        // Debug-only launch flags (ignored in release builds) make it possible to
        // open a specific screen for documentation screenshots.
        let args = ProcessInfo.processInfo.arguments

        switch Self.launchValue("-section", in: args)?.lowercased() {
        case "search": _selection = State(initialValue: .search)
        case "library", "playlists": _selection = State(initialValue: .library)
        case "liked", "likedsongs": _selection = State(initialValue: .likedSongs)
        case "recent", "recentlyplayed": _selection = State(initialValue: .recentlyPlayed)
        case "settings": _selection = State(initialValue: .settings)
        case "about": _selection = State(initialValue: .about)
        default: _selection = State(initialValue: .home)
        }

        if let inspector = Self.launchValue("-inspector", in: args)?.lowercased() {
            _inspectorTab = State(initialValue: inspector == "queue" ? .queue : .lyrics)
        }
        _showEqualizerSheet = State(initialValue: args.contains("-showEqualizer"))
        _showSleepTimerSheet = State(initialValue: args.contains("-showSleepTimer"))
        #endif
    }

    #if DEBUG
    private static func launchValue(_ key: String, in args: [String]) -> String? {
        guard let index = args.firstIndex(of: key), index + 1 < args.count else { return nil }
        return args[index + 1]
    }
    #endif

    private var isInspectorPresented: Binding<Bool> {
        Binding(
            get: { inspectorTab != nil },
            set: { if !$0 { inspectorTab = nil } }
        )
    }

    public var body: some View {
        NavigationSplitView {
            sidebarContent
                .navigationSplitViewColumnWidth(min: 210, ideal: 238, max: 290)
        } detail: {
            ZStack {
                AmbientBackdrop(imageURL: player.currentTrack?.artworkURL, intensity: 0.24)

                NavigationStack {
                    detailContent
                        .navigationDestination(for: DetailTarget.self) { target in
                            DetailView(target: target)
                        }
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            MiniPlayerView(inspectorTab: $inspectorTab)
                        }
                }
            }
        }
        .inspector(isPresented: isInspectorPresented) {
            inspectorContent
                .inspectorColumnWidth(min: 290, ideal: 330, max: 420)
        }
        .sheet(isPresented: $showEqualizerSheet) { EqualizerView() }
        .sheet(isPresented: $showSleepTimerSheet) { SleepTimerView() }
        .alert("New Playlist", isPresented: $showNewPlaylistAlert) {
            TextField("Playlist Name", text: $newPlaylistName)
            Button("Create") {
                let trimmed = newPlaylistName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    let created = prefs.createPlaylist(name: trimmed)
                    selection = .playlist(id: created.id, name: created.name)
                    newPlaylistName = ""
                }
            }
            Button("Cancel", role: .cancel) {
                newPlaylistName = ""
            }
        }
        .background {
            Button("") { selection = .search }
                .keyboardShortcut("f", modifiers: .command)
                .hidden()
        }
    }

    // MARK: - Right Inspector (Lyrics & Up Next)

    @ViewBuilder
    private var inspectorContent: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("", selection: Binding(
                    get: { inspectorTab ?? .lyrics },
                    set: { inspectorTab = $0 }
                )) {
                    ForEach(InspectorTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)

                Button {
                    withAnimation(Theme.springSnappy) {
                        inspectorTab = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
            }
            .padding(14)

            Divider()

            if inspectorTab == .queue {
                QueueView(isEmbedded: true)
            } else {
                InspectorLyricsPane()
            }
        }
    }

    // MARK: - Sidebar

    private var sidebarContent: some View {
        List(selection: $selection) {
            Section("Discover") {
                NavigationLink(value: SidebarSection.home) {
                    Label("Home", systemImage: "house.fill")
                }
                NavigationLink(value: SidebarSection.search) {
                    Label("Search", systemImage: "magnifyingglass")
                }
            }

            Section {
                NavigationLink(value: SidebarSection.library) {
                    HStack {
                        Label("All Playlists", systemImage: "music.note.list")
                        Spacer()
                        if !prefs.savedLibraries.isEmpty {
                            Text("\(prefs.savedLibraries.count)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                NavigationLink(value: SidebarSection.likedSongs) {
                    HStack {
                        Label("Liked Songs", systemImage: "heart.fill")
                            .foregroundStyle(selection == .likedSongs ? Color.accentColor : .primary)
                        Spacer()
                        if !prefs.likedSongs.isEmpty {
                            Text("\(prefs.likedSongs.count)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                NavigationLink(value: SidebarSection.recentlyPlayed) {
                    Label("Recently Played", systemImage: "clock.arrow.circlepath")
                }

                if !prefs.savedLibraries.isEmpty {
                    ForEach(prefs.savedLibraries) { lib in
                        NavigationLink(value: SidebarSection.playlist(id: lib.id, name: lib.name)) {
                            Label(lib.name, systemImage: lib.isAlbum ? "square.stack" : "music.note")
                        }
                    }
                }
            } header: {
                HStack {
                    Text("Library")
                    Spacer()
                    Button {
                        showNewPlaylistAlert = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.accentColor)
                    }
                    .buttonStyle(.plain)
                    .help("Create New Playlist")
                }
            }

            Section("Sound & Tools") {
                Button {
                    showEqualizerSheet = true
                } label: {
                    HStack {
                        Label("Equalizer", systemImage: "slider.vertical.3")
                        Spacer()
                        if EqualizerEngine.shared.isEnabled {
                            Circle()
                                .fill(Color.accentColor)
                                .frame(width: 6, height: 6)
                        }
                    }
                }
                .buttonStyle(.plain)

                Button {
                    showSleepTimerSheet = true
                } label: {
                    HStack {
                        Label("Sleep Timer", systemImage: SleepTimerManager.shared.isActive ? "moon.zzz.fill" : "moon.zzz")
                        Spacer()
                        if SleepTimerManager.shared.isActive {
                            Text(SleepTimerManager.shared.formattedRemainingTime)
                                .font(.caption2.monospacedDigit().weight(.semibold))
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                }
                .buttonStyle(.plain)
            }

            Section("App") {
                NavigationLink(value: SidebarSection.settings) {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                NavigationLink(value: SidebarSection.about) {
                    Label("About", systemImage: "info.circle")
                }
            }
        }
        .listStyle(.sidebar)
    }

    // MARK: - Detail Route

    @ViewBuilder
    private var detailContent: some View {
        switch selection {
        case .home, .none:
            HomeView()
        case .search:
            SearchView()
        case .library:
            LibraryView()
        case .likedSongs:
            LikedSongsListView()
        case .recentlyPlayed:
            RecentlyPlayedListView()
        case .playlist(let id, let name):
            DetailView(target: .playlist(id: id, title: name))
        case .settings:
            SettingsView()
        case .about:
            AboutView()
        }
    }
}

/// Embedded Lyrics pane for the right inspector panel.
private struct InspectorLyricsPane: View {
    @Environment(AudioPlayer.self) private var player
    @State private var lyrics: [LrcLine] = []
    @State private var lyricsSynced = false
    @State private var isLoading = false

    var body: some View {
        Group {
            if player.currentTrack == nil {
                ContentUnavailableView("No Track Playing", systemImage: "quote.bubble", description: Text("Play a track to see synchronized lyrics."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                LyricsView(
                    lines: lyrics,
                    synced: lyricsSynced,
                    currentTime: player.currentTime,
                    isLoading: isLoading
                ) { seekTime in
                    player.seek(to: seekTime)
                }
            }
        }
        .task(id: player.currentTrack?.id) {
            guard let track = player.currentTrack else {
                lyrics = []
                lyricsSynced = false
                return
            }
            isLoading = true
            defer { isLoading = false }
            if let res = await LyricsService.lyrics(for: track) {
                lyrics = res.lines
                lyricsSynced = res.synced
            } else {
                lyrics = []
                lyricsSynced = false
            }
        }
    }
}

/// Standalone Liked Songs list for direct sidebar navigation.
struct LikedSongsListView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .bottom, spacing: 20) {
                    RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.accentColor, Color.purple.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 180, height: 180)
                        .overlay(
                            Image(systemName: "heart.fill")
                                .font(.system(size: 64))
                                .foregroundStyle(.white)
                        )
                        .shadow(color: .black.opacity(0.25), radius: 12, y: 6)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("COLLECTION")
                            .font(.caption.weight(.bold))
                            .tracking(1.4)
                            .foregroundStyle(Color.accentColor)
                        Text("Liked Songs")
                            .font(.system(size: 32, weight: .bold))
                        Text("\(prefs.likedSongs.count) songs")
                            .font(.headline)
                            .foregroundStyle(.secondary)

                        if !prefs.likedSongs.isEmpty {
                            HStack(spacing: 12) {
                                Button {
                                    player.setQueue(prefs.likedSongs.map { $0.id }, startAt: 0)
                                } label: {
                                    Label("Play All", systemImage: "play.fill")
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 18)
                                        .padding(.vertical, 8)
                                        .background(Color.accentColor, in: Capsule())
                                }
                                .buttonStyle(TactileButtonStyle())

                                GlassButton {
                                    player.isShuffleEnabled = true
                                    let ids = prefs.likedSongs.map { $0.id }.shuffled()
                                    player.setQueue(ids, startAt: 0)
                                } label: {
                                    Label("Shuffle", systemImage: "shuffle")
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 4)
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 20)

                if prefs.likedSongs.isEmpty {
                    ContentUnavailableView("No Liked Songs", systemImage: "heart", description: Text("Heart songs to add them to your collection."))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                } else {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(prefs.likedSongs.enumerated()), id: \.element.id) { index, item in
                            TrackRow(
                                index: index,
                                item: MediaItemModel(id: item.id, title: item.title, subtitle: item.description, image: item.image),
                                isPlaying: player.currentTrack?.id == item.id
                            ) {
                                player.setQueue(prefs.likedSongs.map { $0.id }, startAt: index)
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                }
            }
            .padding(.bottom, 28)
        }
        .navigationTitle("Liked Songs")
    }
}

/// Standalone Recently Played list for direct sidebar navigation.
struct RecentlyPlayedListView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .bottom, spacing: 20) {
                    RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.blue.opacity(0.8), Color.accentColor],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 180, height: 180)
                        .overlay(
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 64))
                                .foregroundStyle(.white)
                        )
                        .shadow(color: .black.opacity(0.25), radius: 12, y: 6)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("HISTORY")
                            .font(.caption.weight(.bold))
                            .tracking(1.4)
                            .foregroundStyle(Color.accentColor)
                        Text("Recently Played")
                            .font(.system(size: 32, weight: .bold))
                        Text("\(prefs.recentlyPlayed.count) songs")
                            .font(.headline)
                            .foregroundStyle(.secondary)

                        if !prefs.recentlyPlayed.isEmpty {
                            HStack(spacing: 12) {
                                Button {
                                    player.setQueue(prefs.recentlyPlayed.map { $0.id }, startAt: 0)
                                } label: {
                                    Label("Play All", systemImage: "play.fill")
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 18)
                                        .padding(.vertical, 8)
                                        .background(Color.accentColor, in: Capsule())
                                }
                                .buttonStyle(TactileButtonStyle())
                            }
                            .padding(.top, 4)
                        }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 20)

                if prefs.recentlyPlayed.isEmpty {
                    ContentUnavailableView("No Recent Tracks", systemImage: "clock", description: Text("Songs you play will appear here."))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                } else {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(prefs.recentlyPlayed.enumerated()), id: \.element.id) { index, item in
                            TrackRow(
                                index: index,
                                item: MediaItemModel(id: item.id, title: item.title, subtitle: item.description, image: item.image),
                                isPlaying: player.currentTrack?.id == item.id
                            ) {
                                player.setQueue(prefs.recentlyPlayed.map { $0.id }, startAt: index)
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                }
            }
            .padding(.bottom, 28)
        }
        .navigationTitle("Recently Played")
    }
}
