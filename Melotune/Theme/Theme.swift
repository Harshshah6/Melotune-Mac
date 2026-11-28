import SwiftUI

/// Pure native macOS design system.
/// Features macOS 26 Tahoe Liquid Glass surfaces, tactile animations, and adaptive materials.
public enum Theme {
    public static let corner: CGFloat = 14
    public static let cornerSmall: CGFloat = 9
    public static let cornerLarge: CGFloat = 20

    public static var accent: Color {
        Color.accentColor
    }

    /// Snappy tactile spring for buttons, hover scales, and control toggles.
    public static let springSnappy = Animation.spring(response: 0.28, dampingFraction: 0.8)

    /// Smooth gentle spring for layout shifts, hero panels, and EQ curves.
    public static let springGentle = Animation.spring(response: 0.45, dampingFraction: 0.86)
}

/// Liquid Glass surface modifier for macOS 26+, falling back to system materials.
public struct GlassSurface<S: Shape>: ViewModifier {
    let shape: S
    let tint: Color?
    let interactive: Bool

    public init(shape: S, tint: Color? = nil, interactive: Bool = false) {
        self.shape = shape
        self.tint = tint
        self.interactive = interactive
    }

    public func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            content.glassEffect(resolvedGlass(), in: shape)
        } else {
            fallbackSurface(content)
        }
        #else
        fallbackSurface(content)
        #endif
    }

    private func fallbackSurface(_ content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: shape)
            .overlay(
                shape.stroke(Color.white.opacity(0.14), lineWidth: 0.75)
            )
    }

    #if compiler(>=6.2)
    @available(macOS 26.0, *)
    private func resolvedGlass() -> Glass {
        var glass: Glass = .regular
        if let tint { glass = glass.tint(tint) }
        if interactive { glass = glass.interactive() }
        return glass
    }
    #endif
}

/// Tactile pressable scale style for interactive buttons and cards on macOS.
public struct TactileButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.96

    public init(pressedScale: CGFloat = 0.96) {
        self.pressedScale = pressedScale
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(Theme.springSnappy, value: configuration.isPressed)
    }
}

/// Animated shimmer skeleton effect for loading placeholders.
public struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1

    public func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [
                            .clear,
                            Color.white.opacity(0.14),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 0.7)
                    .offset(x: phase * geo.size.width * 1.4)
                }
                .clipped()
            )
            .onAppear {
                withAnimation(.linear(duration: 1.35).repeatForever(autoreverses: false)) {
                    phase = 1.2
                }
            }
    }
}

public extension View {
    func glassSurface<S: Shape>(
        in shape: S,
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        modifier(GlassSurface(shape: shape, tint: tint, interactive: interactive))
    }

    func liquidCard(cornerRadius: CGFloat = Theme.corner) -> some View {
        self.glassSurface(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    func shimmer() -> some View {
        modifier(ShimmerModifier())
    }
}

/// Liquid Glass container panel for macOS controls, dock, and sidebars.
public struct GlassPanel<Content: View>: View {
    var cornerRadius: CGFloat = Theme.corner
    var tint: Color? = nil
    var interactive: Bool = false
    @ViewBuilder var content: () -> Content

    public init(cornerRadius: CGFloat = Theme.corner, tint: Color? = nil, interactive: Bool = false, @ViewBuilder content: @escaping () -> Content) {
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.interactive = interactive
        self.content = content
    }

    public var body: some View {
        content()
            .glassSurface(
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
                tint: tint,
                interactive: interactive
            )
    }
}

/// Liquid Glass interactive button for macOS 26+.
public struct GlassButton<Label: View>: View {
    var tint: Color? = nil
    var action: () -> Void
    @ViewBuilder var label: () -> Label

    public init(tint: Color? = nil, action: @escaping () -> Void, @ViewBuilder label: @escaping () -> Label) {
        self.tint = tint
        self.action = action
        self.label = label
    }

    public var body: some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            Button(action: action) {
                label()
            }
            .buttonStyle(.glass)
            .tint(tint)
        } else {
            Button(action: action) {
                label()
            }
            .buttonStyle(.borderedProminent)
            .tint(tint)
        }
        #else
        Button(action: action) {
            label()
        }
        .buttonStyle(.borderedProminent)
        .tint(tint)
        #endif
    }
}
