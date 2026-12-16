#!/usr/bin/env swift
// Renders the DMG window background: background.png (1x) and background@2x.png (2x).
//
//   ./scripts/dmg/render-background.swift scripts/dmg
//
// Colors and type follow DESIGN.md (Graphite tokens, SF Pro), and the ring is the one from the app
// icon (scripts/generate-icon.swift). The icons and their Finder labels are NOT drawn here: Finder
// puts them on top, at the positions in dmg-settings.py. The label plates below must stay in step
// with those positions.
//
// The canvas is taller than the window's content area on purpose. Finder anchors the picture at
// the top left, and the title bar height differs between macOS versions, so everything that
// matters stays well inside the top 390 pt and the rest is only canvas color.
import AppKit
import SwiftUI

// MARK: Layout (points). Keep in step with scripts/dmg/dmg-settings.py.

let canvas = CGSize(width: 660, height: 440)
let appCenter = CGPoint(x: 170, y: 150)
let applicationsCenter = CGPoint(x: 490, y: 150)
let iconSize: CGFloat = 128
/// Finder draws the label under the icon. A plate this size absorbs a few points of difference
/// between macOS versions.
let labelPlateSize = CGSize(width: 124, height: 28)
let labelPlateOffset: CGFloat = iconSize / 2 + 18   // from the icon's center to the plate's center

// MARK: Graphite tokens (DESIGN.md)

func hex(_ value: UInt32, _ opacity: Double = 1) -> Color {
    Color(.sRGB, red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255,
          blue: Double(value & 0xFF) / 255, opacity: opacity)
}
let surfaceCanvas = hex(0x0E0E10)
let surfacePopover = hex(0x1E1E20)
let ringTrack = hex(0x2C2C2E)
let textPrimary = hex(0xF5F5F7)
let textTertiary = hex(0xAEAEB2)
let textMuted = hex(0x8E8E93)
let systemBlue = hex(0x0A84FF)
/// Mid-tone of the label plates: about 4.5:1 against both white and black Finder labels.
let plateGray = hex(0x777777)

// MARK: Drag path

let pathStart = CGPoint(x: appCenter.x + 82, y: appCenter.y - 30)
let pathEnd = CGPoint(x: applicationsCenter.x - 86, y: applicationsCenter.y - 30)
let pathControl = CGPoint(x: (pathStart.x + pathEnd.x) / 2, y: pathStart.y - 70)

/// A shallow arc from the app icon to the Applications icon.
struct DragPath: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: pathStart)
        path.addQuadCurve(to: pathEnd, control: pathControl)
        return path
    }
}

/// A chevron at the end of the curve, turned to match the curve's final direction.
struct Arrowhead: Shape {
    func path(in rect: CGRect) -> Path {
        let angle = atan2(pathEnd.y - pathControl.y, pathEnd.x - pathControl.x)
        func wing(_ offset: Double) -> CGPoint {
            CGPoint(x: pathEnd.x + 13 * cos(angle + .pi + offset), y: pathEnd.y + 13 * sin(angle + .pi + offset))
        }
        var path = Path()
        path.move(to: wing(-0.55))
        path.addLine(to: pathEnd)
        path.addLine(to: wing(0.55))
        return path
    }
}

// MARK: Pieces

struct LabelPlate: View {
    let center: CGPoint
    var body: some View {
        Capsule()
            .fill(plateGray)
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 0.5))
            .frame(width: labelPlateSize.width, height: labelPlateSize.height)
            .position(x: center.x, y: center.y + labelPlateOffset)
    }
}

struct StepBadge: View {
    let number: String
    let filled: Bool
    var body: some View {
        Text(number)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(filled ? surfaceCanvas : textTertiary)
            .frame(width: 20, height: 20)
            .background(Circle().fill(filled ? systemBlue : Color.white.opacity(0.07)))
            .overlay(Circle().strokeBorder(filled ? Color.clear : Color.white.opacity(0.18), lineWidth: 0.75))
    }
}

struct Step<Lines: View>: View {
    let badge: StepBadge
    @ViewBuilder let lines: Lines
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            badge
            VStack(alignment: .leading, spacing: 3) { lines }
        }
    }
}

func primary(_ text: String) -> some View {
    Text(text).font(.system(size: 13, weight: .semibold)).foregroundStyle(textPrimary)
}
func secondary(_ text: String) -> some View {
    Text(text).font(.system(size: 11)).foregroundStyle(textTertiary)
}
func footnote(_ text: String) -> some View {
    Text(text).font(.system(size: 10.5)).foregroundStyle(textMuted)
}

// MARK: Background

struct DMGBackground: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [surfacePopover, surfaceCanvas], startPoint: .top, endPoint: .bottom)

            // A faint copy of the logo's ring behind everything.
            ZStack {
                Circle().stroke(ringTrack.opacity(0.35), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: 0.75)
                    .stroke(systemBlue.opacity(0.10), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 236, height: 236)
            .position(x: canvas.width / 2, y: 126)   // ends above the steps, so no text sits on it

            // The drag path, fading in from the app toward Applications.
            DragPath()
                .stroke(
                    LinearGradient(colors: [systemBlue.opacity(0.15), systemBlue], startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [1, 7])
                )
            Arrowhead()
                .stroke(systemBlue, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))

            LabelPlate(center: appCenter)
            LabelPlate(center: applicationsCenter)

            Text("FokusKerja")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(textPrimary)
                .position(x: 76, y: 30)

            VStack(alignment: .leading, spacing: 18) {
                Step(badge: StepBadge(number: "1", filled: true)) {
                    primary("Drag FokusKerja to Applications")
                    secondary("Seret FokusKerja ke Applications")
                }
                Step(badge: StepBadge(number: "2", filled: false)) {
                    primary("Blocked on first launch?  System Settings › Privacy & Security › Open Anyway")
                    secondary("Diblokir saat pertama dibuka? Ikuti langkah menu di atas.")
                    footnote("macOS 14: right-click the app › Open  ·  klik kanan aplikasi › Open")
                }
            }
            .padding(.leading, 40)
            .offset(y: 262)
        }
        .frame(width: canvas.width, height: canvas.height, alignment: .topLeading)
    }
}

// MARK: Output

@MainActor
func write(scale: CGFloat, to url: URL) throws {
    let renderer = ImageRenderer(content: DMGBackground())
    renderer.scale = scale
    guard let image = renderer.cgImage else { throw CocoaError(.fileWriteUnknown) }
    let bitmap = NSBitmapImageRep(cgImage: image)
    bitmap.size = canvas        // the 2x image then carries 144 dpi, which is how tiffutil pairs the two
    guard let data = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
    try data.write(to: url)
    print("wrote \(url.lastPathComponent): \(image.width)×\(image.height) px")
}

MainActor.assumeIsolated {
    _ = NSApplication.shared
    let output = URL(filePath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".", directoryHint: .isDirectory)
    do {
        try write(scale: 1, to: output.appending(path: "background.png"))
        try write(scale: 2, to: output.appending(path: "background@2x.png"))
    } catch {
        FileHandle.standardError.write(Data("render failed: \(error)\n".utf8))
        exit(1)
    }
}
