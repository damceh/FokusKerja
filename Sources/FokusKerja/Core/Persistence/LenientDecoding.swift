import Foundation

extension KeyedDecodingContainer {
    /// Decodes `key`, or returns `fallback` when the key is absent.
    ///
    /// Persisted models use this so a field added in a newer build never makes older saved data
    /// undecodable, which would reset the user's XP, level and streak. For a non-optional `T`, a key
    /// that is present but malformed, including an explicit `null`, still throws: that is corruption,
    /// not an older format, and `DailyStore.load()` then copies the data to `unreadableKey(for:)`.
    /// Optional fields use `decodeIfPresent` instead, where `null` and a missing key both mean `nil`.
    func decode<T: Decodable>(_ key: Key, default fallback: @autoclosure () -> T) throws -> T {
        guard contains(key) else { return fallback() }
        return try decode(T.self, forKey: key)
    }
}
