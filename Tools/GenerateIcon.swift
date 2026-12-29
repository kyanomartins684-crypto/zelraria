//
//  GenerateIcon.swift
//  Zelraria — tooling only (not part of the app target).
//
//  Paints the 1024×1024 App Store icon with Core Graphics so the project has no
//  binary asset dependencies: dark temple stone, a gold ring, an iron sword and
//  the knight's heart.
//
//  Usage: swift Tools/GenerateIcon.swift [output.png]
//

import AppKit
import CoreGraphics
import Foundation

// `swift script.swift` forwards its own driver flags through
// CommandLine.arguments on newer toolchains, so only accept a real .png path.
let explicitOutput = CommandLine.arguments.dropFirst().last {
    $0.hasSuffix(".png") && !$0.hasPrefix("-")
}
let outputPath = explicitOutput
    ?? "Zelraria/Assets.xcassets/AppIcon.appiconset/AppIcon.png"

let side = 1024
guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: side,
    pixelsHigh: side,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
), let graphics = NSGraphicsContext(bitmapImageRep: bitmap) else {
    FileHandle.standardError.write(Data("Unable to create the icon bitmap.\n".utf8))
    exit(1)
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = graphics
let cg = graphics.cgContext
cg.setAllowsAntialiasing(true)
cg.setShouldAntialias(true)

let canvas = CGRect(x: 0, y: 0, width: side, height: side)
let rgb = CGColorSpaceCreateDeviceRGB()

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: rgb, components: [r, g, b, a]) ?? CGColor(gray: 0.5, alpha: a)
}

// Background: deep temple greens fading into black ink.
let background = CGGradient(
    colorsSpace: rgb,
    colors: [color(0.043, 0.098, 0.078), color(0.024, 0.031, 0.047), color(0.016, 0.016, 0.027)] as CFArray,
    locations: [0, 0.55, 1]
)!
cg.drawLinearGradient(background,
                      start: CGPoint(x: 0, y: side),
                      end: CGPoint(x: side, y: 0),
                      options: [])

// Warm glow behind the emblem.
let glow = CGGradient(
    colorsSpace: rgb,
    colors: [color(0.937, 0.769, 0.353, 0.34), color(0.937, 0.769, 0.353, 0)] as CFArray,
    locations: [0, 1]
)!
cg.drawRadialGradient(glow,
                      startCenter: CGPoint(x: 512, y: 540),
                      startRadius: 30,
                      endCenter: CGPoint(x: 512, y: 540),
                      endRadius: 520,
                      options: [])

// Faint brick courses at the bottom, like the buried temple.
cg.setFillColor(color(0.298, 0.541, 0.310, 0.10))
var row = 0
while row < 4 {
    let y = CGFloat(70 + row * 62)
    var x: CGFloat = row % 2 == 0 ? 92 : 152
    while x < 940 {
        cg.fill(CGRect(x: x, y: y, width: 96, height: 46))
        x += 126
    }
    row += 1
}

// Gold ring.
cg.setStrokeColor(color(0.937, 0.769, 0.353, 0.85))
cg.setLineWidth(18)
cg.strokeEllipse(in: CGRect(x: 148, y: 148, width: 728, height: 728))

cg.setStrokeColor(color(0.937, 0.769, 0.353, 0.20))
cg.setLineWidth(3)
cg.strokeEllipse(in: CGRect(x: 196, y: 196, width: 632, height: 632))

// Four compass runes.
for angle in stride(from: 0.0, to: 360.0, by: 90.0) {
    let radians = angle * Double.pi / 180
    let center = CGPoint(x: 512 + cos(radians) * 364, y: 512 + sin(radians) * 364)
    cg.setFillColor(color(0.937, 0.769, 0.353, 0.9))
    cg.fillEllipse(in: CGRect(x: center.x - 12, y: center.y - 12, width: 24, height: 24))
}

// Blade.
let blade = CGMutablePath()
blade.move(to: CGPoint(x: 512, y: 792))
blade.addLine(to: CGPoint(x: 560, y: 700))
blade.addLine(to: CGPoint(x: 560, y: 438))
blade.addLine(to: CGPoint(x: 464, y: 438))
blade.addLine(to: CGPoint(x: 464, y: 700))
blade.closeSubpath()

cg.saveGState()
cg.addPath(blade)
cg.clip()
let steel = CGGradient(
    colorsSpace: rgb,
    colors: [color(0.925, 0.953, 0.988), color(0.706, 0.765, 0.824), color(0.451, 0.584, 0.706)] as CFArray,
    locations: [0, 0.6, 1]
)!
cg.drawLinearGradient(steel,
                      start: CGPoint(x: 470, y: 760),
                      end: CGPoint(x: 570, y: 440),
                      options: [])
cg.restoreGState()

cg.setStrokeColor(color(0.937, 0.769, 0.353, 0.55))
cg.setLineWidth(4)
cg.addPath(blade)
cg.strokePath()

// Fuller.
cg.setStrokeColor(color(0.937, 0.769, 0.353, 0.65))
cg.setLineWidth(6)
cg.move(to: CGPoint(x: 512, y: 744))
cg.addLine(to: CGPoint(x: 512, y: 470))
cg.strokePath()

// Crossguard.
let crossguard = CGPath(roundedRect: CGRect(x: 344, y: 386, width: 336, height: 52),
                        cornerWidth: 24, cornerHeight: 24, transform: nil)
cg.setFillColor(color(0.937, 0.769, 0.353))
cg.addPath(crossguard)
cg.fillPath()

// Grip.
let grip = CGPath(roundedRect: CGRect(x: 482, y: 250, width: 60, height: 140),
                  cornerWidth: 20, cornerHeight: 20, transform: nil)
cg.setFillColor(color(0.333, 0.227, 0.153))
cg.addPath(grip)
cg.fillPath()

cg.setStrokeColor(color(0.937, 0.769, 0.353, 0.55))
cg.setLineWidth(5)
var wrap = 0
while wrap < 5 {
    let y = CGFloat(268 + wrap * 26)
    cg.move(to: CGPoint(x: 484, y: y))
    cg.addLine(to: CGPoint(x: 540, y: y + 14))
    wrap += 1
}
cg.strokePath()

// Pommel.
cg.setFillColor(color(0.937, 0.769, 0.353))
cg.fillEllipse(in: CGRect(x: 478, y: 186, width: 68, height: 68))
cg.setFillColor(color(0.839, 0.259, 0.298))
cg.fillEllipse(in: CGRect(x: 496, y: 204, width: 32, height: 32))

// Heart on the blade, the knight's sigil.
func fillHeart(center: CGPoint, width: CGFloat) {
    let radius = width * 0.26
    cg.setFillColor(color(0.839, 0.259, 0.298))
    cg.fillEllipse(in: CGRect(x: center.x - width * 0.50, y: center.y,
                              width: radius * 2, height: radius * 2))
    cg.fillEllipse(in: CGRect(x: center.x, y: center.y,
                              width: radius * 2, height: radius * 2))
    let tri = CGMutablePath()
    tri.move(to: CGPoint(x: center.x - width * 0.50, y: center.y + radius * 0.85))
    tri.addLine(to: CGPoint(x: center.x + width * 0.50, y: center.y + radius * 0.85))
    tri.addLine(to: CGPoint(x: center.x, y: center.y - width * 0.44))
    tri.closeSubpath()
    cg.addPath(tri)
    cg.fillPath()
}

fillHeart(center: CGPoint(x: 512, y: 556), width: 132)

cg.setStrokeColor(color(0.937, 0.898, 0.800, 0.55))
cg.setLineWidth(3)
cg.strokeEllipse(in: CGRect(x: 448, y: 548, width: 128, height: 74))

NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    FileHandle.standardError.write(Data("Unable to encode the icon PNG.\n".utf8))
    exit(1)
}

let url = URL(fileURLWithPath: outputPath)
try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                        withIntermediateDirectories: true)
try png.write(to: url)
print("Wrote \(outputPath) (\(png.count) bytes)")
