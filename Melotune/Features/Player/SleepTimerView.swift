import SwiftUI

/// Sleep timer modal / popover view for macOS.
public struct SleepTimerView: View {
    @Environment(SleepTimerManager.self) private var timer
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        VStack(spacing: 20) {
            HStack {
                Label("Sleep Timer", systemImage: "moon.zzz.fill")
                    .font(.title2.weight(.bold))
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }

            if timer.isActive {
                activeTimerCard
            } else {
                Text("Select when playback should automatically pause.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            optionsGrid
        }
        .padding(24)
        .frame(minWidth: 420)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.cornerLarge, style: .continuous))
    }

    private var activeTimerCard: some View {
        VStack(spacing: 8) {
            Text("Time Remaining")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(timer.formattedRemainingTime)
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(Color.accentColor)

            HStack(spacing: 12) {
                if !timer.isEndOfTrack {
                    Button("+5 Min") {
                        timer.addMinutes(5)
                    }
                    .buttonStyle(.bordered)
                }

                Button("Cancel Timer", role: .destructive) {
                    timer.stop()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
    }

    private var optionsGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                timerButton(title: "15 Minutes", minutes: 15)
                timerButton(title: "30 Minutes", minutes: 30)
            }
            HStack(spacing: 10) {
                timerButton(title: "45 Minutes", minutes: 45)
                timerButton(title: "60 Minutes", minutes: 60)
            }
            Button {
                timer.startEndOfTrack()
            } label: {
                Label("End of Current Track", systemImage: "forward.end.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
        }
    }

    private func timerButton(title: String, minutes: Int) -> some View {
        Button {
            timer.start(duration: TimeInterval(minutes * 60))
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
        }
        .buttonStyle(.bordered)
    }
}
