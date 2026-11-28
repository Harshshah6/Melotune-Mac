import Foundation

public final class ResponseCache: @unchecked Sendable {
    public static let shared = ResponseCache()

    private let directory: URL
    private let fileManager = FileManager.default
    private let ioQueue = DispatchQueue(label: "com.harsh.shah.melotune.mac.response-cache", qos: .utility)

    private init() {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        directory = base.appendingPathComponent("com.harsh.shah.melotune.mac/api-cache", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    public func store(_ data: Data, for url: URL) {
        let file = fileURL(for: url)
        ioQueue.async { [data] in
            try? data.write(to: file, options: .atomic)
        }
    }

    public func data(for url: URL) -> Data? {
        try? Data(contentsOf: fileURL(for: url))
    }

    public func clear() {
        try? fileManager.removeItem(at: directory)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    public func sizeInBytes() -> Int64 {
        Self.directorySize(directory)
    }

    public static func directorySize(_ dir: URL) -> Int64 {
        let keys: [URLResourceKey] = [.fileSizeKey, .isRegularFileKey]
        guard let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: keys) else {
            return 0
        }
        return files.reduce(into: Int64(0)) { total, file in
            let values = try? file.resourceValues(forKeys: Set(keys))
            total += Int64(values?.fileSize ?? 0)
        }
    }

    private func fileURL(for url: URL) -> URL {
        directory.appendingPathComponent(Self.hash(url.absoluteString) + ".json")
    }

    public static func hash(_ string: String) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in string.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x1_0000_0000_01b3
        }
        return String(hash, radix: 16)
    }
}
