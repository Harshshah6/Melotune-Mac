import Foundation

public final class AudioCache: @unchecked Sendable {
    public static let shared = AudioCache()

    private let directory: URL
    private let fileManager = FileManager.default
    private let maxBytes: Int64 = 400 * 1024 * 1024 // 400 MB
    private let lock = NSLock()
    private var inFlight: Set<String> = []
    private let session: URLSession

    private init() {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        directory = base.appendingPathComponent("com.harsh.shah.melotune.mac/audio-cache", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 600
        session = URLSession(configuration: config)
    }

    public func cachedFile(for remoteURL: URL) -> URL? {
        let file = fileURL(for: remoteURL)
        return fileManager.fileExists(atPath: file.path) ? file : nil
    }

    @MainActor
    public func cache(_ remoteURL: URL) {
        guard Preferences.shared.storeInCache else { return }
        guard NetworkMonitor.shared.isConnected, !NetworkMonitor.shared.isExpensive else { return }

        let key = remoteURL.absoluteString
        let file = fileURL(for: remoteURL)

        lock.lock()
        if inFlight.contains(key) || fileManager.fileExists(atPath: file.path) {
            lock.unlock()
            return
        }
        inFlight.insert(key)
        lock.unlock()

        let task = session.downloadTask(with: remoteURL) { [weak self] tempURL, response, error in
            guard let self else { return }
            defer {
                self.lock.lock()
                self.inFlight.remove(key)
                self.lock.unlock()
            }
            guard let tempURL, error == nil,
                  let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode) else { return }
            try? self.fileManager.removeItem(at: file)
            try? self.fileManager.moveItem(at: tempURL, to: file)
            self.trim()
        }
        task.resume()
    }

    public func clear() {
        try? fileManager.removeItem(at: directory)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    public func sizeInBytes() -> Int64 {
        ResponseCache.directorySize(directory)
    }

    private func trim() {
        let keys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey]
        guard let files = try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: keys) else {
            return
        }
        var entries: [(url: URL, date: Date, size: Int64)] = []
        var total: Int64 = 0
        for file in files {
            let values = try? file.resourceValues(forKeys: Set(keys))
            let size = Int64(values?.fileSize ?? 0)
            entries.append((file, values?.contentModificationDate ?? .distantPast, size))
            total += size
        }
        guard total > maxBytes else { return }
        for entry in entries.sorted(by: { $0.date < $1.date }) {
            try? fileManager.removeItem(at: entry.url)
            total -= entry.size
            if total <= maxBytes { break }
        }
    }

    private func fileURL(for remoteURL: URL) -> URL {
        let ext = remoteURL.pathExtension.isEmpty ? "m4a" : remoteURL.pathExtension
        return directory.appendingPathComponent(ResponseCache.hash(remoteURL.absoluteString) + "." + ext)
    }
}
