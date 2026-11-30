import Foundation
import ImageIO

/// Each site's own icon, for the Sites list. Fetched once from the site itself (its
/// apple-touch-icon, or failing that its favicon) and kept in Caches. Only the site is asked,
/// with no cookies; no icon service or anyone else is involved.
actor SiteIcons {
    static let shared = SiteIcons()

    /// Where each site's icon is looked for, best first.
    static let paths = ["/apple-touch-icon.png", "/favicon.ico"]
    /// A site with no icon is asked again after a week.
    static let retryAfter: TimeInterval = 7 * 24 * 3600
    static let largestIcon = 512 * 1024

    private var known: [String: Data] = [:]
    private var missing: Set<String> = []
    private var inFlight: [String: Task<Data?, Never>] = [:]

    private let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 8
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }()

    private static let directory: URL = {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return caches.appending(path: Bundle.main.bundleIdentifier ?? "eyezen").appending(path: "SiteIcons")
    }()

    /// The site's icon as image data, or nil if it hasn't got one (or can't be asked).
    func icon(for domain: String) async -> Data? {
        let domain = domain.lowercased()
        if let data = known[domain] { return data }
        guard !missing.contains(domain), Self.isFetchable(domain) else { return nil }
        if let running = inFlight[domain] { return await running.value }

        let task = Task { await load(domain) }
        inFlight[domain] = task
        let data = await task.value
        inFlight[domain] = nil
        if let data { known[domain] = data } else { missing.insert(domain) }
        return data
    }

    private func load(_ domain: String) async -> Data? {
        let file = Self.directory.appending(path: domain)
        let marker = Self.directory.appending(path: domain + ".missing")
        if let data = try? Data(contentsOf: file) { return data }
        if let checked = (try? FileManager.default.attributesOfItem(atPath: marker.path))?[.modificationDate] as? Date,
           Date.now.timeIntervalSince(checked) < Self.retryAfter {
            return nil
        }

        try? FileManager.default.createDirectory(at: Self.directory, withIntermediateDirectories: true)
        for path in Self.paths {
            guard let url = URL(string: "https://\(domain)\(path)") else { continue }
            var request = URLRequest(url: url)
            request.setValue("image/*", forHTTPHeaderField: "Accept")
            guard let (data, response) = try? await session.data(for: request),
                  (response as? HTTPURLResponse)?.statusCode == 200,
                  Self.isImage(data) else { continue }
            try? data.write(to: file, options: .atomic)
            try? FileManager.default.removeItem(at: marker)
            return data
        }
        FileManager.default.createFile(atPath: marker.path, contents: nil)
        return nil
    }

    /// A public host name worth asking: letters, digits, dots and dashes, with at least one dot,
    /// and not an IP address or a name that only means something on this network.
    nonisolated static func isFetchable(_ domain: String) -> Bool {
        let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789.-")
        guard domain.contains("."), !domain.hasPrefix("."), !domain.hasSuffix("."),
              domain.allSatisfy(allowed.contains) else { return false }
        if domain.split(separator: ".").allSatisfy({ $0.allSatisfy(\.isNumber) }) { return false }
        let local = [".local", ".localhost", ".internal", ".lan", ".home", ".test"]
        return !local.contains { domain.hasSuffix($0) }
    }

    /// Real image data of a sensible size: plenty of sites answer a missing icon with a web page.
    nonisolated static func isImage(_ data: Data) -> Bool {
        guard !data.isEmpty, data.count <= largestIcon,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { return false }
        return CGImageSourceGetType(source) != nil && CGImageSourceGetCount(source) > 0
    }
}
