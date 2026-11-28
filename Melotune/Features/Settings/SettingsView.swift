import SwiftUI

/// macOS native Settings view.
public struct SettingsView: View {
    @Environment(Preferences.self) private var prefs
    @State private var cacheSize: Int64 = 0

    private let qualities = ["320kbps", "160kbps", "96kbps", "48kbps", "12kbps"]

    public init() {}

    public var body: some View {
        Form {
            Section("Playback") {
                Picker("Track Quality", selection: Bindable(prefs).trackQuality) {
                    ForEach(qualities, id: \.self) { Text($0).tag($0) }
                }
                Toggle("High Quality Track", isOn: Bindable(prefs).highQualityTrack)
                Toggle("Play in Background", isOn: Bindable(prefs).playInBackground)
                Toggle("Autoplay Recommendations", isOn: Bindable(prefs).isAutoplayEnabled)
            }

            Section("Content") {
                Picker("Home Language", selection: Bindable(prefs).homeLanguage) {
                    ForEach(HomeLanguage.allCases) { Text($0.rawValue).tag($0.rawValue) }
                }
                Toggle("Show Explicit Content", isOn: Bindable(prefs).explicitContent)
            }

            Section("Appearance") {
                Picker("Theme Appearance", selection: Bindable(prefs).theme) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
            }

            Section("Storage & Cache") {
                LabeledContent("Cached Audio & API Data", value: cacheSizeText)
                Button("Clear Cache") {
                    ResponseCache.shared.clear()
                    AudioCache.shared.clear()
                    URLCache.shared.removeAllCachedResponses()
                    cacheSize = 0
                }
            }

            Section("About") {
                NavigationLink {
                    AboutView()
                } label: {
                    Label("About Melotune", systemImage: "info.circle")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
        .onAppear {
            cacheSize = ResponseCache.shared.sizeInBytes() + AudioCache.shared.sizeInBytes()
        }
    }

    private var cacheSizeText: String {
        ByteCountFormatter.string(fromByteCount: cacheSize, countStyle: .file)
    }
}
