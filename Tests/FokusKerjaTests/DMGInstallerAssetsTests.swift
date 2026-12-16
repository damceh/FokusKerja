import AppKit
import Foundation
import Testing

/// The installer window is drawn by `scripts/dmg/render-background.swift`, laid out by Finder from
/// the committed `.DS_Store`, and packed by `make-release.sh`. These tests keep the pieces in step,
/// because a mismatch shows up only as a window that looks slightly wrong on someone else's Mac.
struct DMGInstallerAssetsTests {
    private static let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private static let dmg = root.appending(path: "scripts/dmg")

    private static func text(_ url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }

    /// The first two integers after `pattern`, for `(170, 150)` style tuples and `x: 170, y: 150`.
    private static func integers(after pattern: String, in text: String) throws -> [Int] {
        let range = try #require(text.range(of: pattern), "not found: \(pattern)")
        let tail = text[range.upperBound...].prefix(60)
        return tail.matches(of: /-?\d+/).prefix(2).compactMap { Int($0.output) }
    }

    @Test func theBackgroundHoldsBothResolutionsAtTheSizeTheLayoutAssumes() throws {
        let reps = NSImageRep.imageReps(withContentsOf: Self.dmg.appending(path: "background.tiff"))
        let sizes = try #require(reps).map { [$0.pixelsWide, $0.pixelsHigh] }.sorted { $0[0] < $1[0] }

        #expect(sizes == [[660, 440], [1320, 880]])
    }

    @Test func theLayoutAndTheRenderedPictureAgreeOnWhereTheIconsGo() throws {
        let settings = try Self.text(Self.dmg.appending(path: "dmg-settings.py"))
        let render = try Self.text(Self.dmg.appending(path: "render-background.swift"))

        #expect(try Self.integers(after: #""FokusKerja.app": ("#, in: settings) == (try Self.integers(after: "appCenter = CGPoint(x: ", in: render)))
        #expect(try Self.integers(after: #""Applications": ("#, in: settings) == (try Self.integers(after: "applicationsCenter = CGPoint(x: ", in: render)))
        #expect(try Self.integers(after: "icon_size = ", in: settings).first == (try Self.integers(after: "iconSize: CGFloat = ", in: render).first))
    }

    @Test func theWindowIsAsWideAsThePictureAndNeverTallerThanIt() throws {
        let settings = try Self.text(Self.dmg.appending(path: "dmg-settings.py"))
        let render = try Self.text(Self.dmg.appending(path: "render-background.swift"))
        // window_rect = ((x, y), (width, height))
        let window = try Self.integers(after: "window_rect = ((200, 120), (", in: settings)
        let canvas = try Self.integers(after: "canvas = CGSize(width: ", in: render)

        #expect(window.first == canvas.first)
        #expect(try #require(window.last) <= (try #require(canvas.last)))
    }

    @Test func theVolumeNameIsTheOneTheCommittedLayoutNames() throws {
        let settings = try Self.text(Self.dmg.appending(path: "dmg-settings.py"))
        let release = try Self.text(Self.root.appending(path: "scripts/make-release.sh"))
        let layout = try Data(contentsOf: Self.dmg.appending(path: "DS_Store.template"))

        #expect(settings.contains(#"volume_name = "FokusKerja""#))
        #expect(release.contains(#"APP_NAME="FokusKerja""#))
        // The layout's background alias spells out where the picture is: the volume name (as UTF-16),
        // its HFS path, its POSIX path and the volume's mount point. Checking each whole string, and
        // not just that the name appears somewhere, catches an alias to the wrong volume or file.
        #expect(layout.range(of: Data("FokusKerja".utf16.flatMap { [UInt8($0 >> 8), UInt8($0 & 0xFF)] })) != nil)
        for alias in ["FokusKerja:.background.tiff", "/.background.tiff", "/Volumes/FokusKerja"] {
            #expect(layout.range(of: Data(alias.utf8)) != nil, "the layout's background alias lacks \(alias)")
        }
    }

    @Test func theReleaseScriptCopiesTheAssetsUnderTheNamesTheLayoutExpects() throws {
        let release = try Self.text(Self.root.appending(path: "scripts/make-release.sh"))

        #expect(release.contains(#"cp scripts/dmg/background.tiff "$STAGING/.background.tiff""#))
        #expect(release.contains(#"cp scripts/dmg/DS_Store.template "$STAGING/.DS_Store""#))
        #expect(release.contains(#"cp Resources/AppIcon.icns "$STAGING/.VolumeIcon.icns""#))
        #expect(release.contains("./scripts/dmg/verify-dmg.sh"))
    }
}
