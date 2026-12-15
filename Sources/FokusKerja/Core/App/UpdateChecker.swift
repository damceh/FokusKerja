import Foundation

/// Asks GitHub whether a newer FokusKerja release exists. This is the app's only network request,
/// and it happens only when the user chooses "Check for Updates…".
///
/// The request is a bare `GET` with no identifier, no cookies and no body, so it tells GitHub
/// nothing beyond what any visitor to the releases page tells it. The link offered to the user is
/// built here from the validated version, never copied from the response.
struct UpdateChecker: Sendable {
    enum Outcome: Equatable, Sendable {
        case upToDate(AppVersion)
        case available(AppVersion, releasePage: URL)
        case failed(Failure)
    }

    enum Failure: Equatable, Sendable {
        case offline
        case rateLimited
        case badResponse
    }

    typealias Fetch = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

    static let releasesAPI = URL(string: "https://api.github.com/repos/damceh/FokusKerja/releases/latest")!
    static let releasesPage = URL(string: "https://github.com/damceh/FokusKerja/releases")!

    private let current: AppVersion
    private let fetch: Fetch

    init(current: AppVersion, fetch: @escaping Fetch = UpdateChecker.liveFetch) {
        self.current = current
        self.fetch = fetch
    }

    func check() async -> Outcome {
        var request = URLRequest(url: Self.releasesAPI, timeoutInterval: 10)
        request.httpMethod = "GET"
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("FokusKerja", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await fetch(request)
        } catch is URLError {
            return .failed(.offline)
        } catch {
            return .failed(.badResponse)
        }

        switch response.statusCode {
        case 200: break
        case 403, 429: return .failed(.rateLimited)
        default: return .failed(.badResponse)
        }

        struct Release: Decodable { let tag_name: String }
        guard
            let release = try? JSONDecoder().decode(Release.self, from: data),
            let latest = AppVersion(release.tag_name)
        else { return .failed(.badResponse) }

        guard latest > current else { return .upToDate(current) }
        return .available(latest, releasePage: Self.releasesPage.appending(path: "tag/v\(latest)"))
    }

    /// An ephemeral session keeps no cookies, cache or credentials between checks.
    static let liveFetch: Fetch = { request in
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 10
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }
}
