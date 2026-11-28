import SwiftUI

/// Album / playlist / song media card tailored for macOS with Liquid Glass hover play overlay and context menu.
public struct MediaCard: View {
    public let item: MediaItemModel
    public var width: CGFloat = 166
    public var onPlay: (() -> Void)? = nil

    @Environment(AudioPlayer.self) private var player
    @Environment(Preferences.self) private var prefs
    @State private var isHovered = false

    public init(item: MediaItemModel, width: CGFloat = 166, onPlay: (() -> Void)? = nil) {
        self.item = item
        self.width = width
        self.onPlay = onPlay
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ZStack(alignment: .bottomTrailing) {
                RemoteImage(urlString: item.image, cornerRadius: Theme.corner)
                    .frame(width: width, height: width)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                            .strokeBorder(Color.white.opacity(isHovered ? 0.24 : 0.08), lineWidth: 0.75)
                    )
                    .overlay(
                        LinearGradient(
                            colors: [.clear, Color.black.opacity(isHovered ? 0.35 : 0.0)],
                            startPoint: .center,
                            endPoint: .bottom
                        )
                        .clipShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
                    )
                    .shadow(
                        color: .black.opacity(isHovered ? 0.32 : 0.16),
                        radius: isHovered ? 14 : 6,
                        y: isHovered ? 8 : 3
                    )

                if isHovered, let onPlay {
                    Button(action: onPlay) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.accentColor, in: Circle())
                            .shadow(color: Color.accentColor.opacity(0.45), radius: 8, y: 3)
                    }
                    .buttonStyle(TactileButtonStyle(pressedScale: 0.9))
                    .padding(10)
                    .transition(.scale(scale: 0.7).combined(with: .opacity))
                }
            }
            .scaleEffect(isHovered ? 1.025 : 1.0)
            .animation(Theme.springSnappy, value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .foregroundStyle(isCurrentlyPlaying ? Color.accentColor : .primary)

                if !item.subtitle.isEmpty {
                    Text(item.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .frame(width: width, alignment: .leading)
        .contentShape(Rectangle())
        .contextMenu {
            if let onPlay {
                Button(action: onPlay) {
                    Label("Play", systemImage: "play.fill")
                }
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
                Button {
                    prefs.toggleLikedSong(
                        SavedLibrary.SavedSong(id: item.id, title: item.title, description: item.subtitle, image: item.image)
                    )
                } label: {
                    let liked = prefs.isSongLiked(item.id)
                    Label(liked ? "Remove from Liked Songs" : "Add to Liked Songs", systemImage: liked ? "heart.fill" : "heart")
                }
            }
        }
    }

    private var isCurrentlyPlaying: Bool {
        player.currentTrack?.id == item.id
    }
}

/// Circular artist avatar card with subtle hover ring glow.
public struct ArtistCard: View {
    public let item: MediaItemModel
    public var width: CGFloat = 136

    @State private var isHovered = false

    public init(item: MediaItemModel, width: CGFloat = 136) {
        self.item = item
        self.width = width
    }

    public var body: some View {
        VStack(spacing: 10) {
            RemoteImage(urlString: item.image, cornerRadius: width / 2)
                .frame(width: width, height: width)
                .overlay(
                    Circle()
                        .strokeBorder(
                            isHovered ? Color.accentColor.opacity(0.6) : Color.white.opacity(0.1),
                            lineWidth: isHovered ? 2 : 0.75
                        )
                )
                .shadow(color: .black.opacity(isHovered ? 0.28 : 0.14), radius: isHovered ? 12 : 5, y: isHovered ? 6 : 3)
                .scaleEffect(isHovered ? 1.04 : 1.0)
                .animation(Theme.springSnappy, value: isHovered)
                .onHover { hovering in
                    isHovered = hovering
                }

            Text(item.title)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
                .multilineTextAlignment(.center)
                .frame(width: width)
        }
        .frame(width: width)
    }
}

/// Horizontal scroll carousel with header, hover-activated glass navigation arrows (macOS 15+), and smooth scrolling.
public struct HorizontalSection<Content: View>: View {
    public let title: String
    public var subtitle: String? = nil
    public var onSeeMore: (() -> Void)? = nil
    @ViewBuilder public var content: () -> Content

    public init(
        title: String,
        subtitle: String? = nil,
        onSeeMore: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onSeeMore = onSeeMore
        self.content = content
    }

    public var body: some View {
        if #available(macOS 15.0, *) {
            HorizontalSection15(title: title, subtitle: subtitle, onSeeMore: onSeeMore, content: content)
        } else {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.title2.weight(.bold))
                        if let subtitle, !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if let onSeeMore {
                        Button("See All", action: onSeeMore)
                            .font(.subheadline.weight(.semibold))
                            .buttonStyle(.plain)
                            .foregroundStyle(Color.accentColor)
                    }
                }
                .padding(.horizontal, 28)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 18) {
                        content()
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 8)
                }
            }
        }
    }
}

@available(macOS 15.0, *)
private struct HorizontalSection15<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var onSeeMore: (() -> Void)? = nil
    @ViewBuilder var content: () -> Content

    @State private var scrollPosition = ScrollPosition(edge: .leading)
    @State private var currentOffsetX: CGFloat = 0
    @State private var contentWidth: CGFloat = 0
    @State private var containerWidth: CGFloat = 0
    @State private var isSectionHovered = false

    private var canScrollLeft: Bool { currentOffsetX > 12 }
    private var canScrollRight: Bool { contentWidth > containerWidth + 12 && currentOffsetX < (contentWidth - containerWidth - 12) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.title2.weight(.bold))
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()

                HStack(spacing: 8) {
                    if isSectionHovered && (canScrollLeft || canScrollRight) {
                        HStack(spacing: 6) {
                            scrollArrowButton(systemName: "chevron.left", enabled: canScrollLeft) {
                                withAnimation(Theme.springGentle) {
                                    scrollPosition.scrollTo(x: max(0, currentOffsetX - max(320, containerWidth * 0.72)))
                                }
                            }
                            scrollArrowButton(systemName: "chevron.right", enabled: canScrollRight) {
                                withAnimation(Theme.springGentle) {
                                    scrollPosition.scrollTo(x: min(max(0, contentWidth - containerWidth), currentOffsetX + max(320, containerWidth * 0.72)))
                                }
                            }
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    }

                    if let onSeeMore {
                        Button("See All", action: onSeeMore)
                            .font(.subheadline.weight(.semibold))
                            .buttonStyle(.plain)
                            .foregroundStyle(Color.accentColor)
                            .padding(.leading, 6)
                    }
                }
            }
            .padding(.horizontal, 28)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 18) {
                    content()
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 8)
            }
            .scrollPosition($scrollPosition)
            .onScrollGeometryChange(for: [CGFloat].self) { geo in
                [geo.contentOffset.x, geo.contentSize.width, geo.containerSize.width]
            } action: { _, values in
                currentOffsetX = values[0]
                contentWidth = values[1]
                containerWidth = values[2]
            }
        }
        .onHover { hovering in
            withAnimation(Theme.springSnappy) {
                isSectionHovered = hovering
            }
        }
    }

    private func scrollArrowButton(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.caption.weight(.bold))
                .foregroundStyle(enabled ? .primary : .tertiary)
                .frame(width: 26, height: 26)
                .glassSurface(in: Circle(), interactive: enabled)
        }
        .buttonStyle(TactileButtonStyle(pressedScale: 0.9))
        .disabled(!enabled)
    }
}
