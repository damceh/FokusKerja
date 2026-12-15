import Foundation

extension KeyedDecodingContainer {
    /// Decodes `key`, or returns `fallback` when the key is absent.
    ///
    /// Persisted models use this so a field added in a newer build never makes older saved data
    /// undecodable, which would reset the user's XP, level and streak. A key that is present but
    /// malformed, including an explicit `null`, still throws: that is corruption, not an older
    /// format, and it must reach the "keep a copy of the unreadable data" path in `DailyStore`.
    func decode<T: Decodable>(_ key: Key, default fallback: @autoclosure () -> T) throws -> T {
        guard contains(key) else { return fallback() }
        return try decode(T.self, forKey: key)
    }
}
