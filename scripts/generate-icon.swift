#!/usr/bin/env swift
// Renders the "Hero Focus Ring" app icon and packs it into Resources/AppIcon.icns.
//
//   ./scripts/generate-icon.swift
//
// Deterministic: the same script always produces the same PNGs. The art is drawn on a
// 1024 × 1024 canvas and scaled to each iconset size (renderer.scale = 1, so pixel size
// equals point size).

import AppKit
import SwiftUI

// MARK: - Design (1024 × 1024 base canvas)

private func hex(_ value: UInt32, opacity: Double = 1) -> Color {
    Color(
        .sRGB,
        red: Double((value >> 16) & 0xFF) / 255,
        green: Double((value >> 8) & 0xFF) / 255,
        blue: Double(value & 0xFF) / 255,
        opacity: opacity
    )
}

private struct FocusRingMark: View {
    private let ringDiameter: CGFloat = 460
    private let ringWidth: CGFloat = 54
    private let coreDiameter: CGFloat = 28

    var body: some View {
        ZStack {
            Circle()
                .stroke(hex(0x2C2C2E), lineWidth: ringWidth)
            Circle()
                .trim(from: 0, to: 0.75)
                .stroke(hex(0x0A84FF), style: StrokeStyle(lineWidth: ringWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: hex(0x0A84FF, opacity: 0.25), radius: 14)
            Circle()
                .fill(hex(0xE5E5EA, opacity: 0.9))
                .frame(width: coreDiameter, height: coreDiameter)
        }
        .frame(width: ringDiameter, height: ringDiameter)
    }
}

private struct IconArt: View {
    private let squircleSide: CGFloat = 824
    private let cornerRadius: CGFloat = 185

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(LinearGradient(
                    colors: [hex(0x242427), hex(0x121214)],
                    startPoint: .top,
                    endPoint: .bottom
                ))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(hex(0xFFFFFF, opacity: 0.12), lineWidth: 1.5)
                }
                .frame(width: squircleSide, height: squircleSide)
                .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
            FocusRingMark()
        }
        .frame(width: 1024, height: 1024)
    }
}

// MARK: - Rendering

@MainActor
private func pngData(pixels: Int) throws -> Data {
    let side = CGFloat(pixels)
    let content = IconArt()
        .scaleEffect(side / 1024, anchor: .topLeading)
        .frame(width: side, height: side, alignment: .topLeading)

    let renderer = ImageRenderer(content: content)
    renderer.scale = 1.0
    guard let image = renderer.cgImage else {
        throw IconError.renderFailed(pixels)
    }
    guard image.width == pixels, image.height == pixels else {
        throw IconError.wrongSize(expected: pixels, actual: "\(image.width)×\(image.height)")
    }
    guard let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
        throw IconError.encodeFailed(pixels)
    }
    return png
}

private enum IconError: Error, CustomStringConvertible {
    case renderFailed(Int)
    case wrongSize(expected: Int, actual: String)
    case encodeFailed(Int)
    case iconutilFailed(Int32)

    var description: String {
        switch self {
        case .renderFailed(let px): "ImageRenderer produced no image for \(px)px"
        case .wrongSize(let expected, let actual): "Expected \(expected)×\(expected) pixels, got \(actual)"
        case .encodeFailed(let px): "PNG encoding failed for \(px)px"
        case .iconutilFailed(let status): "iconutil exited with status \(status)"
        }
    }
}

// MARK: - Iconset

private let iconsetEntries: [(name: String, pixels: Int)] = [
    ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024),
]

@MainActor
private func generate() throws {
    let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let resources = repoRoot.appending(path: "Resources")
    let output = resources.appending(path: "AppIcon.icns")
    let iconset = URL(fileURLWithPath: "/tmp/FokusKerja.iconset")
    let fileManager = FileManager.default

    try? fileManager.removeItem(at: iconset)
    try fileManager.createDirectory(at: iconset, withIntermediateDirectories: true)
    try fileManager.createDirectory(at: resources, withIntermediateDirectories: true)
    defer { try? fileManager.removeItem(at: iconset) }

    for entry in iconsetEntries {
        try pngData(pixels: entry.pixels).write(to: iconset.appending(path: entry.name))
        print("rendered \(entry.name) (\(entry.pixels)×\(entry.pixels))")
    }

    let iconutil = Process()
    iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
    iconutil.arguments = ["-c", "icns", iconset.path, "-o", output.path]
    try iconutil.run()
    iconutil.waitUntilExit()
    guard iconutil.terminationStatus == 0 else {
        throw IconError.iconutilFailed(iconutil.terminationStatus)
    }
    print("wrote \(output.path)")
}

do {
    try MainActor.assumeIsolated { try generate() }
} catch {
    FileHandle.standardError.write(Data("error: \(error)\n".utf8))
    exit(1)
}
