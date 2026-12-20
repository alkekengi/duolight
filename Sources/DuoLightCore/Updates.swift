import Foundation

/// What GitHub says about the newest release.
public enum UpdateStatus: Equatable, Sendable {
    case checking, latest, available(String), noReleases, failed

    /// Asks only when called: DuoLight never checks by itself in the background.
    public static func check(installed: String) async -> UpdateStatus {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/alkekengi/duolight/releases/latest")!, timeoutInterval: 10)
        request.setValue("DuoLight", forHTTPHeaderField: "User-Agent")
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        guard let (data, response) = try? await session.data(for: request), let http = response as? HTTPURLResponse else { return .failed }
        return read(status: http.statusCode, data: data, installed: installed)
    }

    public static func read(status: Int, data: Data, installed: String) -> UpdateStatus {
        struct Release: Decodable { let tag_name: String }
        if status == 404 { return .noReleases }
        guard status == 200, let release = try? JSONDecoder().decode(Release.self, from: data),
              let newest = numbers(release.tag_name), let mine = numbers(installed) else { return .failed }
        return mine.lexicographicallyPrecedes(newest) ? .available(release.tag_name) : .latest
    }

    /// "v1.2" → [1, 2, 0, 0]
    private static func numbers(_ version: String) -> [Int]? {
        let plain = version.drop { $0 == "v" || $0 == "V" }.prefix { $0 != "-" && $0 != "+" }
        let parts = plain.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !parts.contains(nil), parts.count <= 4 else { return nil }
        return parts.compactMap { $0 } + Array(repeating: 0, count: 4 - parts.count)
    }
}
