//
//  AmbientEffects.swift
//  Zelraria
//
//  Soft ambient polish for the live scene: three parallax hill and tree
//  layers behind the terrain, drifting leaves, footstep dust, a warm lamp
//  glow around the hero, a halo on the waygate and hit sparks. Every layer
//  stays below the HUD and never covers enemies or attacks.
//

import SpriteKit
import UIKit

final class AmbientEffects {

    private let scene: SKScene
    private let world: WorldGenerator
    private let level: LevelDefinition

    private let farLayer = SKNode()
    private let midLayer = SKNode()
    private let nearLayer = SKNode()
    private let dustLayer = SKNode()
    private let leafLayer = SKNode()
    private let sparkLayer = SKNode()

    private var playerLight: SKSpriteNode?
    private var waygateLight: SKSpriteNode?
    private var leafTimer: TimeInterval = 0
    private var dustTimer: TimeInterval = 0
    private var lastPlayerPoint: CGPoint?

    private let groundY: CGFloat
    private let worldWidth: CGFloat

    init(scene: SKScene, world: WorldGenerator, level: LevelDefinition) {
        self.scene = scene
        self.world = world
        self.level = level
        self.groundY = world.playerSpawn.y
        self.worldWidth = world.worldSize.width
    }

    // MARK: - Install

    func install() {
        farLayer.zPosition = -18
        midLayer.zPosition = -17
        nearLayer.zPosition = -16
        dustLayer.zPosition = 8.5
        leafLayer.zPosition = 30
        sparkLayer.zPosition = 21
        for layer in [farLayer, midLayer, nearLayer, dustLayer, leafLayer, sparkLayer] {
            scene.addChild(layer)
        }

        buildParallax()
        buildLights()
    }

    private func buildParallax() {
        let sky = level.act.skyColor
        let farColor = Self.mix(sky, level.act.backdropTint, 0.40)
        let midColor = Self.mix(sky, level.act.backdropTint, 0.28)
        let nearColor = Self.mix(sky, level.act.accent, 0.16)
        let bottom = groundY - 44

        let far = SKShapeNode(path: ridgePath(baseY: groundY + 4, amplitude: 30,
                                              freq: 0.011, freq2: 0.031, phase: 0.6, bottom: bottom))
        far.fillColor = farColor
        far.strokeColor = .clear
        far.alpha = 0.88
        far.isAntialiased = true
        farLayer.addChild(far)

        let mid = SKShapeNode(path: ridgePath(baseY: groundY - 2, amplitude: 20,
                                              freq: 0.017, freq2: 0.045, phase: 2.1, bottom: bottom))
        mid.fillColor = midColor
        mid.strokeColor = .clear
        mid.alpha = 0.94
        mid.isAntialiased = true
        midLayer.addChild(mid)

        nearLayer.addChild(treeline(color: nearColor))
    }

    private func ridgePath(baseY: CGFloat, amplitude: CGFloat, freq: CGFloat, freq2: CGFloat,
                           phase: CGFloat, bottom: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: bottom))
        var x: CGFloat = 0
        while x <= worldWidth {
            let wave = 0.6 * sin(x * freq + phase) + 0.4 * sin(x * freq2 + phase * 1.7)
            let y = baseY + amplitude * (0.5 + 0.5 * wave)
            path.addLine(to: CGPoint(x: x, y: y))
            x += 20
        }
        path.addLine(to: CGPoint(x: worldWidth, y: bottom))
        path.closeSubpath()
        return path
    }

    private func treeline(color: UIColor) -> SKNode {
        let path = CGMutablePath()
        var rng = SplitMix64(seed: UInt64(level.id) &+ 0x51ED)
        let base = groundY - 6
        var x: CGFloat = -12
        while x < worldWidth {
            let h = 15 + CGFloat(rng.unit()) * 19
            let w = 7 + CGFloat(rng.unit()) * 6
            path.move(to: CGPoint(x: x - w, y: base))
            path.addLine(to: CGPoint(x: x, y: base + h))
            path.addLine(to: CGPoint(x: x + w, y: base))
            path.closeSubpath()
            // Second, shorter tree for varied clusters.
            if rng.unit() < 0.45 {
                let h2 = h * 0.62
                let x2 = x + w + 4
                path.move(to: CGPoint(x: x2 - w * 0.7, y: base))
                path.addLine(to: CGPoint(x: x2, y: base + h2))
                path.addLine(to: CGPoint(x: x2 + w * 0.7, y: base))
                path.closeSubpath()
            }
            x += 24 + CGFloat(rng.unit()) * 34
        }
        let node = SKShapeNode(path: path)
        node.fillColor = color
        node.strokeColor = .clear
        node.alpha = 0.95
        node.isAntialiased = true
        return node
    }

    private func buildLights() {
        let warmInner = UIColor(red: 1.0, green: 0.90, blue: 0.68, alpha: 1)
        let warmOuter = UIColor(red: 1.0, green: 0.74, blue: 0.38, alpha: 0)
        let lamp = SKSpriteNode(texture: Self.radialTexture(size: 96, inner: warmInner, outer: warmOuter))
        lamp.size = CGSize(width: 124, height: 124)
        lamp.blendMode = .add
        lamp.alpha = 0.18
        lamp.position = CGPoint(x: world.playerSpawn.x, y: world.playerSpawn.y + 2)
        scene.addChild(lamp)
        playerLight = lamp

        let gate = SKSpriteNode(texture: Self.radialTexture(size: 96, inner: GameColors.crystal, outer: GameColors.crystal.withAlphaComponent(0)))
        gate.size = CGSize(width: 104, height: 104)
        gate.blendMode = .add
        gate.alpha = 0.22
        gate.position = CGPoint(x: world.waygatePoint.x, y: world.waygatePoint.y + 2)
        gate.zPosition = 4.5
        scene.addChild(gate)
        waygateLight = gate
    }

    // MARK: - Per-frame update

    func update(dt: TimeInterval, camera: CGPoint, player: CGPoint, grounded: Bool,
                depth: Int, time: TimeInterval, visibleSize: CGSize) {
        let dy = camera.y - groundY
        farLayer.position = CGPoint(x: camera.x * 0.82, y: dy * 0.75)
        midLayer.position = CGPoint(x: camera.x * 0.62, y: dy * 0.60)
        nearLayer.position = CGPoint(x: camera.x * 0.42, y: dy * 0.45)

        if let lamp = playerLight {
            lamp.position = CGPoint(x: player.x, y: player.y + 2)
            lamp.alpha = 0.17 + 0.03 * CGFloat(sin(time * 2.1))
        }
        if let halo = waygateLight {
            halo.position = CGPoint(x: world.waygatePoint.x, y: world.waygatePoint.y + 2)
            halo.alpha = 0.20 + 0.07 * CGFloat(sin(time * 1.7))
        }

        // Fall leaves drift down while the hero walks on the surface.
        leafTimer += dt
        if depth <= 0, leafTimer >= 0.30, leafLayer.children.count < 10 {
            leafTimer = 0
            spawnLeaf(camera: camera, visibleSize: visibleSize)
        }

        // Footstep dust puffs while the hero runs on the ground.
        if let last = lastPlayerPoint {
            let moved = abs(player.x - last.x) > 0.05 && grounded
            if moved {
                dustTimer += dt
                if dustTimer >= 0.24 {
                    dustTimer = 0
                    spawnFootDust(at: CGPoint(x: player.x, y: player.y - 13))
                }
            } else {
                dustTimer = min(dustTimer, 0.1)
            }
        }
        lastPlayerPoint = player
    }

    // MARK: - Leaves

    private func spawnLeaf(camera: CGPoint, visibleSize: CGSize) {
        let color = leafPalette.randomElement() ?? CreatureArt.leafLight
        let leaf = SKShapeNode(path: CreatureArt.ellipse(-2.8, -1.4, 5.6, 2.8))
        leaf.fillColor = color
        leaf.strokeColor = CreatureArt.shade(color, -0.22).withAlphaComponent(0.75)
        leaf.lineWidth = 0.5
        leaf.alpha = 0.85

        let halfW = visibleSize.width / 2
        let startX = camera.x + CGFloat.random(in: -halfW...halfW)
        let startY = camera.y + visibleSize.height / 2 + 10
        let duration = TimeInterval.random(in: 4.2...6.5)
        let fallSpeed = CGFloat.random(in: 52...78)
        let drift = CGFloat.random(in: -22...22)
        let sway = CGFloat.random(in: 7...16)
        let swayFreq = CGFloat.random(in: 1.4...2.6)
        let spin = CGFloat.random(in: -1.6...1.6)
        leaf.position = CGPoint(x: startX, y: startY)
        leafLayer.addChild(leaf)
        leaf.run(.sequence([
            .customAction(withDuration: duration) { node, elapsed in
                let t = CGFloat(elapsed)
                node.position = CGPoint(x: startX + drift * t + sin(t * swayFreq) * sway,
                                        y: startY - fallSpeed * t)
                node.zRotation = spin * t + sin(t * swayFreq) * 0.5
            },
            .removeFromParent()
        ]))
    }

    private var leafPalette: [UIColor] {
        switch level.act {
        case .overgrown:
            return [CreatureArt.leafLight, CreatureArt.leafMid, CreatureArt.leafDark,
                    UIColor(red: 0.88, green: 0.74, blue: 0.32, alpha: 1),
                    UIColor(red: 0.94, green: 0.58, blue: 0.28, alpha: 1)]
        case .scorched:
            return [UIColor(red: 0.96, green: 0.62, blue: 0.28, alpha: 1),
                    UIColor(red: 0.90, green: 0.42, blue: 0.20, alpha: 1),
                    UIColor(red: 0.98, green: 0.80, blue: 0.42, alpha: 1)]
        case .skies:
            return [UIColor(red: 0.72, green: 0.88, blue: 1.0, alpha: 1),
                    UIColor(red: 0.88, green: 0.95, blue: 1.0, alpha: 1),
                    UIColor(red: 0.62, green: 0.80, blue: 0.96, alpha: 1)]
        case .voidrift:
            return [UIColor(red: 0.72, green: 0.52, blue: 0.96, alpha: 1),
                    UIColor(red: 0.92, green: 0.42, blue: 0.72, alpha: 1),
                    UIColor(red: 0.56, green: 0.42, blue: 0.86, alpha: 1)]
        }
    }

    // MARK: - Dust and sparks

    private func spawnFootDust(at point: CGPoint) {
        let color: UIColor
        switch level.act {
        case .overgrown: color = UIColor(red: 0.86, green: 0.80, blue: 0.64, alpha: 0.55)
        case .scorched: color = UIColor(red: 0.90, green: 0.70, blue: 0.48, alpha: 0.50)
        case .skies: color = UIColor(red: 0.80, green: 0.88, blue: 0.96, alpha: 0.45)
        case .voidrift: color = UIColor(red: 0.76, green: 0.66, blue: 0.94, alpha: 0.48)
        }
        for i in 0..<2 {
            let puff = SKSpriteNode(texture: TextureFactory.dotTexture(diameter: 4.2 - CGFloat(i), color: color))
            puff.position = CGPoint(x: point.x + CGFloat.random(in: -4...4),
                                    y: point.y + CGFloat.random(in: -1...2))
            puff.blendMode = .alpha
            dustLayer.addChild(puff)
            let rise = CGFloat.random(in: 2.5...5)
            let side = CGFloat.random(in: -5...5)
            let move = SKAction.moveBy(x: side, y: rise, duration: 0.42)
            move.timingMode = .easeOut
            puff.run(.sequence([
                .group([move, .fadeOut(withDuration: 0.42), .scale(to: 1.9, duration: 0.42)]),
                .removeFromParent()
            ]))
        }
    }

    /// Short additive sparks that fly out from a hit.
    func spawnSparks(at point: CGPoint, color: UIColor) {
        let tint = Self.mix(color, .white, 0.35)
        for _ in 0..<5 {
            let spark = SKShapeNode(rectOf: CGSize(width: 5.5, height: 1.5), cornerRadius: 0.75)
            spark.fillColor = tint
            spark.strokeColor = .clear
            spark.blendMode = .add
            spark.position = CGPoint(x: point.x + CGFloat.random(in: -3...3),
                                     y: point.y + CGFloat.random(in: -3...3))
            let angle = CGFloat.random(in: 0...(2 * .pi))
            spark.zRotation = angle
            sparkLayer.addChild(spark)
            let dist = CGFloat.random(in: 16...34)
            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: 0.22)
            move.timingMode = .easeOut
            spark.run(.sequence([
                .group([move, .fadeOut(withDuration: 0.22), .scaleX(to: 0.3, duration: 0.22)]),
                .removeFromParent()
            ]))
        }
    }

    // MARK: - Colour helpers

    private static func mix(_ a: UIColor, _ b: UIColor, _ t: CGFloat) -> UIColor {
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
        _ = a.getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
        _ = b.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
        return UIColor(red: ar + (br - ar) * t,
                       green: ag + (bg - ag) * t,
                       blue: ab + (bb - ab) * t,
                       alpha: aa + (ba - aa) * t)
    }

    private static func radialTexture(size: CGFloat, inner: UIColor, outer: UIColor) -> SKTexture {
        let rect = CGRect(x: 0, y: 0, width: size, height: size)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: rect.size, format: format)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            let colors = [inner.cgColor, outer.cgColor] as CFArray
            let space = CGColorSpaceCreateDeviceRGB()
            if let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) {
                let center = CGPoint(x: size / 2, y: size / 2)
                cg.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                                      endCenter: center, endRadius: size / 2, options: [])
            }
        }
        return SKTexture(image: image)
    }
}
