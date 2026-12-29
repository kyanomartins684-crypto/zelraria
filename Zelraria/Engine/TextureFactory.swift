//
//  TextureFactory.swift
//  Zelraria
//
//  All art in Zelraria is generated at runtime: tile textures are painted with
//  Core Graphics, and creatures/glyphs borrow Apple's SF Symbols. Everything is
//  cached so the iPhone 8 only pays for it once.
//

import SpriteKit
import UIKit

enum TextureFactory {
    static let tilePointSize: CGFloat = 32

    private static var tileCache: [TileKind: SKTexture] = [:]
    private static var tileGroupCache: [TileKind: SKTileGroup] = [:]
    private static var symbolCache: [String: SKTexture] = [:]
    private static var dotCache: [String: SKTexture] = [:]

    // MARK: - Tiles

    static func tileGroup(for kind: TileKind) -> SKTileGroup? {
        if kind == .air { return nil }
        if let cached = tileGroupCache[kind] { return cached }
        let texture = tileTexture(for: kind)
        texture.filteringMode = .nearest
        let definition = SKTileDefinition(texture: texture, size: CGSize(width: tilePointSize, height: tilePointSize))
        let group = SKTileGroup(tileDefinition: definition)
        group.name = kind.displayName
        tileGroupCache[kind] = group
        return group
    }

    static func tileTexture(for kind: TileKind) -> SKTexture {
        if let cached = tileCache[kind] { return cached }
        let texture = SKTexture(image: renderTile(kind))
        texture.filteringMode = .nearest
        tileCache[kind] = texture
        return texture
    }

    private static func renderTile(_ kind: TileKind) -> UIImage {
        let size = CGSize(width: tilePointSize, height: tilePointSize)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = true
        format.scale = 3
        let renderer = UIGraphicsImageRenderer(size: size, format: format)

        return renderer.image { context in
            let cg = context.cgContext
            let rect = CGRect(origin: .zero, size: size)
            var rng = SplitMix64(seed: stableSeed(for: kind))

            switch kind {
            case .air:
                UIColor.clear.setFill()
                cg.fill(rect)
            case .grass:
                fillGradient(cg, rect: rect,
                             top: UIColor(red: 0.380, green: 0.659, blue: 0.353, alpha: 1),
                             bottom: UIColor(red: 0.243, green: 0.471, blue: 0.259, alpha: 1))
                drawSpeckles(cg, rect: rect, colors: [UIColor.white.withAlphaComponent(0.10),
                                                      UIColor.black.withAlphaComponent(0.12)], count: 26, rng: &rng)
                drawBlades(cg, rect: rect, rng: &rng)
            case .dirt:
                fillGradient(cg, rect: rect,
                             top: UIColor(red: 0.494, green: 0.365, blue: 0.251, alpha: 1),
                             bottom: UIColor(red: 0.369, green: 0.255, blue: 0.169, alpha: 1))
                drawSpeckles(cg, rect: rect, colors: [UIColor.white.withAlphaComponent(0.08),
                                                      UIColor.black.withAlphaComponent(0.16)], count: 30, rng: &rng)
                drawPebbles(cg, rect: rect, color: UIColor(red: 0.588, green: 0.478, blue: 0.353, alpha: 1), count: 4, rng: &rng)
            case .sand:
                fillGradient(cg, rect: rect,
                             top: UIColor(red: 0.827, green: 0.741, blue: 0.545, alpha: 1),
                             bottom: UIColor(red: 0.686, green: 0.596, blue: 0.404, alpha: 1))
                drawSpeckles(cg, rect: rect, colors: [UIColor.white.withAlphaComponent(0.12),
                                                      UIColor.black.withAlphaComponent(0.08)], count: 34, rng: &rng)
            case .stone:
                fillGradient(cg, rect: rect,
                             top: UIColor(red: 0.431, green: 0.463, blue: 0.514, alpha: 1),
                             bottom: UIColor(red: 0.298, green: 0.325, blue: 0.376, alpha: 1))
                drawSpeckles(cg, rect: rect, colors: [UIColor.white.withAlphaComponent(0.08),
                                                      UIColor.black.withAlphaComponent(0.18)], count: 30, rng: &rng)
                drawCracks(cg, rect: rect, rng: &rng)
            case .ironOre:
                stoneBase(cg, rect: rect, rng: &rng)
                drawOre(cg, rect: rect, colors: [UIColor(red: 0.792, green: 0.714, blue: 0.608, alpha: 1),
                                                 UIColor(red: 0.898, green: 0.847, blue: 0.749, alpha: 1)],
                        count: 4, rng: &rng)
            case .goldOre:
                stoneBase(cg, rect: rect, rng: &rng)
                drawOre(cg, rect: rect, colors: [UIColor(red: 0.949, green: 0.769, blue: 0.325, alpha: 1),
                                                 UIColor(red: 1.0, green: 0.914, blue: 0.639, alpha: 1)],
                        count: 4, rng: &rng)
            case .crystalOre:
                stoneBase(cg, rect: rect, rng: &rng)
                drawCrystals(cg, rect: rect, rng: &rng)
            case .ancientBrick:
                brickBase(cg, rect: rect,
                          baseTop: UIColor(red: 0.412, green: 0.318, blue: 0.514, alpha: 1),
                          baseBottom: UIColor(red: 0.290, green: 0.220, blue: 0.376, alpha: 1),
                          mortar: UIColor(red: 0.196, green: 0.153, blue: 0.267, alpha: 1),
                          rng: &rng)
                drawSpeckles(cg, rect: rect, colors: [UIColor(red: 0.671, green: 0.529, blue: 0.886, alpha: 0.22)], count: 10, rng: &rng)
            case .mossyBrick:
                brickBase(cg, rect: rect,
                          baseTop: UIColor(red: 0.376, green: 0.420, blue: 0.318, alpha: 1),
                          baseBottom: UIColor(red: 0.251, green: 0.294, blue: 0.216, alpha: 1),
                          mortar: UIColor(red: 0.165, green: 0.196, blue: 0.145, alpha: 1),
                          rng: &rng)
                drawMoss(cg, rect: rect, rng: &rng)
            case .dungeonFloor:
                fillGradient(cg, rect: rect,
                             top: UIColor(red: 0.216, green: 0.184, blue: 0.259, alpha: 1),
                             bottom: UIColor(red: 0.145, green: 0.122, blue: 0.184, alpha: 1))
                cg.setStrokeColor(UIColor(red: 0.337, green: 0.290, blue: 0.400, alpha: 0.55).cgColor)
                cg.setLineWidth(1)
                cg.stroke(CGRect(x: 0.5, y: 0.5, width: size.width - 1, height: size.height - 1))
                drawCracks(cg, rect: rect, rng: &rng)
                drawSpeckles(cg, rect: rect, colors: [UIColor.black.withAlphaComponent(0.2)], count: 12, rng: &rng)
            case .bedrock:
                fillGradient(cg, rect: rect,
                             top: UIColor(red: 0.180, green: 0.196, blue: 0.216, alpha: 1),
                             bottom: UIColor(red: 0.098, green: 0.106, blue: 0.125, alpha: 1))
                drawSpeckles(cg, rect: rect, colors: [UIColor.black.withAlphaComponent(0.35),
                                                      UIColor.white.withAlphaComponent(0.05)], count: 24, rng: &rng)
            }
        }
    }

    private static func stableSeed(for kind: TileKind) -> UInt64 {
        UInt64(kind.rawValue) &* 0x9E3779B97F4A7C15 &+ 0x2545F4914F6CDD1D
    }

    private static func stoneBase(_ cg: CGContext, rect: CGRect, rng: inout SplitMix64) {
        fillGradient(cg, rect: rect,
                     top: UIColor(red: 0.400, green: 0.431, blue: 0.482, alpha: 1),
                     bottom: UIColor(red: 0.275, green: 0.302, blue: 0.353, alpha: 1))
        drawSpeckles(cg, rect: rect, colors: [UIColor.white.withAlphaComponent(0.07),
                                              UIColor.black.withAlphaComponent(0.16)], count: 22, rng: &rng)
        drawCracks(cg, rect: rect, rng: &rng)
    }

    private static func fillGradient(_ cg: CGContext, rect: CGRect, top: UIColor, bottom: UIColor) {
        let colors = [top.cgColor, bottom.cgColor] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                        colors: colors,
                                        locations: [0, 1]) else {
            top.setFill()
            cg.fill(rect)
            return
        }
        cg.saveGState()
        cg.clip(to: rect)
        cg.drawLinearGradient(gradient,
                              start: CGPoint(x: rect.midX, y: rect.minY),
                              end: CGPoint(x: rect.midX, y: rect.maxY),
                              options: [])
        cg.restoreGState()
    }

    private static func drawSpeckles(_ cg: CGContext, rect: CGRect, colors: [UIColor], count: Int, rng: inout SplitMix64) {
        for _ in 0..<count {
            let color = colors[Int(rng.unit() * Double(colors.count)) % colors.count]
            let size = CGFloat(0.7 + rng.unit() * 1.6)
            let x = CGFloat(rng.unit()) * rect.width
            let y = CGFloat(rng.unit()) * rect.height
            cg.setFillColor(color.cgColor)
            cg.fillEllipse(in: CGRect(x: x, y: y, width: size, height: size))
        }
    }

    private static func drawPebbles(_ cg: CGContext, rect: CGRect, color: UIColor, count: Int, rng: inout SplitMix64) {
        cg.setFillColor(color.cgColor)
        for _ in 0..<count {
            let w = CGFloat(2.0 + rng.unit() * 4.0)
            let h = w * CGFloat(0.6 + rng.unit() * 0.6)
            let x = CGFloat(rng.unit()) * (rect.width - w)
            let y = CGFloat(rng.unit()) * (rect.height - h)
            cg.fillEllipse(in: CGRect(x: x, y: y, width: w, height: h))
        }
    }

    private static func drawCracks(_ cg: CGContext, rect: CGRect, rng: inout SplitMix64) {
        cg.setStrokeColor(UIColor.black.withAlphaComponent(0.18).cgColor)
        cg.setLineWidth(0.8)
        for _ in 0..<3 {
            let startX = CGFloat(rng.unit()) * rect.width
            let startY = CGFloat(rng.unit()) * rect.height
            var x = startX
            var y = startY
            cg.move(to: CGPoint(x: x, y: y))
            for _ in 0..<3 {
                x += CGFloat(rng.unit() * 8 - 4)
                y += CGFloat(rng.unit() * 8 - 4)
                cg.addLine(to: CGPoint(x: x, y: y))
            }
            cg.strokePath()
        }
    }

    private static func drawBlades(_ cg: CGContext, rect: CGRect, rng: inout SplitMix64) {
        cg.setStrokeColor(UIColor(red: 0.553, green: 0.792, blue: 0.463, alpha: 0.55).cgColor)
        cg.setLineWidth(1)
        for _ in 0..<6 {
            let x = CGFloat(rng.unit()) * rect.width
            let y = CGFloat(rng.unit()) * rect.height * 0.5
            cg.move(to: CGPoint(x: x, y: y))
            cg.addLine(to: CGPoint(x: x + CGFloat(rng.unit() * 2 - 1), y: y + CGFloat(3 + rng.unit() * 3)))
        }
        cg.strokePath()
    }

    private static func drawOre(_ cg: CGContext, rect: CGRect, colors: [UIColor], count: Int, rng: inout SplitMix64) {
        for index in 0..<count {
            let center = CGPoint(x: 5 + CGFloat(rng.unit()) * (rect.width - 10),
                                 y: 5 + CGFloat(rng.unit()) * (rect.height - 10))
            let radius = CGFloat(2.2 + rng.unit() * 2.2)
            let color = colors[index % colors.count]
            cg.setFillColor(color.cgColor)
            cg.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius,
                                      width: radius * 2, height: radius * 2))
            cg.setFillColor(UIColor.white.withAlphaComponent(0.55).cgColor)
            cg.fillEllipse(in: CGRect(x: center.x - radius * 0.35, y: center.y - radius * 0.35,
                                      width: radius * 0.8, height: radius * 0.8))
        }
    }

    private static func drawCrystals(_ cg: CGContext, rect: CGRect, rng: inout SplitMix64) {
        for index in 0..<4 {
            let center = CGPoint(x: 6 + CGFloat(rng.unit()) * (rect.width - 12),
                                 y: 6 + CGFloat(rng.unit()) * (rect.height - 12))
            let height = CGFloat(5 + rng.unit() * 4)
            let width = CGFloat(2 + rng.unit() * 1.6)
            let path = UIBezierPath()
            path.move(to: CGPoint(x: center.x, y: center.y + height))
            path.addLine(to: CGPoint(x: center.x + width, y: center.y + height * 0.2))
            path.addLine(to: CGPoint(x: center.x, y: center.y - height * 0.5))
            path.addLine(to: CGPoint(x: center.x - width, y: center.y + height * 0.2))
            path.close()
            let tint = index % 2 == 0
                ? UIColor(red: 0.443, green: 0.878, blue: 0.925, alpha: 1)
                : UIColor(red: 0.286, green: 0.702, blue: 0.804, alpha: 1)
            tint.setFill()
            path.fill()
            UIColor.white.withAlphaComponent(0.5).setStroke()
            path.lineWidth = 0.6
            path.stroke()
        }
    }

    private static func brickBase(_ cg: CGContext, rect: CGRect, baseTop: UIColor, baseBottom: UIColor,
                                  mortar: UIColor, rng: inout SplitMix64) {
        fillGradient(cg, rect: rect, top: baseTop, bottom: baseBottom)
        cg.setStrokeColor(mortar.cgColor)
        cg.setLineWidth(1.4)
        cg.move(to: CGPoint(x: 0, y: rect.midY))
        cg.addLine(to: CGPoint(x: rect.width, y: rect.midY))
        cg.move(to: CGPoint(x: rect.midX, y: 0))
        cg.addLine(to: CGPoint(x: rect.midX, y: rect.midY))
        cg.move(to: CGPoint(x: rect.width * 0.25, y: rect.midY))
        cg.addLine(to: CGPoint(x: rect.width * 0.25, y: rect.height))
        cg.move(to: CGPoint(x: rect.width * 0.75, y: rect.midY))
        cg.addLine(to: CGPoint(x: rect.width * 0.75, y: rect.height))
        cg.strokePath()
        cg.setStrokeColor(UIColor.white.withAlphaComponent(0.10).cgColor)
        cg.setLineWidth(0.8)
        cg.move(to: CGPoint(x: 0, y: rect.midY + 1.2))
        cg.addLine(to: CGPoint(x: rect.width, y: rect.midY + 1.2))
        cg.strokePath()
        _ = rng.unit()
    }

    private static func drawMoss(_ cg: CGContext, rect: CGRect, rng: inout SplitMix64) {
        cg.setFillColor(UIColor(red: 0.353, green: 0.553, blue: 0.286, alpha: 0.65).cgColor)
        for _ in 0..<7 {
            let w = CGFloat(3 + rng.unit() * 7)
            let x = CGFloat(rng.unit()) * (rect.width - w)
            let y = CGFloat(rng.unit()) * rect.height
            cg.fillEllipse(in: CGRect(x: x, y: y, width: w, height: w * 0.5))
        }
    }

    // MARK: - Symbols

    static func symbolTexture(_ name: String, pointSize: CGFloat, color: UIColor) -> SKTexture? {
        let key = "\(name)-\(Int(pointSize))-\(color.hashValue)"
        if let cached = symbolCache[key] { return cached }
        let configuration = UIImage.SymbolConfiguration(pointSize: pointSize, weight: .bold)
        guard let base = UIImage(systemName: name, withConfiguration: configuration),
              let glyph = base.cgImage, glyph.width > 0, glyph.height > 0 else {
            return nil
        }

        // SpriteKit can rasterize a symbol's template mask as solid black. Painting
        // the color into a bitmap and knocking the glyph's alpha through with
        // destination-in keeps both the silhouette and the tint on every OS version.
        let width = glyph.width
        let height = glyph.height
        guard let context = CGContext(data: nil,
                                      width: width,
                                      height: height,
                                      bitsPerComponent: 8,
                                      bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        let rect = CGRect(x: 0, y: 0, width: width, height: height)
        context.setFillColor(color.cgColor)
        context.fill(rect)
        context.setBlendMode(.destinationIn)
        context.draw(glyph, in: rect)
        guard let output = context.makeImage() else { return nil }

        let texture = SKTexture(image: UIImage(cgImage: output, scale: 2, orientation: .up))
        symbolCache[key] = texture
        return texture
    }

    // MARK: - Primitive textures

    static func dotTexture(diameter: CGFloat, color: UIColor) -> SKTexture {
        let key = "dot-\(Int(diameter * 10))-\(color.hashValue)"
        if let cached = dotCache[key] { return cached }
        let size = CGSize(width: diameter, height: diameter)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = 2
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { context in
            color.setFill()
            context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        dotCache[key] = texture
        return texture
    }

    static func skyTexture() -> SKTexture {
        let size = CGSize(width: 8, height: 256)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = true
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { context in
            let colors = [UIColor(red: 0.329, green: 0.431, blue: 0.573, alpha: 1).cgColor,
                          UIColor(red: 0.212, green: 0.302, blue: 0.463, alpha: 1).cgColor,
                          UIColor(red: 0.149, green: 0.220, blue: 0.376, alpha: 1).cgColor,
                          UIColor(red: 0.129, green: 0.192, blue: 0.325, alpha: 1).cgColor,
                          UIColor(red: 0.063, green: 0.071, blue: 0.098, alpha: 1).cgColor,
                          UIColor(red: 0.031, green: 0.035, blue: 0.055, alpha: 1).cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                         colors: colors,
                                         locations: [0, 0.18, 0.34, 0.52, 0.72, 1]) {
                context.cgContext.drawLinearGradient(gradient,
                                                     start: CGPoint(x: size.width / 2, y: 0),
                                                     end: CGPoint(x: size.width / 2, y: size.height),
                                                     options: [])
            }
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        return texture
    }
}
