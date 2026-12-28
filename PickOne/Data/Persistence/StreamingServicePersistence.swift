import Foundation

protocol StreamingServiceCacheStore: Sendable {
    func read(region: ViewingRegion) throws -> Data?
    func replace(_ data: Data, region: ViewingRegion) throws
}

/// Keeps one file per region.
struct CachesStreamingServiceStore: StreamingServiceCacheStore {
    private let directoryURL: URL

    init(directoryURL: URL? = nil) throws {
        if let directoryURL {
            self.directoryURL = directoryURL
        } else {
            self.directoryURL = try FileManager.default.url(
                for: .cachesDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            ).appending(path: "PickOne/StreamingServices", directoryHint: .isDirectory)
        }
    }

    func read(region: ViewingRegion) throws -> Data? {
        let url = fileURL(region)
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
            return nil
        }
        return try Data(contentsOf: url)
    }

    func replace(_ data: Data, region: ViewingRegion) throws {
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        try data.write(to: fileURL(region), options: .atomic)
    }

    private func fileURL(_ region: ViewingRegion) -> URL {
        let code = String(region.code.filter { $0.isASCII && $0.isLetter })
        return directoryURL.appending(path: "streaming-services-\(code).json")
    }
}

struct UnavailableStreamingServiceCacheStore: StreamingServiceCacheStore {
    func read(region _: ViewingRegion) throws -> Data? {
        nil
    }

    func replace(_: Data, region _: ViewingRegion) throws {
        throw CocoaError(.fileWriteUnknown)
    }
}
