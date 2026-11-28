import SwiftUI

/// macOS track row with hover highlighting, Apple Music-style hover play button, and context menu.
public struct TrackRow: View {
    public let index: Int?
    public let item: MediaItemModel
    public var isPlaying: Bool = false
    public var showsMenu: Bool = true
    public var action: () -> Void

    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs

    @State private var isHovered = false

    public init(
        index: Int? = nil,
        item: MediaItemModel,
        isPlaying: Bool = false,
        showsMenu: Bool = true,
        action: @escaping () -> Void
    ) {
        self.index = index
        self.item = item
        self.isPlaying = isPlaying
        self.showsMenu = showsMenu
        self.action = action
    }

    public var body: some View {
        HStack(spacing: 12) {
            Button(action: action) {
                HStack(spacing: 12) {
                    if let index {
                        ZStack {
                            if isHovered {
                                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color.accentColor)
                            } else if isPlaying {
                                Image(systemName: "waveform")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.accentColor)
                                    .symbolEffect(.variableColor.iterative)
                            } else {
                                Text("\(index + 1)")
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 24, alignment: .center)
                    }

                    RemoteImage(urlString: item.image, cornerRadius: Theme.cornerSmall)
                        .frame(width: 44, height: 44)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(.body.weight(isPlaying ? .semibold : .regular))
                            .foregroundStyle(isPlaying ? Color.accentColor : .primary)
                            .lineLimit(1)

                        if !item.subtitle.isEmpty {
                            Text(item.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 8)

                    if isPlaying && !isHovered && index == nil {
                        Image(systemName: "waveform")
                            .foregroundStyle(Color.accentColor)
                            .symbolEffect(.variableColor.iterative)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Quick Like button visible on hover or if liked
            if isHovered || isLiked {
                Button(action: toggleLike) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .font(.body)
                        .foregroundStyle(isLiked ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)
                .help(isLiked ? "Unlike" : "Like")
            }

            if showsMenu {
                Menu {
                    Button {
                        player.playNext(id: item.id)
                    } label: {
                        Label("Play Next", systemImage: "text.line.first.and.arrowtriangle.forward")
                    }

                    Button {
                        player.addToQueue(id: item.id)
                    } label: {
                        Label("Add to Queue", systemImage: "text.badge.plus")
                    }

                    Divider()

                    if !prefs.savedLibraries.isEmpty {
                        Menu("Add to Playlist") {
                            ForEach(prefs.savedLibraries) { lib in
                                Button(lib.name) {
                                    prefs.addSongToPlaylist(
                                        playlistId: lib.id,
                                        song: SavedLibrary.SavedSong(
                                            id: item.id,
                                            title: item.title,
                                            description: item.subtitle,
                                            image: item.image
                                        )
                                    )
                                }
                            }
                        }
                    }

                    Button {
                        toggleLike()
                    } label: {
                        Label(
                            isLiked ? "Remove from Liked Songs" : "Add to Liked Songs",
                            systemImage: isLiked ? "heart.fill" : "heart"
                        )
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .frame(width: 28)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous)
                .fill(isHovered ? Color.primary.opacity(0.06) : Color.clear)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
    }

    private var isLiked: Bool {
        prefs.isSongLiked(item.id)
    }

    private func toggleLike() {
        prefs.toggleLikedSong(
            SavedLibrary.SavedSong(
                id: item.id,
                title: item.title,
                description: item.subtitle,
                image: item.image
            )
        )
    }
}
