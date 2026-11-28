import SwiftUI

/// Subtle, atmospheric blurred artwork backdrop that gives Liquid Glass surfaces rich visual depth.
public struct AmbientBackdrop: View {
    public let imageURL: String?
    public var intensity: Double = 0.28

    public init(imageURL: String?, intensity: Double = 0.28) {
        self.imageURL = imageURL
        self.intensity = intensity
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack {
                if let imageURL, !imageURL.isEmpty {
                    RemoteImage(urlString: imageURL, cornerRadius: 0)
                        .frame(width: geo.size.width * 1.2, height: geo.size.height * 1.2)
                        .blur(radius: 90)
                        .saturation(1.35)
                        .opacity(intensity)
                        .position(x: geo.size.width * 0.5, y: geo.size.height * 0.35)
                        .id(imageURL)
                        .transition(.opacity.animation(.easeInOut(duration: 0.9)))
                } else {
                    RadialGradient(
                        colors: [
                            Color.accentColor.opacity(0.14),
                            Color.clear
                        ],
                        center: .topTrailing,
                        startRadius: 40,
                        endRadius: max(geo.size.width, geo.size.height) * 0.8
                    )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}
