import SwiftUI

/// Asynchronous artwork image loader with system placeholder.
public struct RemoteImage: View {
    public let urlString: String?
    public var contentMode: ContentMode = .fill
    public var cornerRadius: CGFloat = Theme.cornerSmall

    public init(urlString: String?, contentMode: ContentMode = .fill, cornerRadius: CGFloat = Theme.cornerSmall) {
        self.urlString = urlString
        self.contentMode = contentMode
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        Group {
            if let urlString, !urlString.isEmpty, let url = URL(string: urlString) {
                AsyncImage(url: url, transaction: Transaction(animation: .easeInOut(duration: 0.2))) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: contentMode)
                    case .failure:
                        placeholder
                    case .empty:
                        placeholder.redacted(reason: .placeholder)
                    @unknown default:
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private var placeholder: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            Image(systemName: "music.note")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }
}
