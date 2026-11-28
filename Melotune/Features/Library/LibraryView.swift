import SwiftUI
import AppKit

/// macOS Library view managing Liked Songs, Recently Played, and Playlists.
/// Supports creating playlists and exporting/importing JSON backups.
public struct LibraryView: View {
    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs

    @State private var showNewPlaylistAlert = false
    @State private var newPlaylistName = ""

    public init() {}

    private var recentlyPlayed: [MediaItemModel] {
        prefs.recentlyPlayed.map { MediaItemModel(id: $0.id, title: $0.title, subtitle: $0.description, image: $0.image) }
    }

    private var liked: [MediaItemModel] {
        prefs.likedSongs.map { MediaItemModel(id: $0.id, title: $0.title, subtitle: $0.description, image: $0.image) }
    }

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 32) {
                likedAndRecentSection
                savedPlaylistsSection
            }
            .padding(.vertical, 20)
        }
        .navigationTitle("Library")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    showNewPlaylistAlert = true
                } label: {
                    Label("New Playlist", systemImage: "plus")
                }
            }

            ToolbarItem(placement: .automatic) {
                Menu {
                    Button("Export Playlists (JSON)…") {
                        exportPlaylists()
                    }
                    Button("Import Playlists (JSON)…") {
                        importPlaylists()
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("New Playlist", isPresented: $showNewPlaylistAlert) {
            TextField("Playlist Name", text: $newPlaylistName)
            Button("Create") {
                let trimmed = newPlaylistName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    _ = prefs.createPlaylist(name: trimmed)
                    newPlaylistName = ""
                }
            }
            Button("Cancel", role: .cancel) {
                newPlaylistName = ""
            }
        }
    }

    private var likedAndRecentSection: some View {
        VStack(alignment: .leading, spacing: 28) {
            songSection("Liked Songs", items: liked, emptyIcon: "heart", subtitle: "\(liked.count) songs")
            songSection("Recently Played", items: recentlyPlayed, emptyIcon: "clock", subtitle: "Latest tracks")
        }
    }

    @ViewBuilder
    private func songSection(_ title: String, items: [MediaItemModel], emptyIcon: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.title2.weight(.bold))
                Spacer()
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 24)

            if items.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: emptyIcon)
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("No items here yet.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                            MediaCard(item: item) {
                                player.setQueue(items.map { $0.id }, startAt: index)
                            }
                            .onTapGesture {
                                player.setQueue(items.map { $0.id }, startAt: index)
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
    }

    private var savedPlaylistsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Your Playlists")
                    .font(.title2.weight(.bold))
                Spacer()
                Button {
                    showNewPlaylistAlert = true
                } label: {
                    Label("Create", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
            }
            .padding(.horizontal, 24)

            if prefs.savedLibraries.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "music.note.list")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("Create or import playlists to see them here.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
            } else {
                let columns = [GridItem(.adaptive(minimum: 160), spacing: 20)]
                LazyVGrid(columns: columns, spacing: 24) {
                    ForEach(prefs.savedLibraries) { library in
                        playlistCard(library)
                    }
                }
                .padding(.horizontal, 24)
            }
        }
    }

    private func playlistCard(_ library: SavedLibrary) -> some View {
        NavigationLink(value: DetailTarget.playlist(id: library.id, title: library.name)) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .bottomTrailing) {
                    if !library.image.isEmpty {
                        RemoteImage(urlString: library.image, cornerRadius: Theme.corner)
                            .frame(width: 160, height: 160)
                            .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
                    } else {
                        RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                            .fill(Color.accentColor.opacity(0.15))
                            .frame(width: 160, height: 160)
                            .overlay(
                                Image(systemName: "music.note.list")
                                    .font(.system(size: 40))
                                    .foregroundStyle(Color.accentColor)
                            )
                    }
                }

                Text(library.name)
                    .font(.headline)
                    .lineLimit(1)
                    .foregroundStyle(.primary)

                Text("\(library.songs.count) songs")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 160, alignment: .leading)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                let ids = library.songs.map { $0.id }.filter { !$0.isEmpty }
                guard !ids.isEmpty else { return }
                player.setQueue(ids, startAt: 0)
            } label: {
                Label("Play All", systemImage: "play.fill")
            }

            Button {
                player.isShuffleEnabled = true
                let ids = library.songs.map { $0.id }.filter { !$0.isEmpty }.shuffled()
                guard !ids.isEmpty else { return }
                player.setQueue(ids, startAt: 0)
            } label: {
                Label("Shuffle", systemImage: "shuffle")
            }

            Divider()

            Button(role: .destructive) {
                prefs.removeLibrary(id: library.id)
            } label: {
                Label("Delete Playlist", systemImage: "trash")
            }
        }
    }

    // MARK: - Import / Export Actions

    private func exportPlaylists() {
        let panel = NSSavePanel()
        panel.title = "Export Playlists"
        panel.nameFieldStringValue = "Melotune-Playlists.json"
        panel.allowedContentTypes = [.json]
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try LibraryBackupCodec.exportJSON(libraries: prefs.savedLibraries)
                try data.write(to: url)
            } catch {
                print("Failed to export playlists: \(error)")
            }
        }
    }

    private func importPlaylists() {
        let panel = NSOpenPanel()
        panel.title = "Import Playlists"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                let imported = try LibraryBackupCodec.importJSON(from: data)
                for lib in imported {
                    prefs.addLibrary(lib)
                }
            } catch {
                print("Failed to import playlists: \(error)")
            }
        }
    }
}
