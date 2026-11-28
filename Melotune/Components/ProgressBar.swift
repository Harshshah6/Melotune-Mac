import SwiftUI

/// Responsive, draggable, and clickable progress bar for macOS audio scrubbing.
public struct ScrubberView: View {
    public let currentTime: Double
    public let duration: Double
    public let onSeek: (Double) -> Void

    @State private var isDragging = false
    @State private var dragPosition: Double = 0
    @State private var isHovered = false

    public init(currentTime: Double, duration: Double, onSeek: @escaping (Double) -> Void) {
        self.currentTime = currentTime
        self.duration = duration
        self.onSeek = onSeek
    }

    private var displayTime: Double {
        if isDragging {
            return dragPosition
        }
        return currentTime
    }

    private var progress: Double {
        guard duration > 0 else { return 0 }
        return min(max(displayTime / duration, 0), 1)
    }

    public var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let trackHeight: CGFloat = (isHovered || isDragging) ? 6 : 4
            let thumbSize: CGFloat = (isHovered || isDragging) ? 12 : 0

            ZStack(alignment: .leading) {
                // Background track
                Capsule()
                    .fill(Color.primary.opacity(0.12))
                    .frame(height: trackHeight)

                // Active accent fill
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: max(0, width * progress), height: trackHeight)

                // Draggable thumb indicator
                if isHovered || isDragging {
                    Circle()
                        .fill(Color.white)
                        .frame(width: thumbSize, height: thumbSize)
                        .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
                        .offset(x: max(0, min(width - thumbSize, width * progress - thumbSize / 2)))
                }
            }
            .frame(height: 16)
            .contentShape(Rectangle())
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.15)) {
                    isHovered = hovering
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isDragging = true
                        let fraction = min(max(value.location.x / width, 0), 1)
                        dragPosition = fraction * max(duration, 0)
                    }
                    .onEnded { value in
                        let fraction = min(max(value.location.x / width, 0), 1)
                        let targetTime = fraction * max(duration, 0)
                        isDragging = false
                        onSeek(targetTime)
                    }
            )
        }
        .frame(height: 16)
    }
}
