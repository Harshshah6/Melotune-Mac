import SwiftUI

/// macOS About view displaying app details, GitHub links, and contributors.
public struct AboutView: View {
    @State private var contributors: [Contributors.Contributor] = []

    private let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                header
                linksGrid
                contributorsSection
                footer
            }
            .padding(32)
        }
        .navigationTitle("About Melotune")
        .task { await loadContributors() }
    }

    private var header: some View {
        VStack(spacing: 12) {
            Image("AppLogo")
                .resizable()
                .aspectRatio(1, contentMode: .fit)
                .frame(width: 96, height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.2), radius: 10, y: 5)

            Text("Melotune for Mac")
                .font(.system(size: 28, weight: .bold))

            Text("Free, ad-free music streaming with native macOS Liquid Glass design. No account required.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)

            Text("Version \(version)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var linksGrid: some View {
        VStack(spacing: 0) {
            linkRow("Source Code", systemImage: "chevron.left.forwardslash.chevron.right", url: "https://github.com/harshshah6/Melotune-Mac")
            Divider()
            linkRow("Website", systemImage: "globe", url: "https://harshshah6.github.io/melotune-web/")
            Divider()
            linkRow("Telegram", systemImage: "paperplane", url: "https://t.me/mel0tune")
            Divider()
            linkRow("Star on GitHub", systemImage: "star.fill", url: "https://github.com/harshshah6/Melotune-Mac")
        }
        .glassSurface(in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        .frame(maxWidth: 460)
    }

    private func linkRow(_ title: String, systemImage: String, url: String) -> some View {
        Link(destination: URL(string: url) ?? URL(string: "https://github.com")!) {
            HStack(spacing: 14) {
                Image(systemName: systemImage)
                    .frame(width: 20)
                    .foregroundStyle(Color.accentColor)
                Text(title)
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var contributorsSection: some View {
        if !contributors.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("Contributors")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(contributors) { contributor in
                            Link(destination: URL(string: contributor.profile) ?? URL(string: "https://github.com")!) {
                                VStack(spacing: 6) {
                                    RemoteImage(urlString: contributor.avatar, cornerRadius: 24)
                                        .frame(width: 48, height: 48)
                                    Text(contributor.name)
                                        .font(.caption)
                                        .lineLimit(1)
                                        .frame(width: 72)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .frame(maxWidth: 460)
        }
    }

    private var footer: some View {
        Text("Melotune is not affiliated with JioSaavn. Licensed under the MIT License.")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
    }

    private func loadContributors() async {
        guard let response = try? await ApiClient.shared.contributors() else { return }
        contributors = response.contributors ?? []
    }
}
