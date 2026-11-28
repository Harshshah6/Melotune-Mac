import SwiftUI

/// Album / playlist / song media card tailored for macOS with hover states.
public struct MediaCard: View {
    public let item: MediaItemModel
    public var width: CGFloat = 160
    public var onPlay: (() -> Void)? = nil

    @State private var isHovered = false

    public init(item: MediaItemModel, width: CGFloat = 160, onPlay: (() -> Void)? = nil) {
        self.item = item
        self.width = width
        self.onPlay = onPlay
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .bottomTrailing) {
                RemoteImage(urlString: item.image, cornerRadius: Theme.corner)
                    .frame(width: width, height: width)
                    .shadow(color: .black.opacity(isHovered ? 0.28 : 0.16), radius: isHovered ? 12 : 6, y: isHovered ? 6 : 3)
                    .scaleEffect(isHovered ? 1.02 : 1.0)

                if isHovered, let onPlay {
                    Button(action: onPlay) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.accentColor, in: Circle())
                            .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                    }
                    .buttonStyle(.plain)
                    .padding(8)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.15)) {
                    isHovered = hovering
                }
            }

            Text(item.title)
                .font(.headline)
                .lineLimit(1)
                .foregroundStyle(.primary)

            if !item.subtitle.isEmpty {
                Text(item.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(width: width, alignment: .leading)
    }
}

/// Circular artist avatar card.
public struct ArtistCard: View {
    public let item: MediaItemModel
    public var width: CGFloat = 130

    @State private var isHovered = false

    public init(item: MediaItemModel, width: CGFloat = 130) {
        self.item = item
        self.width = width
    }

    public var body: some View {
        VStack(spacing: 8) {
            RemoteImage(urlString: item.image, cornerRadius: width / 2)
                .frame(width: width, height: width)
                .shadow(color: .black.opacity(isHovered ? 0.25 : 0.12), radius: isHovered ? 8 : 4, y: 3)
                .scaleEffect(isHovered ? 1.04 : 1.0)
                .onHover { hovering in
                    withAnimation(.easeInOut(duration: 0.15)) {
                        isHovered = hovering
                    }
                }

            Text(item.title)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: width)
        }
        .frame(width: width)
    }
}

/// Horizontal scroll carousel with header and optional "See All" button.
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
        VStack(alignment: .leading, spacing: 12) {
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
            .padding(.horizontal, 24)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    content()
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 6)
            }
        }
    }
}
