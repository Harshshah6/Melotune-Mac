import SwiftUI

/// Responsive, draggable, and clickable progress bar for macOS audio scrubbing with hover preview.
public struct ScrubberView: View {
    public let currentTime: Double
    public let duration: Double
    public var onScrub: ((Double?) -> Void)? = nil
    public let onSeek: (Double) -> Void

    @State private var isDragging = false
    @State private var dragPosition: Double = 0
    @State private var isHovered = false

    public init(
        currentTime: Double,
        duration: Double,
        onScrub: ((Double?) -> Void)? = nil,
        onSeek: @escaping (Double) -> Void
    ) {
        self.currentTime = currentTime
        self.duration = duration
        self.onScrub = onScrub
        self.onSeek = onSeek
    }

    private var displayTime: Double {
        isDragging ? dragPosition : currentTime
    }

    private var progress: Double {
        guard duration > 0 else { return 0 }
        return min(max(displayTime / duration, 0), 1)
    }

    public var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width, 1)
            let trackHeight: CGFloat = (isHovered || isDragging) ? 6 : 4
            let thumbSize: CGFloat = (isHovered || isDragging) ? 13 : 0

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.14))
                    .frame(height: trackHeight)

                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: max(0, width * progress), height: trackHeight)

                if isHovered || isDragging {
                    Circle()
                        .fill(Color.white)
                        .frame(width: thumbSize, height: thumbSize)
                        .shadow(color: .black.opacity(0.32), radius: 3, y: 1)
                        .offset(x: max(0, min(width - thumbSize, width * progress - thumbSize / 2)))
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(height: 18)
            .contentShape(Rectangle())
            .onHover { hovering in
                withAnimation(Theme.springSnappy) {
                    isHovered = hovering
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isDragging = true
                        let fraction = min(max(value.location.x / width, 0), 1)
                        let target = fraction * max(duration, 0)
                        dragPosition = target
                        onScrub?(target)
                    }
                    .onEnded { value in
                        let fraction = min(max(value.location.x / width, 0), 1)
                        let targetTime = fraction * max(duration, 0)
                        isDragging = false
                        onScrub?(nil)
                        onSeek(targetTime)
                    }
            )
        }
        .frame(height: 18)
    }
}
