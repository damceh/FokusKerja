import Foundation

extension KeyedDecodingContainer {
    /// Decodes `key`, or returns `fallback` when it is absent. Present but malformed values still throw.
    ///
    /// Persisted models use this so a field added in a newer build never makes older saved data
    /// undecodable, which would reset the user's XP, level and streak.
    func decode<T: Decodable>(_ key: Key, default fallback: @autoclosure () -> T) throws -> T {
        try decodeIfPresent(T.self, forKey: key) ?? fallback()
    }
}
