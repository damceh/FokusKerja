import Foundation
import Testing
@testable import FokusKerja

struct AppVersionTests {
    @Test(arguments: [("0.2.0", [0, 2, 0]), ("v1.10.3", [1, 10, 3]), ("2", [2]), ("1.2", [1, 2])])
    func parsesPlainAndVPrefixedVersions(text: String, components: [Int]) {
        #expect(AppVersion(text)?.components == components)
    }

    @Test(arguments: ["", "v", "1.2.3-beta", "1..2", "a.b", "1.2.3.4.5", "-1.0", "1.2.3 ", "V1.0"])
    func rejectsAnythingElse(text: String) {
        #expect(AppVersion(text) == nil)
    }

    @Test func comparesNumericallyNotAsText() throws {
        let low = try #require(AppVersion("0.9.0"))
        let high = try #require(AppVersion("0.10.0"))
        #expect(low < high)
        #expect(try #require(AppVersion("1.0")) == (try #require(AppVersion("1.0.0"))))
        #expect(try #require(AppVersion("1.0.1")) > (try #require(AppVersion("1.0"))))
    }
}

struct UpdateCheckerTests {
    private let current = AppVersion("0.2.0")!

    private func checker(
        status: Int = 200,
        body: String = #"{"tag_name":"v0.3.0"}"#,
        error: (any Error)? = nil,
        record: @escaping @Sendable (URLRequest) -> Void = { _ in }
    ) -> UpdateChecker {
        UpdateChecker(current: current) { request in
            record(request)
            if let error { throw error }
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            return (Data(body.utf8), response)
        }
    }

    @Test func aNewerReleaseIsOfferedWithOurOwnReleasePageLink() async {
        let outcome = await checker().check()
        #expect(outcome == .available(AppVersion("0.3.0")!, releasePage: URL(string: "https://github.com/damceh/FokusKerja/releases/tag/v0.3.0")!))
    }

    @Test func theLinkIsBuiltFromTheVersionNeverTakenFromTheResponse() async {
        let hostile = #"{"tag_name":"v0.3.0","html_url":"https://evil.example/download"}"#
        let outcome = await checker(body: hostile).check()
        guard case .available(_, let url) = outcome else {
            Issue.record("expected available, got \(outcome)")
            return
        }
        #expect(url.host == "github.com")
        #expect(url.path.hasPrefix("/damceh/FokusKerja/releases/tag/"))
    }

    @Test(arguments: [#"{"tag_name":"v0.2.0"}"#, #"{"tag_name":"v0.1.0"}"#])
    func theSameOrAnOlderReleaseMeansUpToDate(body: String) async {
        #expect(await checker(body: body).check() == .upToDate(current))
    }

    @Test(arguments: ["not json", "{}", #"{"tag_name":"nightly"}"#, #"{"tag_name":"v1.0.0-rc1"}"#, #"{"tag_name":42}"#])
    func anUnreadableAnswerIsAFailureNotAGuess(body: String) async {
        #expect(await checker(body: body).check() == .failed(.badResponse))
    }

    @Test(arguments: [(403, UpdateChecker.Failure.rateLimited), (429, .rateLimited), (404, .badResponse), (500, .badResponse)])
    func httpErrorsMapToAFailure(status: Int, failure: UpdateChecker.Failure) async {
        #expect(await checker(status: status).check() == .failed(failure))
    }

    @Test(arguments: [URLError.notConnectedToInternet, .timedOut, .cannotFindHost, .networkConnectionLost])
    func networkErrorsMeanOffline(code: URLError.Code) async {
        #expect(await checker(error: URLError(code)).check() == .failed(.offline))
    }

    @Test func sendsOneBareGETToTheReleasesEndpointAndNothingAboutTheUser() async {
        let seen = LockedBox<[URLRequest]>([])
        _ = await checker { request in seen.mutate { $0.append(request) } }.check()

        let requests = seen.value
        #expect(requests.count == 1)
        let request = requests[0]
        #expect(request.url == UpdateChecker.releasesAPI)
        #expect(request.url?.absoluteString == "https://api.github.com/repos/damceh/FokusKerja/releases/latest")
        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "FokusKerja")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
    }
}

/// A small lock-protected box so a `@Sendable` closure can record what it saw.
final class LockedBox<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Value
    init(_ value: Value) { stored = value }
    var value: Value { lock.withLock { stored } }
    func mutate(_ change: (inout Value) -> Void) { lock.withLock { change(&stored) } }
}
