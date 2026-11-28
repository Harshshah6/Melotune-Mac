import SwiftUI

/// 10-Band Graphic Equalizer view for macOS.
/// Includes bypass toggle, preset picker, preamp, and 10 frequency band vertical sliders.
public struct EqualizerView: View {
    @Environment(EqualizerEngine.self) private var eq
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        VStack(spacing: 20) {
            header
            controlsBar
            slidersSection
            preampSection
        }
        .padding(24)
        .frame(minWidth: 540, minHeight: 380)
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
        }
    }

    private var controlsBar: some View {
        HStack(spacing: 16) {
            Text("Preset:")
                .font(.subheadline)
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
            .frame(width: 160)
            .onChange(of: eq.currentPreset) { _, newPreset in
                if EqualizerEngine.presets.keys.contains(newPreset) {
                    eq.applyPreset(newPreset)
                }
            }
            .disabled(!eq.isEnabled)

            Spacer()

            Button("Reset to Flat") {
                eq.reset()
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
            .disabled(!eq.isEnabled)
        }
    }

    private var slidersSection: some View {
        HStack(alignment: .bottom, spacing: 14) {
            ForEach(0..<10, id: \.self) { index in
                VStack(spacing: 8) {
                    Text(gainString(eq.bands[index]))
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(eq.bands[index] == 0 ? .secondary : Color.accentColor)
                        .frame(height: 14)

                    Slider(
                        value: Binding(
                            get: { Double(eq.bands[index]) },
                            set: { eq.setBandGain(index: index, gain: Float($0)) }
                        ),
                        in: -12...12,
                        step: 0.5
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 140, height: 28)
                    .disabled(!eq.isEnabled)

                    Text(EqualizerEngine.frequencies[index])
                        .font(.system(size: 10, weight: .regular))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .frame(width: 44)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 8)
        .opacity(eq.isEnabled ? 1.0 : 0.45)
    }

    private var preampSection: some View {
        HStack(spacing: 14) {
            Text("Preamp")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            Slider(value: Bindable(eq).preamp, in: -12...12, step: 0.5)
                .disabled(!eq.isEnabled)

            Text(gainString(eq.preamp))
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 45, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous))
        .opacity(eq.isEnabled ? 1.0 : 0.45)
    }

    private func gainString(_ gain: Float) -> String {
        if gain > 0 {
            return String(format: "+%.1fdB", gain)
        } else if gain < 0 {
            return String(format: "%.1fdB", gain)
        } else {
            return "0 dB"
        }
    }
}
