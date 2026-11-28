import Foundation

/// Encodes and decodes user libraries in both native JSON and Android-compatible JSON schemas.
public enum LibraryBackupCodec {
    public struct ExportPayload: Codable {
        public let saved_libraries: SavedLibrariesWrapper
        public let libraries_details: [String: String]?

        public struct SavedLibrariesWrapper: Codable {
            public let lists: [SavedLibrary]
        }
    }

    public static func exportJSON(libraries: [SavedLibrary]) throws -> Data {
        let wrapper = ExportPayload.SavedLibrariesWrapper(lists: libraries)
        var details: [String: String] = [:]
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        for lib in libraries {
            if let data = try? encoder.encode(lib), let str = String(data: data, encoding: .utf8) {
                details[lib.id] = str
            }
        }

        let payload = ExportPayload(saved_libraries: wrapper, libraries_details: details)
        return try encoder.encode(payload)
    }

    public static func importJSON(from data: Data) throws -> [SavedLibrary] {
        let decoder = JSONDecoder()

        // 1. Try Android-style ExportPayload schema
        if let payload = try? decoder.decode(ExportPayload.self, from: data) {
            return payload.saved_libraries.lists
        }

        // 2. Try direct array of SavedLibrary
        if let directList = try? decoder.decode([SavedLibrary].self, from: data) {
            return directList
        }

        throw DecodingError.dataCorrupted(
            DecodingError.Context(codingPath: [], debugDescription: "Unrecognized playlist backup format")
        )
    }
}
