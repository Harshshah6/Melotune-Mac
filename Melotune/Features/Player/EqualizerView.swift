import SwiftUI

/// 10-Band Graphic Equalizer view for macOS with live animated frequency curve and custom vertical faders.
public struct EqualizerView: View {
    @Environment(EqualizerEngine.self) private var eq
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        VStack(spacing: 20) {
            header
            controlsBar
            frequencyCurvePreview
            fadersSection
            preampSection
        }
        .padding(24)
        .frame(width: 660, height: 480)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous))
    }

    private var header: some View {
        HStack {
            Label("Equalizer", systemImage: "slider.vertical.3")
                .font(.title2.weight(.bold))
            Spacer()
            Toggle("Enabled", isOn: Bindable(eq).isEnabled)
                .toggleStyle(.switch)
            Button("Done") {
                dismiss()
            }
            .buttonStyle(.bordered)
            .keyboardShortcut(.cancelAction)
        }
    }

    private var controlsBar: some View {
        HStack(spacing: 12) {
            Text("Preset")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            Picker("", selection: Bindable(eq).currentPreset) {
                ForEach(Array(EqualizerEngine.presets.keys.sorted()), id: \.self) { name in
                    Text(name).tag(name)
                }
                if !EqualizerEngine.presets.keys.contains(eq.currentPreset) {
                    Text("Custom").tag("Custom")
                }
            }
            .pickerStyle(.menu)
            .frame(width: 170)
            .onChange(of: eq.currentPreset) { _, newPreset in
                if EqualizerEngine.presets.keys.contains(newPreset) {
                    withAnimation(Theme.springGentle) {
                        eq.applyPreset(newPreset)
                    }
                }
            }
            .disabled(!eq.isEnabled)

            Spacer()

            Button("Reset Flat") {
                withAnimation(Theme.springGentle) {
                    eq.reset()
                }
            }
            .buttonStyle(TactileButtonStyle())
            .foregroundStyle(Color.accentColor)
            .disabled(!eq.isEnabled)
        }
    }

    private var frequencyCurvePreview: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let points = eq.bands.enumerated().map { idx, gain -> CGPoint in
                let x = width * CGFloat(idx) / CGFloat(max(eq.bands.count - 1, 1))
                let normalized = CGFloat((12 - gain) / 24.0) // +12 at top (0), -12 at bottom (1)
                let y = 10 + normalized * (height - 20)
                return CGPoint(x: x, y: y)
            }

            ZStack {
                // Center 0dB reference line
                Path { path in
                    path.move(to: CGPoint(x: 0, y: height / 2))
                    path.addLine(to: CGPoint(x: width, y: height / 2))
                }
                .stroke(Color.primary.opacity(0.12), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                // Smooth response fill
                smoothCurvePath(points: points, closedToBottom: height)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.accentColor.opacity(eq.isEnabled ? 0.28 : 0.08),
                                Color.accentColor.opacity(0.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // Smooth response stroke
                smoothCurvePath(points: points, closedToBottom: nil)
                    .stroke(
                        eq.isEnabled ? Color.accentColor : Color.secondary.opacity(0.4),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                    )
            }
        }
        .frame(height: 64)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .fill(Color.primary.opacity(0.04))
        )
        .animation(Theme.springGentle, value: eq.bands)
    }

    private func smoothCurvePath(points: [CGPoint], closedToBottom: CGFloat?) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)

        for i in 1..<points.count {
            let prev = points[i - 1]
            let curr = points[i]
            let midX = (prev.x + curr.x) / 2
            path.addCurve(
                to: curr,
                control1: CGPoint(x: midX, y: prev.y),
                control2: CGPoint(x: midX, y: curr.y)
            )
        }

        if let bottom = closedToBottom, let last = points.last {
            path.addLine(to: CGPoint(x: last.x, y: bottom))
            path.addLine(to: CGPoint(x: first.x, y: bottom))
            path.closeSubpath()
        }
        return path
    }

    private var fadersSection: some View {
        HStack(spacing: 8) {
            ForEach(0..<10, id: \.self) { index in
                EQBandFader(
                    frequency: EqualizerEngine.frequencies[index],
                    gain: Binding(
                        get: { eq.bands[index] },
                        set: { eq.setBandGain(index: index, gain: $0) }
                    ),
                    isEnabled: eq.isEnabled
                )
            }
        }
        .padding(.vertical, 4)
        .opacity(eq.isEnabled ? 1.0 : 0.45)
    }

    private var preampSection: some View {
        HStack(spacing: 14) {
            Text("Preamp")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 52, alignment: .leading)

            ScrubberView(
                currentTime: Double(eq.preamp + 12),
                duration: 24
            ) { newValue in
                let snapped = (Float(newValue) - 12.0).rounded(.toNearestOrAwayFromZero)
                eq.preamp = max(-12, min(12, snapped))
            }
            .disabled(!eq.isEnabled)

            Text(gainString(eq.preamp))
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 54, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous))
        .opacity(eq.isEnabled ? 1.0 : 0.45)
    }

    private func gainString(_ gain: Float) -> String {
        if gain > 0 { return String(format: "+%.0fdB", gain) }
        if gain < 0 { return String(format: "%.0fdB", gain) }
        return "0 dB"
    }
}

/// Custom vertical audio fader built for macOS mouse/trackpad precision.
private struct EQBandFader: View {
    let frequency: String
    @Binding var gain: Float
    let isEnabled: Bool

    @State private var isHovered = false
    @State private var isDragging = false

    var body: some View {
        VStack(spacing: 8) {
            Text(gainBadge)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(gain == 0 ? .secondary : Color.accentColor)
                .frame(height: 14)

            GeometryReader { geo in
                let height = max(geo.size.height, 1)
                let midY = height / 2
                let normalized = CGFloat((12.0 - gain) / 24.0) // 0 at +12dB, 1 at -12dB
                let thumbY = min(max(normalized * height, 8), height - 8)

                ZStack {
                    // Track rail
                    Capsule()
                        .fill(Color.primary.opacity(0.12))
                        .frame(width: 5)

                    // Center 0dB tick mark
                    Rectangle()
                        .fill(Color.primary.opacity(0.25))
                        .frame(width: 14, height: 1)

                    // Active fill from 0dB center toward thumb
                    let fillHeight = abs(thumbY - midY)
                    let fillOffset = (thumbY + midY) / 2 - midY
                    Capsule()
                        .fill(isEnabled ? Color.accentColor : Color.secondary)
                        .frame(width: 5, height: max(2, fillHeight))
                        .offset(y: fillOffset)

                    // Fader knob
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.white)
                        .frame(width: isHovered || isDragging ? 22 : 18, height: 12)
                        .shadow(color: .black.opacity(0.28), radius: 3, y: 1)
                        .position(x: geo.size.width / 2, y: thumbY)
                }
                .contentShape(Rectangle())
                .onHover { hovering in
                    withAnimation(Theme.springSnappy) {
                        isHovered = hovering
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard isEnabled else { return }
                            isDragging = true
                            let fraction = min(max(value.location.y / height, 0), 1)
                            let rawGain = 12.0 - Float(fraction * 24.0)
                            let stepped = (rawGain * 2).rounded() / 2
                            gain = max(-12, min(12, stepped))
                        }
                        .onEnded { _ in
                            isDragging = false
                        }
                )
            }
            .frame(height: 165)

            Text(frequency)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var gainBadge: String {
        if gain > 0 { return String(format: "+%.1f", gain) }
        if gain < 0 { return String(format: "%.1f", gain) }
        return "0"
    }
}
