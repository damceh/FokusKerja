import Foundation

/// A release version such as `0.2.0`, compared number by number (`0.10.0` is newer than `0.9.0`).
///
/// Strict on purpose: a tag that is not plain numbers (`1.0.0-rc1`, `nightly`) is not a version we
/// can reason about, and the update check reports a failure for it instead of guessing.
struct AppVersion: Comparable, Sendable, CustomStringConvertible {
    let components: [Int]

    /// Accepts `1`, `1.2`, `1.2.3` and the same with one leading lowercase `v`.
    init?(_ text: String) {
        let digits = text.hasPrefix("v") ? String(text.dropFirst()) : text
        let parts = digits.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(parts.count) else { return nil }
        var numbers: [Int] = []
        for part in parts {
            guard !part.isEmpty, part.allSatisfy({ $0.isASCII && $0.isNumber }), let number = Int(part) else { return nil }
            numbers.append(number)
        }
        components = numbers
    }

    /// The running app's `CFBundleShortVersionString`, or `nil` when run outside a bundle.
    static var current: AppVersion? {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String).flatMap(AppVersion.init)
    }

    var description: String { components.map(String.init).joined(separator: ".") }

    static func == (lhs: AppVersion, rhs: AppVersion) -> Bool { !(lhs < rhs) && !(rhs < lhs) }

    static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        for index in 0..<max(lhs.components.count, rhs.components.count) {
            let left = index < lhs.components.count ? lhs.components[index] : 0
            let right = index < rhs.components.count ? rhs.components[index] : 0
            if left != right { return left < right }
        }
        return false
    }
}
