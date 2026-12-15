import Foundation
import Testing
@testable import FokusKerja

/// Guards `Resources/Localizable.xcstrings`: the Indonesian translation is complete, keeps the
/// placeholders of the English text, matches the strings the code really asks for, and compiles to
/// a bundle that the interpolated keys resolve in.
///
/// The compiler's own string extraction is not reliable in this toolchain, so the catalog is kept
/// by hand and these tests are what keeps it honest.
struct LocalizationCatalogTests {
    private static let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private static let catalogURL = root.appending(path: "Resources/Localizable.xcstrings")
    private static let sourcesURL = root.appending(path: "Sources/FokusKerja")

    private struct Entry {
        let key: String
        /// Language code to (state, value), for every translation the catalog has.
        let translations: [String: (state: String?, value: String?)]
    }

    /// The languages the app declares besides its English source, from `Info.plist`.
    private static func translatedLanguages() throws -> [String] {
        let data = try Data(contentsOf: root.appending(path: "Info.plist"))
        let plist = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let declared = try #require(plist["CFBundleLocalizations"] as? [String])
        return declared.filter { $0 != "en" }.sorted()
    }

    private static func loadCatalog() throws -> [Entry] {
        let data = try Data(contentsOf: catalogURL)
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["sourceLanguage"] as? String == "en")
        let strings = try #require(json["strings"] as? [String: [String: Any]])
        return strings.map { key, value in
            var translations: [String: (state: String?, value: String?)] = [:]
            for (language, localization) in (value["localizations"] as? [String: Any]) ?? [:] {
                let unit = (localization as? [String: Any])?["stringUnit"] as? [String: Any]
                translations[language] = (unit?["state"] as? String, unit?["value"] as? String)
            }
            return Entry(key: key, translations: translations)
        }.sorted { $0.key < $1.key }
    }

    /// `%@`, `%lld`, `%lf` and `%%` in order, so a translation cannot drop or swap an argument.
    private static func placeholders(in text: String) -> [String] {
        text.matches(of: /%(?:lld|lf|@|%)/).map { String($0.output) }
    }

    private static func hasLetters(_ text: String) -> Bool {
        text.contains { $0.isLetter }
    }

    /// Every Swift source, with the `\` line continuations of multi-line literals joined.
    private static func sourceText() throws -> String {
        let files = FileManager.default.enumerator(at: sourcesURL, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []
        var all = ""
        for file in files.sorted(by: { $0.path < $1.path }) {
            all += try String(contentsOf: file, encoding: .utf8) + "\n"
        }
        return all.replacing(/\\\n[ \t]*/, with: "")
    }

    // MARK: Catalog

    @Test func theCatalogAndInfoPlistDeclareTheSameLanguages() throws {
        let declared = try Self.translatedLanguages()
        let inCatalog = Set(try Self.loadCatalog().flatMap { $0.translations.keys }).subtracting(["en"])

        #expect(declared == inCatalog.sorted(), "CFBundleLocalizations \(declared) vs catalog \(inCatalog.sorted())")
        #expect(declared.contains("id"))
    }

    @Test func everyKeyHasACompleteTranslationInEveryDeclaredLanguage() throws {
        let catalog = try Self.loadCatalog()
        #expect(catalog.count > 100)

        for language in try Self.translatedLanguages() {
            for entry in catalog {
                let translation = entry.translations[language]
                #expect(translation?.state == "translated", "[\(language)] \(entry.key): state is \(translation?.state ?? "missing")")
                #expect(translation?.value?.isEmpty == false, "[\(language)] \(entry.key): no text")
            }
        }
    }

    @Test func aTranslationKeepsTheEnglishPlaceholders() throws {
        for language in try Self.translatedLanguages() {
            for entry in try Self.loadCatalog() {
                let translated = Self.placeholders(in: entry.translations[language]?.value ?? "")
                #expect(translated == Self.placeholders(in: entry.key), "[\(language)] \(entry.key) -> \(entry.translations[language]?.value ?? "")")
            }
        }
    }

    @Test func noKeyIsLeftOverFromCode() throws {
        let source = try Self.sourceText()
        for entry in try Self.loadCatalog() where Self.hasLetters(entry.key) {
            let parts = entry.key.split(separator: /%(?:lld|lf|@)/, omittingEmptySubsequences: false).map(String.init)
            let pattern = parts.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: #"\\\([^\n]*?\)"#)
            let found = source.range(of: pattern, options: .regularExpression) != nil
            #expect(found, "Not used by any source file any more: \(entry.key)")
        }
    }

    /// The literals the code hands to SwiftUI or to `String(localized:)`, as the catalog key they
    /// would produce, with `\(…)` standing for any placeholder.
    private static func literalsInCode(_ source: String) -> [String] {
        let patterns = [
            #"\b(?:Text|Button|Label|Toggle|TextField)\("((?:[^"\\\n]|\\[^(]|\\\([^\n]*?\))*)""#,
            #"\.(?:help|accessibilityLabel|accessibilityValue|accessibilityHint)\("((?:[^"\\\n]|\\[^(]|\\\([^\n]*?\))*)""#,
            #"String\(localized: "((?:[^"\\\n]|\\[^(]|\\\([^\n]*?\))*)""#,
        ]
        var found = Set<String>()
        for pattern in patterns {
            let regex = try! NSRegularExpression(pattern: pattern)
            let range = NSRange(source.startIndex..., in: source)
            for match in regex.matches(in: source, range: range) {
                if let r = Range(match.range(at: 1), in: source) { found.insert(String(source[r])) }
            }
        }
        return found.sorted()
    }

    @Test func everyLiteralTheCodeLocalizesIsInTheCatalog() throws {
        let source = try Self.sourceText()
        let keys = try Self.loadCatalog().map(\.key)
        let literals = Self.literalsInCode(source)
        #expect(literals.count > 80, "the scan found only \(literals.count) literals; its patterns probably broke")

        for literal in literals {
            let parts = Self.textParts(of: literal)
            // Text that is only numbers and symbols (`\(a) / \(b)`) has nothing to translate.
            guard Self.hasLetters(parts.joined()) else { continue }
            let pattern = "^" + parts.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "(?:%@|%lld|%lf)") + "$"
            let found = keys.contains { $0.range(of: pattern, options: .regularExpression) != nil }
            #expect(found, "Missing from Localizable.xcstrings: \(literal)")
        }
    }

    /// The text between the `\(…)` interpolations of a Swift string literal. Parentheses inside an
    /// interpolation are balanced, so `\(f(x)) left` splits into `""` and `" left"`.
    private static func textParts(of literal: String) -> [String] {
        var parts: [String] = []
        var current = ""
        var depth = 0
        var iterator = literal.makeIterator()
        var previous: Character?
        while let character = iterator.next() {
            if depth > 0 {
                if character == "(" { depth += 1 }
                if character == ")" { depth -= 1; if depth == 0 { previous = nil; continue } }
                previous = character
                continue
            }
            if previous == "\\", character == "(" {
                current.removeLast()   // the backslash
                parts.append(current)
                current = ""
                depth = 1
                previous = nil
                continue
            }
            current.append(character)
            previous = character
        }
        parts.append(current)
        return parts
    }

    // MARK: Compiled bundle

    private static var canCompile: Bool {
        FileManager.default.fileExists(atPath: "/usr/bin/xcrun")
    }

    /// Compiles the catalog the way the build scripts do and returns the Indonesian strings as a
    /// bundle, so lookups behave like the app's with the system language set to Indonesian.
    private static func compiledIndonesianBundle() throws -> (bundle: Bundle, directory: URL) {
        let directory = FileManager.default.temporaryDirectory.appending(path: "fk-l10n-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/xcrun")
        process.arguments = ["xcstringstool", "compile", catalogURL.path, "--output-directory", directory.path]
        process.standardError = Pipe()
        try process.run()
        process.waitUntilExit()
        try #require(process.terminationStatus == 0, "xcstringstool failed")
        let bundle = try #require(Bundle(path: directory.appending(path: "id.lproj").path))
        return (bundle, directory)
    }

    @Test(.enabled(if: LocalizationCatalogTests.canCompile))
    func theCatalogCompilesToEveryDeclaredLanguage() throws {
        let (_, directory) = try Self.compiledIndonesianBundle()
        defer { try? FileManager.default.removeItem(at: directory) }

        for language in ["en"] + (try Self.translatedLanguages()) {
            #expect(
                FileManager.default.fileExists(atPath: directory.appending(path: "\(language).lproj/Localizable.strings").path),
                "no \(language).lproj in the compiled catalog"
            )
        }
    }

    /// Proves the key `String(localized:)` builds for each kind of interpolation, which is what a
    /// hand-written catalog can get wrong (`%lld` for a number, `%@` for text).
    @Test(.enabled(if: LocalizationCatalogTests.canCompile))
    func interpolatedKeysResolveInTheCompiledBundle() throws {
        let (b, directory) = try Self.compiledIndonesianBundle()
        defer { try? FileManager.default.removeItem(at: directory) }
        let name = "Orbit"
        let minutes = "25m"
        let sessions = 3
        let xp = 150

        #expect(String(localized: "Working ×\(sessions)", bundle: b) == "Bekerja ×3")
        #expect(String(localized: "\(name) is asleep", bundle: b) == "Orbit sedang tidur")
        #expect(String(localized: "\(name) is working in \(sessions) sessions", bundle: b) == "Orbit bekerja di 3 sesi")
        #expect(String(localized: "\(name) needs you", bundle: b) == "Orbit butuh kamu")
        #expect(String(localized: "-\(15) XP/m • Overtime", bundle: b) == "-15 XP/mnt • Lembur")
        #expect(String(localized: "-\(15) XP/m", bundle: b) == "-15 XP/mnt")
        #expect(String(localized: "\(minutes) left", bundle: b) == "25m tersisa")
        #expect(String(localized: "\(minutes)/day", bundle: b) == "25m/hari")
        #expect(String(localized: "\(name), \(minutes) today", bundle: b) == "Orbit, 25m hari ini")
        #expect(String(localized: "\(2)h \("05")m", bundle: b) == "2j 05m")
        #expect(String(localized: "+\(xp) XP earned. Time for a break.", bundle: b) == "+150 XP didapat. Saatnya istirahat.")
        #expect(String(localized: "\(name) complete", bundle: b) == "Orbit selesai")
        #expect(String(localized: "\(name) finished", bundle: b) == "Orbit selesai")
        #expect(String(localized: "\(name) is over", bundle: b) == "Orbit sudah berakhir")
        #expect(String(localized: "Overtime is draining \(15) XP per minute. Back to Focus?", bundle: b) == "Lembur menguras 15 XP per menit. Kembali ke Fokus?")
        #expect(String(localized: "FokusKerja \("0.3.0") is available", bundle: b) == "FokusKerja 0.3.0 tersedia")
        #expect(String(localized: "You have \("0.2.0"). Open the release page to download the new version.", bundle: b)
            == "Kamu memakai 0.2.0. Buka halaman rilis untuk mengunduh versi barunya.")
        #expect(String(localized: "Version \("0.2.0") is the latest release.", bundle: b) == "Versi 0.2.0 adalah rilis terbaru.")
    }

    @Test(.enabled(if: LocalizationCatalogTests.canCompile))
    func plainKeysResolveInTheCompiledBundle() throws {
        let (b, directory) = try Self.compiledIndonesianBundle()
        defer { try? FileManager.default.removeItem(at: directory) }

        #expect(String(localized: "Focus", bundle: b) == "Fokus")
        #expect(String(localized: "Overtime", bundle: b) == "Lembur")
        #expect(String(localized: "Quit FokusKerja", bundle: b) == "Keluar dari FokusKerja")
        // A string without a translation falls back to its English key instead of coming out empty.
        #expect(String(localized: "Not in the catalog", bundle: b) == "Not in the catalog")
    }
}
