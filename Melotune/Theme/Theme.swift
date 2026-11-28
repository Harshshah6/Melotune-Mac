import SwiftUI

/// Pure native macOS design system.
/// Features macOS 26 Tahoe Liquid Glass surfaces with seamless material fallbacks.
public enum Theme {
    public static let corner: CGFloat = 12
    public static let cornerSmall: CGFloat = 8
    public static let cornerLarge: CGFloat = 16

    public static var accent: Color {
        Color.accentColor
    }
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
        if #available(macOS 26.0, *) {
            content.glassEffect(resolvedGlass(), in: shape)
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(
                    shape.stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                )
        }
    }

    @available(macOS 26.0, *)
    private func resolvedGlass() -> Glass {
        var glass: Glass = .regular
        if let tint { glass = glass.tint(tint) }
        if interactive { glass = glass.interactive() }
        return glass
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
    var action: () -> Void
    @ViewBuilder var label: () -> Label

    public init(action: @escaping () -> Void, @ViewBuilder label: @escaping () -> Label) {
        self.action = action
        self.label = label
    }

    public var body: some View {
        if #available(macOS 26.0, *) {
            Button(action: action) {
                label()
            }
            .buttonStyle(.glass)
        } else {
            Button(action: action) {
                label()
            }
            .buttonStyle(.borderedProminent)
        }
    }
}
