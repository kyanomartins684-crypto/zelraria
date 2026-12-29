//
//  CreatureArt.swift
//  Zelraria
//
//  Hand-built SKShapeNode rigs for every wild creature: each mob gets its own
//  silhouette, palette (three shades per colour), ink outline, glowing eyes
//  and a custom animator for idle, move, attack warning, attack and hurt.
//  Boss rigs live in BossArt.swift.
//

import SpriteKit
import UIKit

enum CreaturePhase {
    case idle
    case move
    case windup
    case attack
    case hurt
}

final class CreatureRig: SKNode {
    var animator: ((CreaturePhase, CGFloat, CGFloat, TimeInterval) -> Void)?
    var phaseUpdater: ((Int, Double) -> Void)?
    private(set) var currentPhase: CreaturePhase = .idle
    private var phaseElapsed: CGFloat = 0

    func animate(_ phase: CreaturePhase, time: CGFloat, dt: TimeInterval) {
        if phase != currentPhase {
            currentPhase = phase
            phaseElapsed = 0
        } else {
            phaseElapsed += CGFloat(dt)
        }
        animator?(phase, time, phaseElapsed, dt)
    }

    func applyPhase(_ index: Int, fraction: Double) {
        phaseUpdater?(index, fraction)
    }
}

enum CreatureArt {

    // MARK: - Shared helpers

    static func shade(_ color: UIColor, _ delta: CGFloat) -> UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard color.getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return color }
        return UIColor(hue: h,
                       saturation: max(0, min(1, s + delta * 0.16)),
                       brightness: max(0, min(1, b + delta)),
                       alpha: a)
    }

    static func shape(_ path: CGPath, _ fill: UIColor, line: CGFloat = 1.4,
                      stroke: UIColor = GameColors.ink) -> SKShapeNode {
        let node = SKShapeNode(path: path)
        node.fillColor = fill
        node.strokeColor = stroke
        node.lineWidth = line
        node.lineJoin = .round
        node.lineCap = .round
        node.isAntialiased = true
        return node
    }

    static func flat(_ path: CGPath, _ fill: UIColor) -> SKShapeNode {
        let node = SKShapeNode(path: path)
        node.fillColor = fill
        node.strokeColor = .clear
        node.lineWidth = 0
        return node
    }

    static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> CGPath {
        UIBezierPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r).cgPath
    }

    static func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x, y: y, width: w, height: h), transform: nil)
    }

    static func polygon(_ points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        path.closeSubpath()
        return path
    }

    static func strokePath(_ points: [CGPoint], width: CGFloat, color: UIColor) -> SKShapeNode {
        let path = CGMutablePath()
        guard let first = points.first else { return SKShapeNode() }
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        let node = SKShapeNode(path: path)
        node.fillColor = .clear
        node.strokeColor = color
        node.lineWidth = width
        node.lineCap = .round
        node.lineJoin = .round
        return node
    }

    /// Glowing eye: dark socket, luminous iris and a white glint.
    static func eye(_ radius: CGFloat, _ color: UIColor, glow: CGFloat = 2.2) -> SKNode {
        let node = SKNode()
        let socket = flat(ellipse(-radius * 1.35, -radius * 1.5, radius * 2.7, radius * 3.0),
                          GameColors.ink)
        node.addChild(socket)
        let iris = SKShapeNode(path: ellipse(-radius, -radius, radius * 2, radius * 2))
        iris.name = "iris"
        iris.fillColor = color
        iris.strokeColor = shade(color, -0.25)
        iris.lineWidth = max(0.5, radius * 0.25)
        iris.glowWidth = glow
        node.addChild(iris)
        let glint = flat(ellipse(-radius * 0.55, radius * 0.15, radius * 0.62, radius * 0.62), .white)
        glint.alpha = 0.9
        node.addChild(glint)
        return node
    }

    static func setGlow(_ eye: SKNode, _ width: CGFloat) {
        (eye.childNode(withName: "iris") as? SKShapeNode)?.glowWidth = width
    }

    static func lerp(_ current: inout CGFloat, _ target: CGFloat, _ dt: TimeInterval, _ speed: CGFloat = 16) {
        current += (target - current) * min(1, CGFloat(dt) * speed)
    }

    static let boneMid = UIColor(red: 0.886, green: 0.855, blue: 0.780, alpha: 1)
    static let boneLight = UIColor(red: 0.965, green: 0.945, blue: 0.878, alpha: 1)
    static let boneDark = UIColor(red: 0.655, green: 0.612, blue: 0.522, alpha: 1)
    static let ironMid = UIColor(red: 0.706, green: 0.765, blue: 0.824, alpha: 1)
    static let ironLight = UIColor(red: 0.886, green: 0.925, blue: 0.965, alpha: 1)
    static let ironDark = UIColor(red: 0.412, green: 0.475, blue: 0.553, alpha: 1)
    static let goldMid = UIColor(red: 0.949, green: 0.769, blue: 0.353, alpha: 1)
    static let goldLight = UIColor(red: 1.0, green: 0.914, blue: 0.639, alpha: 1)
    static let goldDark = UIColor(red: 0.616, green: 0.443, blue: 0.161, alpha: 1)
    static let woodMid = UIColor(red: 0.541, green: 0.376, blue: 0.216, alpha: 1)
    static let woodLight = UIColor(red: 0.706, green: 0.529, blue: 0.341, alpha: 1)
    static let woodDark = UIColor(red: 0.333, green: 0.220, blue: 0.125, alpha: 1)
    static let leafMid = UIColor(red: 0.369, green: 0.576, blue: 0.302, alpha: 1)
    static let leafLight = UIColor(red: 0.561, green: 0.757, blue: 0.427, alpha: 1)
    static let leafDark = UIColor(red: 0.208, green: 0.361, blue: 0.196, alpha: 1)
    static let cyanMid = UIColor(red: 0.435, green: 0.847, blue: 0.910, alpha: 1)
    static let cyanLight = UIColor(red: 0.769, green: 0.957, blue: 0.980, alpha: 1)
    static let cyanDark = UIColor(red: 0.184, green: 0.557, blue: 0.639, alpha: 1)
    static let lavaMid = UIColor(red: 1.0, green: 0.478, blue: 0.180, alpha: 1)
    static let lavaLight = UIColor(red: 1.0, green: 0.820, blue: 0.400, alpha: 1)
    static let lavaDark = UIColor(red: 0.698, green: 0.227, blue: 0.071, alpha: 1)

    // MARK: - Factory

    static func makeRig(for kind: EnemyKind) -> CreatureRig {
        let rig = CreatureRig()
        switch kind {
        case .slime: buildSlime(rig)
        case .brambleStalker: buildBrambleStalker(rig)
        case .tunnelBeetle: buildTunnelBeetle(rig)
        case .bat: buildBat(rig)
        case .skeleton: buildSkeleton(rig)
        case .thornTreant: buildThornTreant(rig)
        case .antlion: buildAntlion(rig)
        case .glassWraith: buildGlassWraith(rig)
        case .ashWyvern: buildAshWyvern(rig)
        case .moltenColossus: buildMoltenColossus(rig)
        case .harpy: buildHarpy(rig)
        case .brassSentinel: buildBrassSentinel(rig)
        case .tempestElemental: buildTempestElemental(rig)
        case .skyKnight: buildSkyKnight(rig)
        case .voidLeech: buildVoidLeech(rig)
        case .shadowMirror: buildShadowMirror(rig)
        case .voidSentinel: buildVoidSentinel(rig)
        case .echoMalakor: buildEchoMalakor(rig)
        case .barkolith, .ignisRex, .valkor, .malakor, .architect:
            BossArt.build(kind, on: rig)
        }
        return rig
    }

    // MARK: - Meadow Slime

    private static func buildSlime(_ rig: CreatureRig) {
        let tint = EnemyKind.slime.tint
        let light = shade(tint, 0.22)
        let deep = shade(tint, -0.36)
        let body = SKNode()
        rig.addChild(body)

        // Glossy translucent blob.
        let blob = CGMutablePath()
        blob.move(to: CGPoint(x: -15, y: -6))
        blob.addCurve(to: CGPoint(x: -8, y: 10), control1: CGPoint(x: -16, y: 2), control2: CGPoint(x: -14, y: 8))
        blob.addCurve(to: CGPoint(x: 0, y: 13), control1: CGPoint(x: -5, y: 12), control2: CGPoint(x: -2, y: 13))
        blob.addCurve(to: CGPoint(x: 8, y: 10), control1: CGPoint(x: 2, y: 13), control2: CGPoint(x: 5, y: 12))
        blob.addCurve(to: CGPoint(x: 15, y: -6), control1: CGPoint(x: 14, y: 8), control2: CGPoint(x: 16, y: 2))
        blob.addQuadCurve(to: CGPoint(x: 0, y: -9), control: CGPoint(x: 8, y: -9.5))
        blob.addQuadCurve(to: CGPoint(x: -15, y: -6), control: CGPoint(x: -8, y: -9.5))
        blob.closeSubpath()
        let jelly = shape(blob, tint.withAlphaComponent(0.76), line: 1.7, stroke: shade(tint, -0.4))
        body.addChild(jelly)

        // See-through inner puddle and nucleus.
        body.addChild(flat(ellipse(-9.5, -8.2, 19, 5.6), deep.withAlphaComponent(0.45)))
        let nucleus = flat(ellipse(-3.4, -2.0, 6.8, 6.2), deep.withAlphaComponent(0.58))
        body.addChild(nucleus)
        let bubbleL = flat(ellipse(-9, 2.2, 3.4, 3.4), UIColor.white.withAlphaComponent(0.34))
        let bubbleR = flat(ellipse(6, 4.4, 2.2, 2.2), UIColor.white.withAlphaComponent(0.30))
        body.addChild(bubbleL)
        body.addChild(bubbleR)

        // Glossy highlights.
        let gloss = flat(ellipse(-10, 3.4, 8.6, 6.4), light.withAlphaComponent(0.80))
        gloss.zRotation = -0.5
        body.addChild(gloss)
        let spec = flat(ellipse(-7.8, 7.6, 2.8, 2.0), UIColor.white.withAlphaComponent(0.85))
        body.addChild(spec)

        // Face.
        let eyeL = eye(1.9, deep, glow: 0)
        eyeL.position = CGPoint(x: -4.6, y: 0.6)
        body.addChild(eyeL)
        let eyeR = eye(1.9, deep, glow: 0)
        eyeR.position = CGPoint(x: 4.6, y: 0.6)
        body.addChild(eyeR)
        let mouth = flat(ellipse(-1.7, -3.6, 3.4, 1.6), deep.withAlphaComponent(0.85))
        body.addChild(mouth)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            let breathe = sin(t * 2.8) * 0.05
            switch phase {
            case .idle:
                tx = 1 - breathe * 0.8; ty = 1 + breathe
                body.position.y = sin(t * 2.8) * 0.6
            case .move:
                let s = sin(t * 9)
                tx = 1 - s * 0.12; ty = 1 + s * 0.17
                nucleus.position.y = s * 1.4
            case .windup:
                tx = 0.88; ty = 1.18
                body.position.y = 1.6
            case .attack:
                tx = 1.28; ty = 0.78
                body.position.y = -0.4
            case .hurt:
                tx = 1.16; ty = 0.72
            }
            lerp(&sx, tx, dt, 18)
            lerp(&sy, ty, dt, 18)
            body.xScale = sx
            body.yScale = sy
            if phase == .idle || phase == .windup { if phase == .idle { body.position.y = sin(t * 2.8) * 0.6 } }
            if phase == .hurt { body.position.y = -0.8 } else if phase != .idle && phase != .move { body.position.y = phase == .windup ? 1.6 : -0.4 }
            eyeL.xScale = phase == .windup ? 1.2 : 1
            eyeR.xScale = phase == .windup ? 1.2 : 1
        }
    }

    // MARK: - Bramble Stalker

    private static func buildBrambleStalker(_ rig: CreatureRig) {
        let tint = EnemyKind.brambleStalker.tint
        let light = shade(tint, 0.22)
        let dark = shade(tint, -0.24)
        let barkLight = woodLight
        let core = SKNode()
        rig.addChild(core)

        // Root bulb body.
        let bulb = shape(ellipse(-11, -13, 22, 18), dark, line: 1.6)
        core.addChild(bulb)
        core.addChild(flat(ellipse(-7, -11, 10, 6), tint.withAlphaComponent(0.7)))

        // Fan of thorny vines that creep and lash.
        let baseAngles: [CGFloat] = [-0.95, -0.48, 0.0, 0.48, 0.95]
        var vines: [SKNode] = []
        var vineBases: [CGFloat] = []
        for (index, angle) in baseAngles.enumerated() {
            let vine = SKNode()
            vine.position = CGPoint(x: CGFloat(index - 2) * 3.4, y: -1.5)
            vine.zRotation = angle
            vine.zPosition = CGFloat(index % 2)
            core.addChild(vine)
            let length: CGFloat = index % 2 == 0 ? 20 : 16.5
            let stem = shape(rect(-2.2, 0, 4.4, length, 2.2), index % 2 == 0 ? tint : light, line: 1.3)
            vine.addChild(stem)
            let tip = shape(ellipse(-2.8, length - 2.4, 5.6, 7.2), light, line: 1.2)
            vine.addChild(tip)
            // Thorns down both sides.
            var ty: CGFloat = 4.5
            var side: CGFloat = 1
            while ty < length - 3 {
                let thorn = shape(polygon([CGPoint(x: side * 1.8, y: ty),
                                           CGPoint(x: side * 6.6, y: ty + 2.4),
                                           CGPoint(x: side * 1.8, y: ty + 4.2)]),
                                  barkLight, line: 0.9)
                vine.addChild(thorn)
                ty += 5.6
                side = -side
            }
            vines.append(vine)
            vineBases.append(angle)
        }

        // Glowing eyes nested in the briar heart and a dark maw.
        let eyeL = eye(1.9, GameColors.gold, glow: 2.6)
        eyeL.position = CGPoint(x: -4.0, y: 0.4)
        eyeL.zPosition = 3
        core.addChild(eyeL)
        let eyeR = eye(1.9, GameColors.gold, glow: 2.6)
        eyeR.position = CGPoint(x: 4.0, y: 0.4)
        eyeR.zPosition = 3
        core.addChild(eyeR)
        let maw = shape(ellipse(-3.2, -5.2, 6.4, 3.4), GameColors.ink, line: 1.0)
        maw.zPosition = 3
        core.addChild(maw)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var offsetX: CGFloat = 0
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var lean: CGFloat = 0
            var waveAmp: CGFloat = 0.08
            var waveSpeed: CGFloat = 2.2
            var glow: CGFloat = 2.6
            switch phase {
            case .idle:
                waveAmp = 0.08; waveSpeed = 2.2
            case .move:
                waveAmp = 0.16; waveSpeed = 7.5
                ty = 1 + sin(t * 7.5) * 0.04
                core.position.y = abs(sin(t * 7.5)) * 1.2
            case .windup:
                lean = -0.22
                tx = 0.94; ty = 1.1
                glow = 5.5
                waveAmp = 0.24; waveSpeed = 14
            case .attack:
                lean = 0.5
                tx = 1.12; ty = 0.92
                glow = 4.0
                waveAmp = 0.05; waveSpeed = 12
            case .hurt:
                tx = 0.86; ty = 0.86
                glow = 1.0
            }
            let spread: CGFloat = phase == .windup ? 0.22 : (phase == .attack ? -0.35 : 0)
            let swayScale: CGFloat = phase == .move ? 0.10 : 0.04
            for (index, vine) in vines.enumerated() {
                let base: CGFloat = vineBases[index]
                let idx: CGFloat = CGFloat(index)
                let sway: CGFloat = sin(t * waveSpeed + idx * 0.9) * waveAmp
                vine.zRotation = base * (1 + spread) + sway
                vine.yScale = 1 + sin(t * waveSpeed + idx * 1.3) * swayScale
            }
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            lerp(&offsetX, lean * 6, dt, 18)
            core.xScale = sx
            core.yScale = sy
            core.zRotation = lean * 0.6
            core.position.x = offsetX
            if phase == .idle { core.position.y = 0 }
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Tunnel Beetle

    private static func buildTunnelBeetle(_ rig: CreatureRig) {
        let tint = EnemyKind.tunnelBeetle.tint
        let light = shade(tint, 0.25)
        let dark = shade(tint, -0.25)
        let deep = shade(tint, -0.42)

        // Six scuttling legs behind the shell.
        let legRoot = SKNode()
        legRoot.zPosition = -1
        rig.addChild(legRoot)
        var legs: [SKNode] = []
        for i in 0..<3 {
            for side in [-1, 1] as [CGFloat] {
                let leg = SKNode()
                leg.position = CGPoint(x: -9 + CGFloat(i) * 7.5, y: -8)
                leg.xScale = side
                let upper = shape(rect(-1.2, -3, 2.4, 9, 1.2), deep, line: 1.1)
                upper.zRotation = 0.55
                upper.position = CGPoint(x: 1.5, y: -1)
                leg.addChild(upper)
                let lower = shape(rect(-1.0, -10.5, 2.0, 7.5, 1.0), deep, line: 1.0)
                lower.zRotation = -0.45
                lower.position = CGPoint(x: 5.6, y: -5.2)
                leg.addChild(lower)
                legRoot.addChild(leg)
                legs.append(leg)
            }
        }

        // Layered shiny shell: dark base, mid plate, light top plate.
        let shell = SKNode()
        rig.addChild(shell)
        shell.addChild(shape(ellipse(-15, -12, 26, 23), deep, line: 1.7))
        shell.addChild(shape(ellipse(-12.5, -11.5, 22.5, 21), dark, line: 1.5))
        shell.addChild(shape(ellipse(-9.5, -10, 18, 19), tint, line: 1.4))
        let topPlate = shape(ellipse(-6.5, -7.5, 12.5, 14.5), light, line: 1.2)
        shell.addChild(topPlate)
        // Plate seams.
        let seam1 = strokePath([CGPoint(x: -11, y: -4), CGPoint(x: -4, y: 3), CGPoint(x: 4, y: 6)], width: 1.2, color: deep)
        shell.addChild(seam1)
        let seam2 = strokePath([CGPoint(x: -12, y: -7), CGPoint(x: -5, y: -2)], width: 1.1, color: deep)
        shell.addChild(seam2)
        // Gloss highlight.
        let gloss = flat(ellipse(-7.5, 4.5, 7.5, 4.2), UIColor.white.withAlphaComponent(0.62))
        gloss.zRotation = -0.55
        shell.addChild(gloss)
        let glossDot = flat(ellipse(-4.0, 8.2, 2.2, 1.4), UIColor.white.withAlphaComponent(0.85))
        glossDot.zRotation = -0.55
        shell.addChild(glossDot)

        // Head with pincers and glowing eyes.
        let head = SKNode()
        head.position = CGPoint(x: 9.5, y: -2.5)
        head.zPosition = 2
        rig.addChild(head)
        head.addChild(shape(ellipse(-5.5, -5.5, 12, 11.5), deep, line: 1.5))
        head.addChild(flat(ellipse(-3.2, -1.2, 6.5, 6.5), tint.withAlphaComponent(0.85)))
        let eyeL = eye(1.35, goldLight, glow: 2.0)
        eyeL.position = CGPoint(x: 1.2, y: 1.8)
        head.addChild(eyeL)
        let eyeR = eye(1.35, goldLight, glow: 2.0)
        eyeR.position = CGPoint(x: 3.6, y: -0.2)
        head.addChild(eyeR)

        // Antennae.
        let antennaL = strokePath([CGPoint(x: 2, y: 4.5), CGPoint(x: 5, y: 9), CGPoint(x: 8.5, y: 8.5)], width: 1.2, color: deep)
        head.addChild(antennaL)
        let antennaR = strokePath([CGPoint(x: 4, y: 3.5), CGPoint(x: 8, y: 6), CGPoint(x: 11, y: 4)], width: 1.2, color: deep)
        head.addChild(antennaR)

        // Pincers hinged at the front of the head.
        func makePincer(upper: Bool) -> SKNode {
            let pivot = SKNode()
            pivot.position = CGPoint(x: 5.2, y: upper ? 0.6 : -2.6)
            let curve = CGMutablePath()
            if upper {
                curve.move(to: CGPoint(x: -1.4, y: 1.8))
                curve.addQuadCurve(to: CGPoint(x: 10.5, y: 4.2), control: CGPoint(x: 5.5, y: 5.4))
                curve.addQuadCurve(to: CGPoint(x: 11.2, y: 1.0), control: CGPoint(x: 12.1, y: 2.8))
                curve.addQuadCurve(to: CGPoint(x: -1.4, y: -1.4), control: CGPoint(x: 5.0, y: 0.6))
            } else {
                curve.move(to: CGPoint(x: -1.4, y: -1.8))
                curve.addQuadCurve(to: CGPoint(x: 10.5, y: -4.2), control: CGPoint(x: 5.5, y: -5.4))
                curve.addQuadCurve(to: CGPoint(x: 11.2, y: -1.0), control: CGPoint(x: 12.1, y: -2.8))
                curve.addQuadCurve(to: CGPoint(x: -1.4, y: 1.4), control: CGPoint(x: 5.0, y: -0.6))
            }
            curve.closeSubpath()
            let jaw = shape(curve, light, line: 1.4)
            pivot.addChild(jaw)
            let ridge = flat(ellipse(1.0, upper ? 1.4 : -2.6, 6.5, 1.3), tint)
            pivot.addChild(ridge)
            head.addChild(pivot)
            return pivot
        }
        let pincerUpper = makePincer(upper: true)
        let pincerLower = makePincer(upper: false)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var jawOpen: CGFloat = 0.12 + sin(t * 2.4) * 0.06
            var legAmp: CGFloat = 0.10
            var legSpeed: CGFloat = 4
            var bob: CGFloat = 0
            var glow: CGFloat = 2.0
            switch phase {
            case .idle:
                bob = sin(t * 2.4) * 0.5
            case .move:
                bob = abs(sin(t * 16)) * 1.2
                legAmp = 0.62; legSpeed = 16
            case .windup:
                tx = 0.94; ty = 1.08
                jawOpen = 0.85
                glow = 4.6
                bob = 1.2
            case .attack:
                tx = 1.14; ty = 0.9
                jawOpen = 0.0
                glow = 3.2
            case .hurt:
                tx = 0.86; ty = 0.84
                jawOpen = 0.35
            }
            for (index, leg) in legs.enumerated() {
                leg.zRotation = sin(t * legSpeed + CGFloat(index) * 1.7) * legAmp
            }
            pincerUpper.zRotation = jawOpen
            pincerLower.zRotation = -jawOpen
            antennaL.zRotation = sin(t * 5) * 0.18
            antennaR.zRotation = sin(t * 5 + 1) * 0.18
            head.zRotation = phase == .windup ? -0.25 : (phase == .attack ? 0.18 : 0)
            lerp(&sx, tx, dt, 18)
            lerp(&sy, ty, dt, 18)
            shell.xScale = sx
            shell.yScale = sy
            shell.position.y = bob * 0.6
            head.position.y = -2.5 + bob * 0.4
            legRoot.position.y = bob * 0.3
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Gloom Bat

    private static func buildBat(_ rig: CreatureRig) {
        let tint = EnemyKind.bat.tint
        let light = shade(tint, 0.24)
        let dark = shade(tint, -0.28)
        let membrane = UIColor(red: 0.36, green: 0.24, blue: 0.48, alpha: 1)

        func makeWing(mirrored: Bool) -> SKNode {
            let wing = SKNode()
            wing.xScale = mirrored ? 1 : -1
            let path = CGMutablePath()
            path.move(to: .zero)
            path.addQuadCurve(to: CGPoint(x: -21, y: 8), control: CGPoint(x: -11, y: 9.5))
            path.addLine(to: CGPoint(x: -16.5, y: 1.5))
            path.addLine(to: CGPoint(x: -19, y: -6))
            path.addQuadCurve(to: CGPoint(x: -11.5, y: -2.4), control: CGPoint(x: -15.5, y: -4))
            path.addQuadCurve(to: CGPoint(x: -6.5, y: -6.5), control: CGPoint(x: -9.5, y: -5))
            path.addQuadCurve(to: CGPoint(x: 0, y: -4), control: CGPoint(x: -3, y: -5.5))
            path.closeSubpath()
            wing.addChild(shape(path, membrane, line: 1.5, stroke: dark))
            let rib1 = strokePath([CGPoint(x: -2, y: 0.5), CGPoint(x: -17, y: 4.5)], width: 1.0, color: light)
            let rib2 = strokePath([CGPoint(x: -2, y: -1.5), CGPoint(x: -15, y: -3.5)], width: 0.9, color: tint)
            wing.addChild(rib1)
            wing.addChild(rib2)
            return wing
        }

        let wingRoot = SKNode()
        wingRoot.position = CGPoint(x: 0, y: 1)
        wingRoot.zPosition = -1
        rig.addChild(wingRoot)
        let wingL = makeWing(mirrored: true)
        wingL.position = CGPoint(x: -5, y: 2)
        wingRoot.addChild(wingL)
        let wingR = makeWing(mirrored: false)
        wingR.position = CGPoint(x: 5, y: 2)
        wingRoot.addChild(wingR)

        let body = SKNode()
        rig.addChild(body)
        body.addChild(shape(ellipse(-8.5, -9.5, 17, 18), tint, line: 1.6))
        body.addChild(flat(ellipse(-5.2, -7.5, 10.4, 9.5), light.withAlphaComponent(0.70)))

        // Big ears with inner highlights.
        let earL = shape(polygon([CGPoint(x: -7.5, y: 4), CGPoint(x: -10.5, y: 15.5), CGPoint(x: -1.6, y: 7)]), tint, line: 1.3)
        body.addChild(earL)
        let earR = shape(polygon([CGPoint(x: 7.5, y: 4), CGPoint(x: 10.5, y: 15.5), CGPoint(x: 1.6, y: 7)]), tint, line: 1.3)
        body.addChild(earR)
        body.addChild(flat(polygon([CGPoint(x: -6.6, y: 5.6), CGPoint(x: -8.8, y: 12.5), CGPoint(x: -3.2, y: 7.4)]), light.withAlphaComponent(0.65)))
        body.addChild(flat(polygon([CGPoint(x: 6.6, y: 5.6), CGPoint(x: 8.8, y: 12.5), CGPoint(x: 3.2, y: 7.4)]), light.withAlphaComponent(0.65)))

        // Glowing eyes, nose and fangs.
        let eyeL = eye(1.8, goldLight, glow: 2.4)
        eyeL.position = CGPoint(x: -3.5, y: 0.8)
        body.addChild(eyeL)
        let eyeR = eye(1.8, goldLight, glow: 2.4)
        eyeR.position = CGPoint(x: 3.5, y: 0.8)
        body.addChild(eyeR)
        body.addChild(flat(ellipse(-1.3, -2.8, 2.6, 1.8), dark))
        let fangL = shape(polygon([CGPoint(x: -2.6, y: -4.4), CGPoint(x: -1.2, y: -4.4), CGPoint(x: -1.9, y: -7.0)]), boneLight, line: 0.8)
        let fangR = shape(polygon([CGPoint(x: 1.2, y: -4.4), CGPoint(x: 2.6, y: -4.4), CGPoint(x: 1.9, y: -7.0)]), boneLight, line: 0.8)
        body.addChild(fangL)
        body.addChild(fangR)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var flap: CGFloat = 0.55 * sin(t * 15)
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var tilt: CGFloat = 0
            var glow: CGFloat = 2.4
            var lift: CGFloat = 0
            switch phase {
            case .idle:
                lift = sin(t * 3.2) * 1.2
                flap = 0.45 * sin(t * 10)
            case .move:
                lift = sin(t * 9) * 1.6
                flap = 0.62 * sin(t * 17)
                tilt = 0.12
            case .windup:
                flap = 0.95
                lift = 2.4
                glow = 5.0
                ty = 1.08
            case .attack:
                flap = -0.45
                tilt = 0.34
                tx = 1.14; ty = 0.86
                glow = 3.6
                lift = -1
            case .hurt:
                tx = 0.84; ty = 0.86
                flap = 0.2
                glow = 1.0
            }
            wingL.zRotation = -flap
            wingR.zRotation = flap
            earL.zRotation = 0.05 + sin(t * 4) * 0.05
            earR.zRotation = -0.05 - sin(t * 4) * 0.05
            body.zRotation = tilt
            body.position.y = lift
            wingRoot.position.y = 1 + lift * 0.6
            lerp(&sx, tx, dt, 18)
            lerp(&sy, ty, dt, 18)
            body.xScale = sx
            body.yScale = sy
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Skeleton Knight

    private static func buildSkeleton(_ rig: CreatureRig) {
        let rustMid = UIColor(red: 0.62, green: 0.40, blue: 0.26, alpha: 1)
        let rustLight = shade(rustMid, 0.22)
        let rustDark = shade(rustMid, -0.24)
        let cloth = UIColor(red: 0.55, green: 0.18, blue: 0.20, alpha: 1)

        func boneLeg() -> SKNode {
            let leg = SKNode()
            leg.addChild(shape(rect(-1.8, -9.5, 3.6, 10, 1.6), boneMid, line: 1.3))
            leg.addChild(shape(ellipse(-2.8, -12.0, 6.2, 3.4), boneDark, line: 1.2))
            return leg
        }
        let legL = boneLeg()
        legL.position = CGPoint(x: -4, y: -7)
        rig.addChild(legL)
        let legR = boneLeg()
        legR.position = CGPoint(x: 4, y: -7)
        rig.addChild(legR)

        let torso = SKNode()
        rig.addChild(torso)
        // Tattered tabard with a belt.
        torso.addChild(shape(polygon([CGPoint(x: -6.5, y: 5), CGPoint(x: 6.5, y: 5), CGPoint(x: 7.5, y: -9),
                                      CGPoint(x: 3.5, y: -6.5), CGPoint(x: 0, y: -10), CGPoint(x: -3.5, y: -6.5), CGPoint(x: -7.5, y: -9)]),
                             cloth, line: 1.4))
        torso.addChild(flat(rect(-5, -8, 3, 11, 1.5), shade(cloth, -0.2)))
        torso.addChild(flat(rect(2, -8, 3.4, 11, 1.5), shade(cloth, 0.18)))
        // Ribcage.
        torso.addChild(shape(ellipse(-5.5, 1.5, 11, 9), boneDark, line: 1.3))
        for y in [2.2, 4.6, 6.8] as [CGFloat] {
            torso.addChild(strokePath([CGPoint(x: -4.4, y: y), CGPoint(x: 0, y: y - 0.8), CGPoint(x: 4.4, y: y)], width: 1.5, color: boneLight))
        }
        torso.addChild(strokePath([CGPoint(x: 0, y: 1.5), CGPoint(x: 0, y: 9.5)], width: 1.7, color: boneMid))
        // Leather belt.
        torso.addChild(shape(rect(-6.6, -2.5, 13.2, 2.8, 1.0), woodMid, line: 1.1))
        torso.addChild(shape(rect(-1.8, -3.0, 3.6, 3.8, 0.8), goldMid, line: 0.9))
        // Pauldrons.
        torso.addChild(shape(ellipse(-11.5, 4, 8.5, 7.5), ironMid, line: 1.4))
        torso.addChild(shape(ellipse(3, 4, 8.5, 7.5), ironMid, line: 1.4))
        torso.addChild(flat(ellipse(-10, 7.2, 5, 2.6), ironLight))
        torso.addChild(flat(ellipse(4.5, 7.2, 5, 2.6), ironLight))

        // Skull under a rusty iron cap with a crimson crest.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 13.5)
        rig.addChild(head)
        head.addChild(shape(ellipse(-6.6, -6.2, 13.2, 11.6), boneMid, line: 1.5))
        head.addChild(flat(ellipse(-4.4, -1.4, 5.4, 3.4), boneLight))
        head.addChild(shape(rect(-4.2, -8.4, 8.4, 3.6, 1.4), boneDark, line: 1.2))
        // Helmet dome + nasal guard + crest.
        let helm = shape(ellipse(-8.2, 0.4, 16.4, 8.4), ironDark, line: 1.5)
        head.addChild(helm)
        head.addChild(flat(ellipse(-5.6, 4.0, 8.5, 2.6), ironLight.withAlphaComponent(0.8)))
        head.addChild(shape(rect(-1.3, -3.4, 2.6, 6.0, 1.0), ironMid, line: 1.0))
        let crest = shape(polygon([CGPoint(x: -1.6, y: 7.6), CGPoint(x: 0.4, y: 14.5), CGPoint(x: 5.6, y: 9.6), CGPoint(x: 1.8, y: 8.0)]), cloth, line: 1.2)
        head.addChild(crest)
        let eyeL = eye(1.7, cyanMid, glow: 3.0)
        eyeL.position = CGPoint(x: -3.2, y: 0.4)
        head.addChild(eyeL)
        let eyeR = eye(1.7, cyanMid, glow: 3.0)
        eyeR.position = CGPoint(x: 3.2, y: 0.4)
        head.addChild(eyeR)
        for x in [-1.6, 1.6] as [CGFloat] {
            head.addChild(flat(rect(x - 0.7, -6.0, 1.4, 2.6, 0.5), GameColors.ink))
        }

        // Shield arm (left) and rusty Pick-Blade arm (right).
        let shieldArm = SKNode()
        shieldArm.position = CGPoint(x: -9.5, y: 4)
        rig.addChild(shieldArm)
        shieldArm.addChild(shape(rect(-1.5, -6.5, 3.0, 7.5, 1.4), boneMid, line: 1.2))
        let shield = shape(ellipse(-6.8, -13.5, 13.6, 15.5), woodMid, line: 1.6)
        shield.position = CGPoint(x: -3.0, y: 1)
        shieldArm.addChild(shield)
        let shieldRim = shape(ellipse(-6.8, -13.5, 13.6, 15.5), .clear, line: 1.4, stroke: ironMid)
        shieldRim.position = shield.position
        shieldArm.addChild(shieldRim)
        shieldArm.addChild(flat(rect(-5.2, -6.6, 10.4, 2.0, 0.8), rustMid))
        shieldArm.addChild(shape(ellipse(-5.4, -6.4, 5.4, 5.4), ironMid, line: 1.2))

        let swordArm = SKNode()
        swordArm.position = CGPoint(x: 9.5, y: 4)
        swordArm.zPosition = 2
        rig.addChild(swordArm)
        swordArm.addChild(shape(rect(-1.5, -6.5, 3.0, 7.5, 1.4), boneMid, line: 1.2))
        let blade = shape(polygon([CGPoint(x: -1.8, y: 0), CGPoint(x: 1.8, y: 0), CGPoint(x: 1.4, y: 20), CGPoint(x: 0, y: 25), CGPoint(x: -1.4, y: 20)]), rustMid, line: 1.3)
        blade.position = CGPoint(x: 0, y: -3)
        blade.zRotation = -0.25
        swordArm.addChild(blade)
        let edge = flat(rect(-1.0, 1, 1.0, 18, 0.5), rustLight)
        edge.position = blade.position
        edge.zRotation = -0.25
        swordArm.addChild(edge)
        let guardBar = shape(rect(-4.2, 0, 8.4, 2.0, 0.8), rustDark, line: 1.0)
        guardBar.position = CGPoint(x: 0.8, y: -3)
        guardBar.zRotation = -0.25
        swordArm.addChild(guardBar)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var armTarget: CGFloat = -0.25
            var glow: CGFloat = 3.0
            var stride: CGFloat = 0
            var bob: CGFloat = sin(t * 2.6) * 0.5
            switch phase {
            case .idle:
                armTarget = -0.25 + sin(t * 2.2) * 0.05
            case .move:
                stride = sin(t * 9) * 0.55
                bob = abs(sin(t * 9)) * 1.3
                armTarget = -0.25 - stride * 0.25
            case .windup:
                armTarget = -1.65
                glow = 5.6
                bob = 1.0
            case .attack:
                armTarget = 0.85
                glow = 4.2
            case .hurt:
                tx = 0.88; ty = 0.9
                armTarget = 0.2
                glow = 1.2
            }
            legL.zRotation = stride * 0.75
            legR.zRotation = -stride * 0.75
            swordArm.zRotation += (armTarget - swordArm.zRotation) * min(1, CGFloat(dt) * 18)
            shieldArm.zRotation = sin(t * 2.6) * 0.04
            head.zRotation = sin(t * 2.2) * 0.05
            torso.position.y = bob
            head.position.y = 13.5 + bob
            shieldArm.position.y = 4 + bob
            swordArm.position.y = 4 + bob
            lerp(&sx, tx, dt, 18)
            lerp(&sy, ty, dt, 18)
            torso.xScale = sx; torso.yScale = sy
            head.xScale = sx; head.yScale = sy
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Thorn-Back Treant (elite)

    private static func buildThornTreant(_ rig: CreatureRig) {
        let trunkDeep = shade(woodDark, -0.08)
        let crown = SKNode()
        crown.position = CGPoint(x: 0, y: 16)
        crown.zPosition = 2
        rig.addChild(crown)
        let crownPuffs: [(CGFloat, CGFloat, CGFloat)] = [(-10, 2, 13), (0, 5, 15), (9, 2, 13)]
        for (i, p) in crownPuffs.enumerated() {
            crown.addChild(shape(ellipse(p.0 - p.2, p.1, p.2 * 2, p.2 * 1.7), i == 1 ? leafMid : leafDark, line: 1.4))
            crown.addChild(flat(ellipse(p.0 - p.2 * 0.6, p.1 + p.2 * 0.55, p.2 * 1.1, p.2 * 0.7), leafLight.withAlphaComponent(0.75)))
        }

        let body = SKNode()
        rig.addChild(body)
        // Root legs.
        for side in [-1, 1] as [CGFloat] {
            body.addChild(shape(polygon([CGPoint(x: side * 4, y: -15), CGPoint(x: side * 14, y: -24), CGPoint(x: side * 17, y: -20), CGPoint(x: side * 11, y: -12)]), trunkDeep, line: 1.5))
        }
        // Trunk with bark shading.
        let trunkPath = CGMutablePath()
        trunkPath.move(to: CGPoint(x: -14, y: -17))
        trunkPath.addQuadCurve(to: CGPoint(x: -12, y: 8), control: CGPoint(x: -17, y: -4))
        trunkPath.addQuadCurve(to: CGPoint(x: -7, y: 18), control: CGPoint(x: -13, y: 14))
        trunkPath.addLine(to: CGPoint(x: 0, y: 20))
        trunkPath.addLine(to: CGPoint(x: 7, y: 18))
        trunkPath.addQuadCurve(to: CGPoint(x: 12, y: 8), control: CGPoint(x: 13, y: 14))
        trunkPath.addQuadCurve(to: CGPoint(x: 14, y: -17), control: CGPoint(x: 17, y: -4))
        trunkPath.addQuadCurve(to: CGPoint(x: 0, y: -19), control: CGPoint(x: 8, y: -19.5))
        trunkPath.addQuadCurve(to: CGPoint(x: -14, y: -17), control: CGPoint(x: -8, y: -19.5))
        trunkPath.closeSubpath()
        body.addChild(shape(trunkPath, woodMid, line: 1.8))
        // Bark grooves + lit side.
        body.addChild(flat(polygon([CGPoint(x: -12, y: -14), CGPoint(x: -10, y: 6), CGPoint(x: -5, y: -12)]), woodLight.withAlphaComponent(0.55)))
        body.addChild(flat(polygon([CGPoint(x: 6, y: -16), CGPoint(x: 9, y: 8), CGPoint(x: 12.5, y: -12)]), woodDark.withAlphaComponent(0.8)))
        body.addChild(strokePath([CGPoint(x: -8, y: -13), CGPoint(x: -6, y: 0), CGPoint(x: -8, y: 12)], width: 1.3, color: woodDark))
        body.addChild(strokePath([CGPoint(x: 1, y: -15), CGPoint(x: 2.5, y: -2)], width: 1.2, color: woodDark))
        // Moss blanket on shoulders.
        body.addChild(shape(ellipse(-13, 10, 12, 7), leafMid, line: 1.2))
        body.addChild(shape(ellipse(2, 11, 12, 6.5), leafDark, line: 1.2))
        body.addChild(flat(ellipse(-11, 13, 6, 2.4), leafLight))
        // Thorn spikes along the back and shoulders.
        let thorns: [(CGPoint, CGFloat, CGFloat)] = [
            (CGPoint(x: -9, y: 15), 7, -0.4), (CGPoint(x: 9, y: 15), 7, 0.4),
            (CGPoint(x: -2, y: 18), 8.5, 0.05), (CGPoint(x: -13, y: 6), 6.5, -1.15),
            (CGPoint(x: 13, y: 6), 6.5, 1.15)
        ]
        for (pos, len, rot) in thorns {
            let thorn = shape(polygon([CGPoint(x: -2.3, y: 0), CGPoint(x: 2.3, y: 0), CGPoint(x: 0, y: len)]), woodLight, line: 1.2)
            thorn.position = pos
            thorn.zRotation = rot
            body.addChild(thorn)
            let shadeSide = shape(polygon([CGPoint(x: 0.4, y: 0.6), CGPoint(x: 2.0, y: 0.6), CGPoint(x: 0.2, y: len * 0.82)]), woodDark.withAlphaComponent(0.65), line: 0)
            thorn.addChild(shadeSide)
        }

        // Hollow face with amber eyes and a knothole mouth.
        body.addChild(shape(ellipse(-8.8, -3.0, 17.6, 11.6), GameColors.ink, line: 1.5))
        let eyeL = eye(2.1, GameColors.gold, glow: 3.0)
        eyeL.position = CGPoint(x: -4.3, y: 2.0)
        body.addChild(eyeL)
        let eyeR = eye(2.1, GameColors.gold, glow: 3.0)
        eyeR.position = CGPoint(x: 4.3, y: 2.0)
        body.addChild(eyeR)
        body.addChild(shape(ellipse(-3.8, -3.2, 7.6, 3.6), trunkDeep, line: 1.1))
        body.addChild(flat(rect(-3.0, -1.8, 6.0, 1.0, 0.4), GameColors.ink.withAlphaComponent(0.85)))

        // Branch arms with leafy claws.
        func makeArm() -> SKNode {
            let arm = SKNode()
            let limb = shape(rect(-2.1, -15, 4.2, 16, 2.0), woodMid, line: 1.5)
            arm.addChild(limb)
            arm.addChild(flat(rect(-1.6, -13, 1.4, 12, 0.7), woodLight.withAlphaComponent(0.7)))
            arm.addChild(shape(rect(-1.5, -22, 3.0, 8.5, 1.4), woodDark, line: 1.3))
            for x in [-4.2, 0, 4.2] as [CGFloat] {
                let claw = shape(polygon([CGPoint(x: x - 1.6, y: -21), CGPoint(x: x + 1.6, y: -21), CGPoint(x: x * 0.8, y: -27.5)]), woodLight, line: 1.1)
                arm.addChild(claw)
            }
            arm.addChild(shape(ellipse(-5.2, -13.5, 6.2, 5.0), leafMid, line: 1.1))
            arm.addChild(flat(ellipse(-4.0, -11.0, 3.0, 1.6), leafLight))
            return arm
        }
        let armL = makeArm()
        armL.position = CGPoint(x: -12.5, y: 7)
        armL.xScale = -1
        armL.zPosition = 1
        rig.addChild(armL)
        let armR = makeArm()
        armR.position = CGPoint(x: 12.5, y: 7)
        armR.zPosition = 1
        rig.addChild(armR)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var armAngle: CGFloat = 0.3
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var targetArm: CGFloat = 0.32 + sin(t * 1.8) * 0.05
            var glow: CGFloat = 3.0
            var sway: CGFloat = sin(t * 1.6) * 0.03
            switch phase {
            case .idle:
                sway = sin(t * 1.6) * 0.03
            case .move:
                sway = sin(t * 5.2) * 0.06
                armAngle = -1
                targetArm = 0.5 + sin(t * 5.2) * 0.22
                ty = 1 + abs(sin(t * 5.2)) * 0.03
            case .windup:
                targetArm = 1.45
                glow = 6.0
                ty = 1.06; tx = 0.96
                sway = -0.06
            case .attack:
                targetArm = -0.75
                glow = 4.4
                tx = 1.1; ty = 0.93
                sway = 0.10
            case .hurt:
                tx = 0.86; ty = 0.88
                targetArm = 0.9
                glow = 1.2
            }
            lerp(&armAngle, targetArm, dt, 14)
            armR.zRotation = -armAngle
            armL.zRotation = armAngle
            body.zRotation = sway
            crown.zRotation = sin(t * 2.4) * 0.07
            crown.xScale = 1 + sin(t * 2.0) * 0.03
            lerp(&sx, tx, dt, 14)
            lerp(&sy, ty, dt, 14)
            body.xScale = sx; body.yScale = sy
            crown.position.y = 16 * sy
            armL.position.y = 7 + sin(t * 1.8) * 0.6
            armR.position.y = 7 + sin(t * 1.8 + 0.8) * 0.6
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Antlion Charger

    private static func buildAntlion(_ rig: CreatureRig) {
        let tint = EnemyKind.antlion.tint
        let light = shade(tint, 0.24)
        let dark = shade(tint, -0.26)
        let deep = shade(tint, -0.44)

        let legRoot = SKNode()
        legRoot.zPosition = -1
        rig.addChild(legRoot)
        var legs: [SKNode] = []
        for i in 0..<3 {
            for side in [-1, 1] as [CGFloat] {
                let leg = SKNode()
                leg.position = CGPoint(x: -7 + CGFloat(i) * 6.5, y: -6)
                leg.xScale = side
                let upper = shape(rect(-1.1, -2, 2.2, 8, 1.1), deep, line: 1.0)
                upper.zRotation = 0.7
                upper.position = CGPoint(x: 1.2, y: -1)
                leg.addChild(upper)
                let lower = shape(rect(-0.9, -9, 1.8, 6.2, 0.9), deep, line: 0.9)
                lower.zRotation = -0.5
                lower.position = CGPoint(x: 4.8, y: -4.4)
                leg.addChild(lower)
                legRoot.addChild(leg)
                legs.append(leg)
            }
        }

        // Segmented sandy abdomen and thorax.
        let shell = SKNode()
        rig.addChild(shell)
        shell.addChild(shape(ellipse(-19, -11, 13, 17), deep, line: 1.5))
        shell.addChild(shape(ellipse(-12, -11, 14.5, 19), dark, line: 1.5))
        shell.addChild(shape(ellipse(-4, -12, 13, 19.5), tint, line: 1.5))
        shell.addChild(flat(ellipse(-17, 1.2, 5, 2.8), light.withAlphaComponent(0.5)))
        shell.addChild(flat(ellipse(-9.5, 2.6, 6, 3.2), light.withAlphaComponent(0.62)))
        shell.addChild(flat(ellipse(-1.5, 2.2, 6, 3.0), light.withAlphaComponent(0.72)))
        for (x, h) in [(-14.0, 4.6), (-7.0, 6.2), (0.0, 5.6)] as [(CGFloat, CGFloat)] {
            let spike = shape(polygon([CGPoint(x: -2, y: 0), CGPoint(x: 2, y: 0), CGPoint(x: 0.4, y: h)]), light, line: 1.0)
            spike.position = CGPoint(x: x, y: 4)
            shell.addChild(spike)
        }

        // Head and oversized mandibles.
        let head = SKNode()
        head.position = CGPoint(x: 9, y: -2.5)
        head.zPosition = 2
        rig.addChild(head)
        head.addChild(shape(ellipse(-6, -6, 13, 12), dark, line: 1.5))
        head.addChild(flat(ellipse(-3, -1, 6.5, 6), light.withAlphaComponent(0.65)))
        let eyeL = eye(1.2, lavaLight, glow: 1.8)
        eyeL.position = CGPoint(x: 0.4, y: 2.4)
        head.addChild(eyeL)
        let eyeR = eye(1.2, lavaLight, glow: 1.8)
        eyeR.position = CGPoint(x: 3.0, y: 0.6)
        head.addChild(eyeR)

        func makeMandible(upper: Bool) -> SKNode {
            let pivot = SKNode()
            pivot.position = CGPoint(x: 5.4, y: upper ? 0.4 : -2.6)
            let curve = CGMutablePath()
            let s: CGFloat = upper ? 1 : -1
            curve.move(to: CGPoint(x: -1.6, y: 2.0 * s))
            curve.addQuadCurve(to: CGPoint(x: 9.5, y: 7.0 * s), control: CGPoint(x: 5.5, y: 7.2 * s))
            curve.addQuadCurve(to: CGPoint(x: 13.0, y: 2.0 * s), control: CGPoint(x: 12.8, y: 5.4 * s))
            curve.addQuadCurve(to: CGPoint(x: 8.6, y: 4.2 * s), control: CGPoint(x: 10.6, y: 3.4 * s))
            curve.addQuadCurve(to: CGPoint(x: -1.6, y: -2.0 * s), control: CGPoint(x: 4.2, y: 0.6 * s))
            curve.closeSubpath()
            pivot.addChild(shape(curve, light, line: 1.5, stroke: deep))
            let ridge = flat(ellipse(1.0, upper ? 1.2 : -2.8, 6.5, 1.4), dark)
            pivot.addChild(ridge)
            head.addChild(pivot)
            return pivot
        }
        let mandibleUpper = makeMandible(upper: true)
        let mandibleLower = makeMandible(upper: false)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var jawOpen: CGFloat = 0.16 + sin(t * 2.2) * 0.07
            var legAmp: CGFloat = 0.10
            var legSpeed: CGFloat = 4
            var bob: CGFloat = sin(t * 2.2) * 0.5
            var glow: CGFloat = 1.8
            var rear: CGFloat = 0
            switch phase {
            case .idle:
                bob = sin(t * 2.2) * 0.5
            case .move:
                bob = abs(sin(t * 14)) * 1.2
                legAmp = 0.58; legSpeed = 22
            case .windup:
                tx = 0.93; ty = 1.09
                jawOpen = 1.0
                glow = 4.2
                rear = -0.2
                bob = 1.4
            case .attack:
                tx = 1.16; ty = 0.9
                jawOpen = 0.0
                glow = 3.0
                rear = 0.14
            case .hurt:
                tx = 0.86; ty = 0.84
                jawOpen = 0.4
            }
            for (index, leg) in legs.enumerated() {
                leg.zRotation = sin(t * legSpeed + CGFloat(index) * 1.9) * legAmp
            }
            mandibleUpper.zRotation = jawOpen
            mandibleLower.zRotation = -jawOpen
            shell.zRotation = rear
            shell.position.y = bob * 0.5
            head.position.x = 9 + (phase == .attack ? 4.5 : 0) + rear * 18
            head.position.y = -2.5 + bob * 0.4 + (phase == .windup ? 2.2 : 0)
            head.zRotation = rear * 1.4
            lerp(&sx, tx, dt, 18)
            lerp(&sy, ty, dt, 18)
            shell.xScale = sx; shell.yScale = sy
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Glass Wraith

    private static func buildGlassWraith(_ rig: CreatureRig) {
        let tint = EnemyKind.glassWraith.tint
        let light = cyanLight
        let dark = cyanDark

        let orbit = SKNode()
        orbit.zPosition = 3
        rig.addChild(orbit)
        var shards: [SKNode] = []
        for i in 0..<3 {
            let angle = CGFloat(i) * (2 * .pi / 3)
            let shard = SKNode()
            shard.position = CGPoint(x: cos(angle) * 17, y: sin(angle) * 17)
            shard.addChild(shape(polygon([CGPoint(x: 0, y: 5.4), CGPoint(x: 3.2, y: 0), CGPoint(x: 0, y: -5.4), CGPoint(x: -3.2, y: 0)]), light.withAlphaComponent(0.92), line: 1.1, stroke: dark))
            shard.addChild(flat(polygon([CGPoint(x: 0.4, y: 3.4), CGPoint(x: 1.6, y: 0.4), CGPoint(x: 0.4, y: -0.2)]), .white.withAlphaComponent(0.8)))
            shard.zRotation = angle + .pi / 2
            orbit.addChild(shard)
            shards.append(shard)
        }

        let body = SKNode()
        rig.addChild(body)
        // Wisp tail.
        body.addChild(shape(polygon([CGPoint(x: -8, y: -10), CGPoint(x: -6.5, y: -20), CGPoint(x: -2.6, y: -15), CGPoint(x: 0, y: -23), CGPoint(x: 3, y: -15), CGPoint(x: 6.5, y: -20), CGPoint(x: 8, y: -10)]), tint.withAlphaComponent(0.55), line: 1.4, stroke: dark))
        // Hooded glass cloak.
        let hood = CGMutablePath()
        hood.move(to: CGPoint(x: 0, y: 17))
        hood.addCurve(to: CGPoint(x: 12, y: 0), control1: CGPoint(x: 8, y: 14), control2: CGPoint(x: 11.5, y: 8))
        hood.addCurve(to: CGPoint(x: 8.5, y: -11), control1: CGPoint(x: 12.5, y: -5), control2: CGPoint(x: 10.5, y: -9))
        hood.addLine(to: CGPoint(x: 0, y: -8))
        hood.addLine(to: CGPoint(x: -8.5, y: -11))
        hood.addCurve(to: CGPoint(x: -12, y: 0), control1: CGPoint(x: -10.5, y: -9), control2: CGPoint(x: -12.5, y: -5))
        hood.addCurve(to: CGPoint(x: 0, y: 17), control1: CGPoint(x: -11.5, y: 8), control2: CGPoint(x: -8, y: 14))
        hood.closeSubpath()
        body.addChild(shape(hood, tint.withAlphaComponent(0.62), line: 1.6, stroke: dark))
        body.addChild(flat(ellipse(-8.6, 2, 5.4, 12), light.withAlphaComponent(0.48)))
        body.addChild(strokePath([CGPoint(x: 6.0, y: -9), CGPoint(x: 8.2, y: -1), CGPoint(x: 6.4, y: 8)], width: 1.1, color: light.withAlphaComponent(0.7)))
        // Faceted glass hands.
        for side in [-1, 1] as [CGFloat] {
            let hand = shape(polygon([CGPoint(x: 0, y: 4), CGPoint(x: 2.6, y: 0), CGPoint(x: 0, y: -4), CGPoint(x: -2.6, y: 0)]), light.withAlphaComponent(0.8), line: 1.0, stroke: dark)
            hand.position = CGPoint(x: side * 15, y: -2)
            body.addChild(hand)
        }
        // Hollow visor and glowing eyes.
        body.addChild(shape(ellipse(-6.6, -2.5, 13.2, 10), dark.withAlphaComponent(0.85), line: 1.2))
        let eyeL = eye(1.8, .white, glow: 3.0)
        eyeL.position = CGPoint(x: -3.2, y: 2.2)
        body.addChild(eyeL)
        let eyeR = eye(1.8, .white, glow: 3.0)
        eyeR.position = CGPoint(x: 3.2, y: 2.2)
        body.addChild(eyeR)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var glow: CGFloat = 3.0
            var orbitScale: CGFloat = 1
            var alpha: CGFloat = 1
            var tilt: CGFloat = 0
            switch phase {
            case .idle:
                orbitScale = 1 + sin(t * 2.0) * 0.06
            case .move:
                orbitScale = 1.05
                tilt = 0.1
            case .windup:
                orbitScale = 1.32
                glow = 6.0
                tx = 0.95; ty = 1.08
            case .attack:
                orbitScale = 1.5
                glow = 4.2
                tx = 1.12; ty = 0.9
                tilt = 0.22
            case .hurt:
                orbitScale = 0.85
                alpha = 0.62
                tx = 0.88; ty = 0.88
                glow = 1.2
            }
            body.position.y = sin(t * 2.6) * 1.5
            body.zRotation = tilt
            orbit.position.y = body.position.y
            orbit.zRotation = t * 1.4
            orbit.xScale = orbitScale
            orbit.yScale = orbitScale
            for (i, shard) in shards.enumerated() {
                shard.alpha = 0.78 + sin(t * 3.0 + CGFloat(i) * 2.1) * 0.2
            }
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            body.xScale = sx; body.yScale = sy
            body.alpha = alpha
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Ash Wyvern

    private static func buildAshWyvern(_ rig: CreatureRig) {
        let charMid = UIColor(red: 0.37, green: 0.32, blue: 0.33, alpha: 1)
        let charLight = shade(charMid, 0.2)
        let charDark = shade(charMid, -0.22)

        func makeWing(mirrored: Bool) -> SKNode {
            let wing = SKNode()
            wing.xScale = mirrored ? 1 : -1
            let path = CGMutablePath()
            path.move(to: .zero)
            path.addQuadCurve(to: CGPoint(x: -27, y: 13), control: CGPoint(x: -14, y: 14))
            path.addLine(to: CGPoint(x: -21, y: 6))
            path.addLine(to: CGPoint(x: -27, y: -3))
            path.addQuadCurve(to: CGPoint(x: -16, y: 1.5), control: CGPoint(x: -21, y: -1))
            path.addLine(to: CGPoint(x: -19, y: -8))
            path.addQuadCurve(to: CGPoint(x: -8, y: -2), control: CGPoint(x: -13, y: -4.5))
            path.addQuadCurve(to: CGPoint(x: 0, y: -5), control: CGPoint(x: -4, y: -5))
            path.closeSubpath()
            wing.addChild(shape(path, charDark, line: 1.5))
            let ribs = strokePath([CGPoint(x: -2, y: 0.6), CGPoint(x: -23, y: 9)], width: 1.0, color: charLight)
            wing.addChild(ribs)
            let emberEdge = strokePath([CGPoint(x: -26.2, y: 12), CGPoint(x: -21, y: 6.4), CGPoint(x: -26.2, y: -2.2)], width: 1.3, color: lavaMid.withAlphaComponent(0.9))
            wing.addChild(emberEdge)
            return wing
        }

        let wingRoot = SKNode()
        wingRoot.position = CGPoint(x: -2, y: 5)
        wingRoot.zPosition = -1
        rig.addChild(wingRoot)
        let wingL = makeWing(mirrored: true)
        wingL.position = CGPoint(x: -4, y: 3)
        wingRoot.addChild(wingL)
        let wingR = makeWing(mirrored: false)
        wingR.position = CGPoint(x: 4, y: 3)
        wingRoot.addChild(wingR)

        // Segmented tail with an ember tip.
        var tailSegs: [SKNode] = []
        var parentTail: SKNode = rig
        for i in 0..<4 {
            let seg = SKNode()
            if i == 0 { seg.position = CGPoint(x: -12, y: -5) } else { seg.position = CGPoint(x: -7.5, y: 0) }
            let width: CGFloat = 8.5 - CGFloat(i) * 1.3
            seg.addChild(shape(ellipse(-width, -width * 0.55, width, width * 1.1), i % 2 == 0 ? charMid : charDark, line: 1.3))
            parentTail.addChild(seg)
            tailSegs.append(seg)
            parentTail = seg
        }
        let flame = shape(polygon([CGPoint(x: -2, y: -3.4), CGPoint(x: -11, y: 0), CGPoint(x: -2, y: 3.4), CGPoint(x: 1.6, y: 0)]), lavaMid, line: 1.2, stroke: lavaDark)
        flame.position = CGPoint(x: -6, y: 0)
        parentTail.addChild(flame)
        let flameCore = flat(polygon([CGPoint(x: -1.6, y: -1.8), CGPoint(x: -6.6, y: 0), CGPoint(x: -1.6, y: 1.8)]), lavaLight)
        flameCore.position = CGPoint(x: -4.2, y: 0)
        parentTail.addChild(flameCore)

        // Body and ember belly plates.
        let body = SKNode()
        rig.addChild(body)
        body.addChild(shape(ellipse(-12, -10, 23, 19), charMid, line: 1.7))
        body.addChild(flat(ellipse(-8, -8, 14, 8), charDark.withAlphaComponent(0.8)))
        for (x, y) in [(-7.0, -7.2), (-1.5, -8.4), (4.0, -7.6)] as [(CGFloat, CGFloat)] {
            let plate = flat(ellipse(x, y, 6.4, 3.2), lavaMid.withAlphaComponent(0.82))
            plate.zRotation = -0.18
            body.addChild(plate)
        }
        body.addChild(strokePath([CGPoint(x: -10, y: 5), CGPoint(x: -4, y: 8), CGPoint(x: 3, y: 6)], width: 1.2, color: charLight))

        // Neck and horned head with burning maw.
        let head = SKNode()
        head.position = CGPoint(x: 10, y: 6)
        head.zPosition = 2
        rig.addChild(head)
        head.addChild(shape(polygon([CGPoint(x: -10, y: 3.5), CGPoint(x: -2, y: 5), CGPoint(x: 1, y: -4), CGPoint(x: -9, y: -4)]), charDark, line: 1.4))
        head.addChild(shape(ellipse(-5, -5, 15, 10.5), charMid, line: 1.6))
        head.addChild(flat(ellipse(-1.5, 1.6, 8, 2.4), charLight.withAlphaComponent(0.75)))
        // Horns.
        head.addChild(shape(polygon([CGPoint(x: -2, y: 4.4), CGPoint(x: -7.5, y: 13.5), CGPoint(x: 2.2, y: 5.0)]), charLight, line: 1.3))
        head.addChild(shape(polygon([CGPoint(x: 2.4, y: 4.2), CGPoint(x: 1.0, y: 12.0), CGPoint(x: 5.4, y: 4.0)]), charDark, line: 1.3))
        // Maw glow.
        let mawGlow = shape(ellipse(2.4, -5.2, 8.6, 4.4), lavaMid, line: 1.2, stroke: lavaDark)
        mawGlow.zRotation = -0.25
        head.addChild(mawGlow)
        let mawCore = flat(ellipse(4.0, -4.4, 4.6, 2.2), lavaLight)
        head.addChild(mawCore)
        for x in [3.8, 6.4, 8.8] as [CGFloat] {
            let tooth = shape(polygon([CGPoint(x: x - 1.0, y: -2.6), CGPoint(x: x + 1.0, y: -2.6), CGPoint(x: x, y: -4.8)]), boneLight, line: 0.7)
            head.addChild(tooth)
        }
        let upperSnout = shape(polygon([CGPoint(x: 4.4, y: 0.8), CGPoint(x: 11.4, y: -0.6), CGPoint(x: 9.6, y: 2.4), CGPoint(x: 4.0, y: 3.6)]), charMid, line: 1.4)
        head.addChild(upperSnout)
        let eyeL = eye(1.7, lavaLight, glow: 3.0)
        eyeL.position = CGPoint(x: 3.6, y: 3.0)
        head.addChild(eyeL)
        let eyeR = eye(1.4, lavaLight, glow: 2.6)
        eyeR.position = CGPoint(x: 7.4, y: 2.2)
        head.addChild(eyeR)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var flap: CGFloat = 0.55 * sin(t * 11)
            var glow: CGFloat = 3.0
            var headTarget = CGPoint(x: 10, y: 6)
            var headTilt: CGFloat = 0
            var maw: CGFloat = 1
            switch phase {
            case .idle:
                flap = 0.5 * sin(t * 8)
                headTarget = CGPoint(x: 10, y: 6 + sin(t * 2.4) * 0.8)
                headTilt = sin(t * 2.0) * 0.06
            case .move:
                flap = 0.6 * sin(t * 13)
                headTarget = CGPoint(x: 10.5, y: 6 + sin(t * 6) * 0.8)
            case .windup:
                flap = 0.9
                headTarget = CGPoint(x: 4.5, y: 11.5)
                headTilt = 0.42
                maw = 1.35
                glow = 5.6
            case .attack:
                flap = -0.35
                headTarget = CGPoint(x: 16.5, y: 3.5)
                headTilt = -0.3
                maw = 1.1
                glow = 4.2
                tx = 1.1; ty = 0.92
            case .hurt:
                tx = 0.86; ty = 0.86
                flap = 0.2
                glow = 1.2
            }
            tailSegs[0].zRotation = 0.16 + sin(t * 3.2) * 0.1
            for i in 1..<tailSegs.count {
                tailSegs[i].zRotation = 0.22 + sin(t * 3.2 - CGFloat(i) * 0.7) * 0.14
            }
            flame.setScale(1 + sin(t * 9) * 0.12)
            flameCore.setScale(1 + sin(t * 11 + 1) * 0.16)
            wingL.zRotation = -flap
            wingR.zRotation = flap
            wingRoot.position.y = 5 + sin(t * 3.0) * 0.6
            head.xScale = 1
            head.position.x += (headTarget.x - head.position.x) * min(1, CGFloat(dt) * 16)
            head.position.y += (headTarget.y - head.position.y) * min(1, CGFloat(dt) * 16)
            head.zRotation += (headTilt - head.zRotation) * min(1, CGFloat(dt) * 16)
            mawGlow.xScale = maw
            mawCore.xScale = maw
            mawGlow.alpha = 0.78 + sin(t * 7) * 0.16
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            body.xScale = sx; body.yScale = sy
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Molten Colossus (elite)

    private static func buildMoltenColossus(_ rig: CreatureRig) {
        let rockMid = UIColor(red: 0.31, green: 0.28, blue: 0.35, alpha: 1)
        let rockLight = shade(rockMid, 0.22)
        let rockDark = shade(rockMid, -0.2)
        let rockDeep = shade(rockMid, -0.38)

        // Stubby stone legs.
        for x in [-12.0, 3.0] {
            rig.addChild(shape(rect(x, -26, 10, 15, 3.5), rockDeep, line: 1.5))
            rig.addChild(flat(rect(x + 1.4, -25, 3, 11, 1.4), rockDark))
        }

        // Torso block with panel shading.
        let body = SKNode()
        rig.addChild(body)
        body.addChild(shape(rect(-16, -10, 32, 25, 6), rockMid, line: 1.9))
        body.addChild(flat(rect(-12.5, -6, 12, 17, 3.5), rockLight.withAlphaComponent(0.35)))
        body.addChild(flat(rect(5, -7, 9, 19, 3.5), rockDark.withAlphaComponent(0.75)))

        // Glowing lava cracks.
        let cracks: [[CGPoint]] = [
            [CGPoint(x: -13, y: 8), CGPoint(x: -9, y: 4.5), CGPoint(x: -11, y: 1), CGPoint(x: -6.5, y: -2)],
            [CGPoint(x: 10, y: 10), CGPoint(x: 7, y: 5), CGPoint(x: 11, y: 2), CGPoint(x: 8, y: -4)],
            [CGPoint(x: -12, y: -8), CGPoint(x: -8.5, y: -5.4), CGPoint(x: -10.5, y: -2.4)]
        ]
        var crackNodes: [SKShapeNode] = []
        for pts in cracks {
            let glow = strokePath(pts, width: 2.4, color: lavaMid)
            body.addChild(glow)
            let hot = strokePath(pts, width: 0.9, color: lavaLight)
            body.addChild(hot)
            crackNodes.append(glow)
        }

        // Molten core in the chest.
        let core = shape(ellipse(-7.5, -6.5, 14, 14), lavaMid, line: 1.4, stroke: lavaDark)
        core.glowWidth = 4
        body.addChild(core)
        let coreInner = flat(ellipse(-4, -3.2, 7, 7), lavaLight)
        coreInner.glowWidth = 2
        body.addChild(coreInner)

        // Boulder shoulders.
        body.addChild(shape(ellipse(-22, 6, 17, 16), rockDark, line: 1.6))
        body.addChild(shape(ellipse(5, 6, 17, 16), rockDark, line: 1.6))
        body.addChild(flat(ellipse(-19, 14, 9, 4.6), rockLight.withAlphaComponent(0.6)))
        body.addChild(flat(ellipse(8, 14, 9, 4.6), rockLight.withAlphaComponent(0.5)))
        body.addChild(strokePath([CGPoint(x: 14, y: 12), CGPoint(x: 17, y: 7), CGPoint(x: 15.5, y: 3)], width: 1.8, color: lavaMid))

        // Heavy arms with molten fists.
        func makeArm() -> SKNode {
            let arm = SKNode()
            arm.addChild(shape(rect(-4.8, -15, 9.6, 16, 4), rockDark, line: 1.6))
            arm.addChild(flat(rect(-3.4, -13, 3.2, 11, 1.4), rockLight.withAlphaComponent(0.35)))
            arm.addChild(shape(rect(-7.5, -31, 15, 16, 5), rockMid, line: 1.8))
            arm.addChild(flat(rect(-5.2, -28.5, 6, 8, 2.4), rockLight.withAlphaComponent(0.45)))
            for x in [-4.2, 0.6, 5.0] as [CGFloat] {
                let knuckle = shape(rect(x - 1.6, -21.5, 3.2, 3.6, 1.4), lavaMid, line: 0.9, stroke: lavaDark)
                knuckle.glowWidth = 1.6
                arm.addChild(knuckle)
            }
            arm.addChild(strokePath([CGPoint(x: -8, y: -29), CGPoint(x: -4, y: -25), CGPoint(x: -1, y: -27.5)], width: 1.8, color: lavaMid))
            return arm
        }
        let armL = makeArm()
        armL.position = CGPoint(x: -21, y: 2)
        armL.zPosition = 2
        rig.addChild(armL)
        let armR = makeArm()
        armR.position = CGPoint(x: 21, y: 2)
        armR.zPosition = 2
        rig.addChild(armR)

        // Carved head with slit eyes.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 19)
        head.zPosition = 3
        rig.addChild(head)
        head.addChild(shape(rect(-8, -5, 16, 13, 4), rockDark, line: 1.6))
        head.addChild(flat(rect(-6, 4, 9, 3, 1.4), rockLight.withAlphaComponent(0.5)))
        let glowEyes: [SKShapeNode] = [(-5.6, 0.8), (1.0, 0.8)].map { pos in
            let slit = SKShapeNode(path: rect(CGFloat(pos.0), CGFloat(pos.1), 4.6, 2.4, 1.2))
            slit.fillColor = lavaLight
            slit.strokeColor = .clear
            slit.lineWidth = 0
            slit.glowWidth = 3
            slit.zPosition = 4
            rig.addChild(slit)
            slit.position = CGPoint(x: 0, y: 19)
            return slit
        }

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var liftL: CGFloat = 0
        var liftR: CGFloat = 0
        var rotL: CGFloat = 0.12
        var rotR: CGFloat = -0.12
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var tLift: CGFloat = sin(t * 1.8) * 0.8
            var tRotL: CGFloat = 0.12 + sin(t * 1.8) * 0.03
            var tRotR: CGFloat = -0.12 - sin(t * 1.8 + 0.7) * 0.03
            var coreScale: CGFloat = 1 + sin(t * 4) * 0.07
            var crackAlpha: CGFloat = 0.85 + sin(t * 5) * 0.15
            var glow: CGFloat = 3.0
            switch phase {
            case .idle:
                break
            case .move:
                tLift = abs(sin(t * 5)) * 1.6
                tRotL = 0.12 + sin(t * 5) * 0.24
                tRotR = -0.12 - sin(t * 5) * 0.24
                coreScale = 1 + sin(t * 5) * 0.08
            case .windup:
                tLift = 9
                tRotL = 0.65
                tRotR = -0.65
                coreScale = 1.2
                crackAlpha = 1
                glow = 6.0
                ty = 1.05
            case .attack:
                tLift = -7
                tRotL = 0.34
                tRotR = -0.34
                coreScale = 1.12
                crackAlpha = 1
                glow = 4.4
                ty = 0.92; tx = 1.06
            case .hurt:
                tx = 0.92; ty = 0.9
                crackAlpha = 0.45
                glow = 1.4
            }
            lerp(&liftL, tLift, dt, 14)
            lerp(&liftR, tLift, dt, 14)
            lerp(&rotL, tRotL, dt, 14)
            lerp(&rotR, tRotR, dt, 14)
            armL.position.y = 2 + liftL
            armR.position.y = 2 + liftR
            armL.zRotation = rotL
            armR.zRotation = rotR
            core.xScale = coreScale; core.yScale = coreScale
            coreInner.xScale = coreScale; coreInner.yScale = coreScale
            for crack in crackNodes { crack.alpha = crackAlpha }
            for slit in glowEyes { slit.glowWidth = glow }
            rig.zRotation = phase == .move ? sin(t * 5) * 0.03 : 0
            lerp(&sx, tx, dt, 14)
            lerp(&sy, ty, dt, 14)
            body.xScale = sx; body.yScale = sy
            head.position.y = 19 * sy
        }
    }

    // MARK: - Cloud Harpy

    private static func buildHarpy(_ rig: CreatureRig) {
        let tint = EnemyKind.harpy.tint
        let light = shade(tint, 0.26)
        let dark = shade(tint, -0.24)

        func makeWing(mirrored: Bool) -> SKNode {
            let wing = SKNode()
            wing.xScale = mirrored ? 1 : -1
            let path = CGMutablePath()
            path.move(to: .zero)
            path.addQuadCurve(to: CGPoint(x: -26, y: 13), control: CGPoint(x: -13, y: 15))
            path.addLine(to: CGPoint(x: -22, y: 6.5))
            path.addLine(to: CGPoint(x: -26, y: 0))
            path.addLine(to: CGPoint(x: -17.5, y: 3))
            path.addLine(to: CGPoint(x: -19.5, y: -4.5))
            path.addLine(to: CGPoint(x: -11.5, y: 0))
            path.addLine(to: CGPoint(x: -11, y: -6.5))
            path.addLine(to: CGPoint(x: -5, y: -2))
            path.closeSubpath()
            wing.addChild(shape(path, light, line: 1.5, stroke: dark))
            let inner = CGMutablePath()
            inner.move(to: CGPoint(x: -1.5, y: 0.5))
            inner.addQuadCurve(to: CGPoint(x: -19, y: 9), control: CGPoint(x: -10, y: 10))
            inner.addLine(to: CGPoint(x: -15, y: 2.5))
            inner.addLine(to: CGPoint(x: -8, y: -1.5))
            inner.closeSubpath()
            wing.addChild(flat(inner, tint.withAlphaComponent(0.85)))
            wing.addChild(strokePath([CGPoint(x: -3, y: 0.5), CGPoint(x: -21, y: 9)], width: 1.0, color: UIColor.white.withAlphaComponent(0.7)))
            return wing
        }

        let wingL = makeWing(mirrored: true)
        wingL.position = CGPoint(x: -6, y: 3)
        wingL.zPosition = -1
        rig.addChild(wingL)
        let wingR = makeWing(mirrored: false)
        wingR.position = CGPoint(x: 6, y: 3)
        wingR.zPosition = -1
        rig.addChild(wingR)

        let body = SKNode()
        rig.addChild(body)
        // Tail fan.
        for (i, rot) in [-0.45, 0.0, 0.45].enumerated() {
            let feather = shape(polygon([CGPoint(x: -3, y: 0), CGPoint(x: 3, y: 0), CGPoint(x: 1.2, y: -11), CGPoint(x: -1.2, y: -11)]), i == 1 ? tint : dark, line: 1.2)
            feather.position = CGPoint(x: CGFloat(i - 1) * 2.2, y: -9)
            feather.zRotation = CGFloat(rot)
            body.addChild(feather)
        }
        // Feathered torso.
        body.addChild(shape(ellipse(-8, -11, 16, 20), tint, line: 1.6))
        body.addChild(flat(ellipse(-5, -9, 10, 13), light.withAlphaComponent(0.82)))
        body.addChild(strokePath([CGPoint(x: -5, y: -7), CGPoint(x: 0, y: -9.5), CGPoint(x: 5, y: -7)], width: 1.0, color: dark.withAlphaComponent(0.7)))
        body.addChild(strokePath([CGPoint(x: -4, y: -4), CGPoint(x: 0, y: -6.5), CGPoint(x: 4, y: -4)], width: 1.0, color: dark.withAlphaComponent(0.7)))

        // Talons.
        let talons = SKNode()
        talons.position = CGPoint(x: 0, y: -11)
        rig.addChild(talons)
        for side in [-1, 1] as [CGFloat] {
            let foot = SKNode()
            foot.position = CGPoint(x: side * 4.2, y: 0)
            foot.addChild(shape(rect(-1.2, -7, 2.4, 8, 1.1), goldMid, line: 1.0))
            for clawX in [-3.2, 0, 3.2] as [CGFloat] {
                foot.addChild(shape(polygon([CGPoint(x: clawX - 1.2, y: -6), CGPoint(x: clawX + 1.2, y: -6), CGPoint(x: clawX * 1.1, y: -11.5)]), goldLight, line: 1.0, stroke: goldDark))
            }
            talons.addChild(foot)
        }

        // Head with crest, beak and dark eyes.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 11.5)
        rig.addChild(head)
        head.addChild(shape(ellipse(-6.8, -6.4, 13.6, 13), light, line: 1.6))
        for (i, rot) in [-0.55, -0.2, 0.2].enumerated() {
            let crest = shape(polygon([CGPoint(x: -1.8, y: 0), CGPoint(x: 1.8, y: 0), CGPoint(x: 0.4, y: 8.6)]), i == 1 ? tint : dark, line: 1.2)
            crest.position = CGPoint(x: CGFloat(i - 1) * 2.4, y: 4.6)
            crest.zRotation = CGFloat(rot)
            head.addChild(crest)
        }
        let eyeL = eye(1.7, GameColors.ink, glow: 0.6)
        eyeL.position = CGPoint(x: -3.1, y: 1.2)
        head.addChild(eyeL)
        let eyeR = eye(1.7, GameColors.ink, glow: 0.6)
        eyeR.position = CGPoint(x: 3.1, y: 1.2)
        head.addChild(eyeR)
        let beak = shape(polygon([CGPoint(x: -2.8, y: -2.2), CGPoint(x: 2.8, y: -2.2), CGPoint(x: 0, y: -7.2)]), goldMid, line: 1.2, stroke: goldDark)
        head.addChild(beak)
        head.addChild(flat(polygon([CGPoint(x: 0.6, y: -2.6), CGPoint(x: 2.2, y: -2.6), CGPoint(x: 0.4, y: -6.0)]), goldLight))

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var talonRot: CGFloat = 0
        var talonLift: CGFloat = 0
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var flap: CGFloat = 0.45 * sin(t * 10) + 0.12
            var targetRot: CGFloat = 0
            var targetLift: CGFloat = 0
            var glow: CGFloat = 0.6
            var lift: CGFloat = sin(t * 3.0) * 1.2
            switch phase {
            case .idle:
                flap = 0.4 * sin(t * 8) + 0.1
            case .move:
                flap = 0.58 * sin(t * 14) + 0.1
                lift = sin(t * 7) * 1.4
            case .windup:
                flap = 1.0
                targetRot = 0.95
                targetLift = 5
                glow = 2.4
                lift = 2.4
            case .attack:
                flap = -0.3
                targetRot = 1.3
                targetLift = -2
                tx = 0.94; ty = 1.1
                lift = -1.5
            case .hurt:
                tx = 1.12; ty = 0.84
                flap = 0.2
            }
            wingL.zRotation = flap
            wingR.zRotation = -flap
            lerp(&talonRot, targetRot, dt, 16)
            lerp(&talonLift, targetLift, dt, 16)
            talons.zRotation = talonRot
            talons.position = CGPoint(x: talonLift * 0.8, y: -11 + talonLift * 0.3)
            body.position.y = lift
            head.position.y = 11.5 + lift
            wingL.position.y = 3 + lift
            wingR.position.y = 3 + lift
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            body.xScale = sx; body.yScale = sy
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Brass Sentinel

    private static func buildBrassSentinel(_ rig: CreatureRig) {
        let brass = EnemyKind.brassSentinel.tint
        let brassLight = shade(brass, 0.22)
        let brassDark = shade(brass, -0.26)

        // Spinning gear on the back.
        let gear = SKNode()
        gear.position = CGPoint(x: -9, y: 3)
        gear.zPosition = -1
        rig.addChild(gear)
        gear.addChild(shape(ellipse(-8, -8, 16, 16), brassDark, line: 1.4))
        for i in 0..<8 {
            let tooth = shape(rect(-1.7, 7, 3.4, 4.2, 0.8), brassDark, line: 1.0)
            tooth.zRotation = CGFloat(i) * .pi / 4
            gear.addChild(tooth)
        }
        gear.addChild(flat(ellipse(-3.2, -3.2, 6.4, 6.4), brassLight))
        gear.addChild(flat(ellipse(-1.2, -1.2, 2.4, 2.4), GameColors.ink))

        // Stubby legs and boots.
        for side in [-1, 1] as [CGFloat] {
            rig.addChild(shape(rect(side * 6.5 - 4, -23, 8, 10, 2.5), ironMid, line: 1.4))
            rig.addChild(shape(rect(side * 6.5 - 5.5, -26.5, 11, 5, 2.2), ironDark, line: 1.3))
        }

        // Riveted brass torso.
        let body = SKNode()
        rig.addChild(body)
        body.addChild(shape(rect(-14, -15, 28, 23, 6), brass, line: 1.9))
        body.addChild(flat(rect(-11, -2, 9.5, 7, 3), brassLight.withAlphaComponent(0.75)))
        body.addChild(flat(rect(6, -13, 6.5, 19, 3), brassDark.withAlphaComponent(0.8)))
        for (x, y) in [(-10.4, 4.2), (8.2, 4.2), (-10.4, -12.0), (8.2, -12.0)] as [(CGFloat, CGFloat)] {
            body.addChild(flat(ellipse(x, y, 2.4, 2.4), GameColors.ink.withAlphaComponent(0.55)))
        }
        // Chest core.
        let core = shape(ellipse(-5, -8, 10, 10), cyanMid, line: 1.2, stroke: cyanDark)
        core.glowWidth = 3
        body.addChild(core)
        body.addChild(flat(ellipse(-2.6, -5.6, 5.2, 5.2), cyanLight))

        // Shoulder pauldrons.
        body.addChild(shape(ellipse(-22, 0, 13, 12), brassDark, line: 1.5))
        body.addChild(shape(ellipse(9, 0, 13, 12), brassDark, line: 1.5))
        body.addChild(flat(ellipse(-19, 7, 6, 3.2), brassLight))
        body.addChild(flat(ellipse(12, 7, 6, 3.2), brassLight))

        // Left piston arm, right hammer arm.
        let armL = SKNode()
        armL.position = CGPoint(x: -21, y: -3)
        rig.addChild(armL)
        armL.addChild(shape(rect(-3, -16, 6, 16, 2.6), brassDark, line: 1.4))
        armL.addChild(shape(rect(-4.8, -23, 9.6, 8.5, 2.6), ironMid, line: 1.4))
        armL.addChild(flat(rect(-3.4, -21.4, 6.8, 2.2, 1.0), ironLight))

        let armR = SKNode()
        armR.position = CGPoint(x: 21, y: -3)
        armR.zPosition = 2
        rig.addChild(armR)
        armR.addChild(shape(rect(-3, -13, 6, 13, 2.6), brass, line: 1.4))
        armR.addChild(shape(rect(-8.5, -26, 17, 13, 3.5), ironMid, line: 1.7))
        armR.addChild(flat(rect(-6, -24, 8, 3.2, 1.4), ironLight))
        armR.addChild(flat(rect(-7.4, -17.4, 14.8, 2.4, 1.0), brassDark))

        // Rounded helmet head with visor and antenna.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 13)
        rig.addChild(head)
        head.addChild(shape(ellipse(-8.5, -6, 17, 14.5), brass, line: 1.7))
        head.addChild(flat(ellipse(-5.4, 3.4, 8.5, 3.0), brassLight.withAlphaComponent(0.8)))
        head.addChild(flat(rect(-6.6, -1.4, 13.2, 4.8, 2.2), GameColors.ink))
        let visor = SKShapeNode(path: rect(-2.6, -0.9, 5.2, 2.6, 1.3))
        visor.fillColor = cyanLight
        visor.strokeColor = .clear
        visor.lineWidth = 0
        visor.glowWidth = 3
        visor.position = CGPoint(x: 0.8, y: 0.2)
        head.addChild(visor)
        head.addChild(strokePath([CGPoint(x: 2, y: 8), CGPoint(x: 4.5, y: 12.5)], width: 1.3, color: ironDark))
        head.addChild(shape(ellipse(2.4, 11.0, 4.4, 4.4), goldMid, line: 1.1))

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var hammerRot: CGFloat = -0.1
        var hammerLift: CGFloat = 0
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var targetRot: CGFloat = -0.1 + sin(t * 2.0) * 0.04
            var targetLift: CGFloat = sin(t * 2.0) * 0.6
            var glow: CGFloat = 3.0
            var bob = sin(t * 2.6) * 0.5
            var step: CGFloat = 0
            switch phase {
            case .idle:
                bob = sin(t * 2.6) * 0.5
            case .move:
                bob = abs(sin(t * 7)) * 1.4
                step = sin(t * 7) * 2
                targetRot = -0.1 - step * 0.18
            case .windup:
                targetRot = -2.35
                targetLift = 4
                glow = 6.0
                bob = 1.4
            case .attack:
                targetRot = 0.55
                targetLift = -2
                glow = 4.4
                ty = 0.94; tx = 1.05
            case .hurt:
                tx = 0.9; ty = 0.9
                targetRot = 0.2
                glow = 1.2
            }
            gear.zRotation = t * 1.8
            lerp(&hammerRot, targetRot, dt, 16)
            lerp(&hammerLift, targetLift, dt, 16)
            armR.zRotation = hammerRot
            armR.position.y = -3 + hammerLift
            armL.zRotation = 0.08 + step * 0.06
            core.setScale(1 + sin(t * 4) * 0.08)
            visor.glowWidth = glow
            body.position.y = bob
            head.position.y = 13 + bob
            armL.position.y = -3 + bob
            armR.position.y = -3 + hammerLift + bob * 0.4
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            body.xScale = sx; body.yScale = sy
            gear.xScale = sx * 0.96
            gear.yScale = sy * 0.96
        }
    }

    // MARK: - Tempest Elemental

    private static func buildTempestElemental(_ rig: CreatureRig) {
        let tint = EnemyKind.tempestElemental.tint
        let light = shade(tint, 0.3)
        let dark = shade(tint, -0.24)
        let spark = UIColor(red: 1.0, green: 0.94, blue: 0.58, alpha: 1)

        // Funnel swirl.
        let funnel = SKNode()
        funnel.position = CGPoint(x: 0, y: -13)
        funnel.zPosition = -1
        rig.addChild(funnel)
        funnel.addChild(strokePath([CGPoint(x: -11, y: -2), CGPoint(x: -5, y: -6.5), CGPoint(x: 4, y: -8.5), CGPoint(x: 9, y: -13)], width: 1.8, color: dark))
        funnel.addChild(strokePath([CGPoint(x: 10, y: -1), CGPoint(x: 4, y: -5.5), CGPoint(x: -3, y: -7.5), CGPoint(x: -8, y: -12)], width: 1.6, color: light.withAlphaComponent(0.85)))

        // Crackling arc bolts around the cloud.
        let arcRoot = SKNode()
        arcRoot.zPosition = 3
        rig.addChild(arcRoot)
        var arcs: [SKShapeNode] = []
        for i in 0..<3 {
            let angle = CGFloat(i) * (2 * .pi / 3) + 0.5
            let bolt = strokePath([CGPoint(x: 0, y: 0), CGPoint(x: 3.2, y: 3.2), CGPoint(x: 1.6, y: 5.6), CGPoint(x: 4.2, y: 9.4)], width: 1.9, color: spark)
            bolt.glowWidth = 2.4
            let pivot = SKNode()
            pivot.zRotation = angle
            pivot.position = CGPoint(x: cos(angle) * 17, y: sin(angle) * 17)
            pivot.addChild(bolt)
            arcRoot.addChild(pivot)
            arcs.append(bolt)
        }

        // Storm cloud body.
        let cloud = SKNode()
        rig.addChild(cloud)
        cloud.addChild(shape(ellipse(-16, -9, 18, 15), dark, line: 1.5))
        cloud.addChild(shape(ellipse(1, -8, 16, 14), dark, line: 1.5))
        cloud.addChild(shape(ellipse(-10, -4, 19, 17), tint, line: 1.5))
        cloud.addChild(shape(ellipse(-3, 1, 15, 12.5), light, line: 1.4))
        cloud.addChild(flat(ellipse(-7, 7.4, 9.5, 4.2), .white.withAlphaComponent(0.75)))
        cloud.addChild(flat(ellipse(-13.6, -0.6, 7.2, 3.4), light.withAlphaComponent(0.5)))
        // Angry eyes and brows.
        cloud.addChild(strokePath([CGPoint(x: -7.6, y: 4.6), CGPoint(x: -2.2, y: 2.2)], width: 1.6, color: dark))
        cloud.addChild(strokePath([CGPoint(x: 7.6, y: 4.6), CGPoint(x: 2.2, y: 2.2)], width: 1.6, color: dark))
        let eyeL = eye(1.9, spark, glow: 3.0)
        eyeL.position = CGPoint(x: -4.4, y: 0.2)
        cloud.addChild(eyeL)
        let eyeR = eye(1.9, spark, glow: 3.0)
        eyeR.position = CGPoint(x: 4.4, y: 0.2)
        cloud.addChild(eyeR)

        // Glowing storm heart.
        let core = shape(ellipse(-5.5, -12, 11, 11), spark, line: 1.2, stroke: lavaDark)
        core.glowWidth = 3.5
        core.position = CGPoint(x: 0, y: -1)
        rig.addChild(core)
        let coreInner = flat(ellipse(-2.4, -2.4, 4.8, 4.8), .white)
        coreInner.position = CGPoint(x: 0, y: -1)
        rig.addChild(coreInner)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var arcScale: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var targetArc: CGFloat = 1 + sin(t * 3.0) * 0.06
            var glow: CGFloat = 3.0
            var flicker: CGFloat = 0.7 + sin(t * 11) * 0.3
            var coreScale: CGFloat = 1 + sin(t * 5) * 0.12
            var tilt: CGFloat = 0
            switch phase {
            case .idle:
                tilt = sin(t * 1.8) * 0.04
            case .move:
                tilt = sin(t * 6) * 0.07
                coreScale = 1 + sin(t * 8) * 0.14
            case .windup:
                targetArc = 1.32
                glow = 6.0
                flicker = 1.0
                coreScale = 1.34
                tx = 1.07; ty = 1.07
            case .attack:
                targetArc = 1.48
                glow = 4.2
                flicker = 1.0
                coreScale = 1.22
                tx = 1.14; ty = 0.9
            case .hurt:
                tx = 0.86; ty = 0.86
                flicker = 0.35
                coreScale = 0.8
            }
            cloud.position.y = sin(t * 2.8) * 1.5
            cloud.zRotation = tilt
            arcRoot.position.y = cloud.position.y
            arcRoot.zRotation = t * 1.5
            lerp(&arcScale, targetArc, dt, 14)
            arcRoot.xScale = arcScale; arcRoot.yScale = arcScale
            for arc in arcs { arc.alpha = flicker }
            core.position.y = cloud.position.y - 1
            coreInner.position.y = cloud.position.y - 1
            core.xScale = coreScale; core.yScale = coreScale
            coreInner.xScale = coreScale; coreInner.yScale = coreScale
            core.glowWidth = glow + 1.0
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            cloud.xScale = sx; cloud.yScale = sy
            funnel.xScale = sx
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
        }
    }

    // MARK: - Sky-Knight Captain (elite)

    private static func buildSkyKnight(_ rig: CreatureRig) {
        let cloth = UIColor(red: 0.16, green: 0.30, blue: 0.62, alpha: 1)
        let clothLight = shade(cloth, 0.22)
        let clothDark = shade(cloth, -0.22)
        let plume = UIColor(red: 0.76, green: 0.20, blue: 0.24, alpha: 1)

        // Blue cape behind the armour.
        let cape = SKNode()
        cape.position = CGPoint(x: -6, y: 9)
        cape.zPosition = -2
        rig.addChild(cape)
        cape.addChild(shape(polygon([CGPoint(x: 2, y: 3), CGPoint(x: -11, y: 4), CGPoint(x: -18, y: -8), CGPoint(x: -20, y: -20), CGPoint(x: -13, y: -16), CGPoint(x: -9, y: -21), CGPoint(x: -5, y: -13), CGPoint(x: -1, y: -15), CGPoint(x: 3, y: -6)]), clothDark, line: 1.5))
        cape.addChild(flat(polygon([CGPoint(x: -1, y: 1), CGPoint(x: -10, y: 1.6), CGPoint(x: -16, y: -9), CGPoint(x: -17, y: -16), CGPoint(x: -10, y: -9)]), cloth.withAlphaComponent(0.85)))
        cape.addChild(flat(polygon([CGPoint(x: -10, y: 1), CGPoint(x: -13, y: -8), CGPoint(x: -16, y: -14), CGPoint(x: -9, y: -9)]), clothLight.withAlphaComponent(0.5)))

        // Metal wing blades on the back.
        let wings = SKNode()
        wings.position = CGPoint(x: 0, y: 9)
        wings.zPosition = -1
        rig.addChild(wings)
        for side in [-1, 1] as [CGFloat] {
            for i in 0..<3 {
                let blade = shape(polygon([CGPoint(x: 0, y: 0), CGPoint(x: side * 7, y: 1.6), CGPoint(x: side * 19, y: 11 - CGFloat(i) * 5.6), CGPoint(x: side * 8, y: 3.4 - CGFloat(i) * 2.6)]), i == 1 ? ironLight : ironMid, line: 1.2, stroke: ironDark)
                blade.position = CGPoint(x: side * 3, y: 2 - CGFloat(i) * 1.4)
                wings.addChild(blade)
            }
        }

        // Armoured legs.
        for side in [-1, 1] as [CGFloat] {
            let leg = SKNode()
            leg.position = CGPoint(x: side * 5, y: -12)
            leg.addChild(shape(rect(-3.2, -12, 6.4, 12, 2.4), ironDark, line: 1.4))
            leg.addChild(shape(rect(-3.6, -14.5, 7.6, 4.4, 2.0), ironMid, line: 1.2))
            leg.addChild(shape(ellipse(-3.0, -1.4, 6.4, 5.6), goldMid, line: 1.1))
            rig.addChild(leg)
        }

        // Cuirass with gold trim.
        let body = SKNode()
        rig.addChild(body)
        body.addChild(shape(rect(-11.5, -12, 23, 24, 7), ironMid, line: 1.9))
        body.addChild(flat(rect(-8.5, -7, 7.5, 13, 3), ironLight.withAlphaComponent(0.7)))
        body.addChild(flat(rect(5, -10, 5.5, 19, 2.6), ironDark.withAlphaComponent(0.8)))
        body.addChild(strokePath([CGPoint(x: -7, y: 4), CGPoint(x: 0, y: -1), CGPoint(x: 7, y: 4)], width: 2.0, color: goldMid))
        body.addChild(strokePath([CGPoint(x: -7, y: -2), CGPoint(x: 0, y: -7), CGPoint(x: 7, y: -2)], width: 1.8, color: goldDark))
        body.addChild(shape(rect(-12.5, -7, 25, 4.2, 1.6), cloth, line: 1.2))
        // Pauldrons with gold rims.
        body.addChild(shape(ellipse(-20, -1, 14, 13), ironDark, line: 1.6))
        body.addChild(shape(ellipse(6, -1, 14, 13), ironDark, line: 1.6))
        body.addChild(flat(ellipse(-17.6, 6.4, 7.6, 3.4), ironLight))
        body.addChild(flat(ellipse(8.4, 6.4, 7.6, 3.4), ironLight))
        body.addChild(strokePath([CGPoint(x: -19.4, y: 1), CGPoint(x: -13, y: 2.6)], width: 1.8, color: goldMid))
        body.addChild(strokePath([CGPoint(x: 19.4, y: 1), CGPoint(x: 13, y: 2.6)], width: 1.8, color: goldMid))

        // Kite shield arm.
        let shieldArm = SKNode()
        shieldArm.position = CGPoint(x: -19, y: -4)
        rig.addChild(shieldArm)
        shieldArm.addChild(shape(rect(-2.8, -9, 5.6, 10, 2.2), ironDark, line: 1.3))
        let shield = shape(polygon([CGPoint(x: -11, y: 8), CGPoint(x: 4, y: 8), CGPoint(x: 4, y: -4), CGPoint(x: -3.5, y: -14), CGPoint(x: -11, y: -4)]), ironMid, line: 1.8, stroke: ironDark)
        shield.position = CGPoint(x: -1, y: -3)
        shieldArm.addChild(shield)
        let trim = shape(polygon([CGPoint(x: -8.4, y: 5.6), CGPoint(x: 1.4, y: 5.6), CGPoint(x: 1.4, y: -2.8), CGPoint(x: -3.5, y: -10), CGPoint(x: -8.4, y: -2.8)]), .clear, line: 1.6, stroke: goldMid)
        trim.position = shield.position
        shieldArm.addChild(trim)
        let chevron = shape(polygon([CGPoint(x: -7, y: 2.6), CGPoint(x: -3.5, y: -0.8), CGPoint(x: 0.2, y: 2.6), CGPoint(x: 0.2, y: 0), CGPoint(x: -3.5, y: -3.6), CGPoint(x: -7, y: 0)]), goldMid, line: 1.0)
        chevron.position = shield.position
        shieldArm.addChild(chevron)
        shieldArm.addChild(flat(ellipse(-9.4, 4.4, 3.6, 7.4), ironLight.withAlphaComponent(0.6)))

        // Lance arm.
        let lanceArm = SKNode()
        lanceArm.position = CGPoint(x: 19, y: -4)
        lanceArm.zPosition = 2
        rig.addChild(lanceArm)
        lanceArm.addChild(shape(rect(-2.8, -10, 5.6, 11, 2.2), ironDark, line: 1.3))
        lanceArm.addChild(shape(rect(-1.7, -6, 3.4, 40, 1.4), woodMid, line: 1.3))
        lanceArm.addChild(shape(rect(-1.1, -4, 1.2, 34, 0.6), goldLight.withAlphaComponent(0.75)))
        let tip = shape(polygon([CGPoint(x: -3.4, y: 33), CGPoint(x: 3.4, y: 33), CGPoint(x: 0, y: 46)]), ironLight, line: 1.4, stroke: ironDark)
        lanceArm.addChild(tip)
        let guardBar = shape(rect(-5.2, 30, 10.4, 2.6, 1.2), goldMid, line: 1.1)
        lanceArm.addChild(guardBar)
        let pennant = shape(polygon([CGPoint(x: 1.6, y: 29), CGPoint(x: 1.6, y: 20), CGPoint(x: 10.5, y: 24.5)]), cloth, line: 1.2)
        lanceArm.addChild(pennant)

        // Helm with glowing visor and plumed crest.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 15.5)
        rig.addChild(head)
        head.addChild(shape(ellipse(-7.8, -6.4, 15.6, 15), ironMid, line: 1.8))
        head.addChild(flat(ellipse(-5.4, 3.0, 8.6, 3.4), ironLight.withAlphaComponent(0.8)))
        head.addChild(flat(rect(-6.4, -2.2, 12.8, 4.6, 2.2), GameColors.ink))
        let visor = SKShapeNode(path: rect(-3.4, -0.9, 6.8, 2.2, 1.1))
        visor.fillColor = cyanLight
        visor.strokeColor = .clear
        visor.lineWidth = 0
        visor.glowWidth = 3
        visor.position = CGPoint(x: 0.6, y: 0.1)
        head.addChild(visor)
        let fin = shape(polygon([CGPoint(x: -1.6, y: 6.4), CGPoint(x: 2.2, y: 6.4), CGPoint(x: 1.0, y: 15.5), CGPoint(x: -0.6, y: 15.5)]), goldMid, line: 1.3)
        head.addChild(fin)
        let plumeNode = shape(polygon([CGPoint(x: -1.6, y: 11), CGPoint(x: -2.2, y: 2), CGPoint(x: -13, y: -6), CGPoint(x: -10, y: 3), CGPoint(x: -15, y: 0), CGPoint(x: -8, y: 9)]), plume, line: 1.3)
        head.addChild(plumeNode)
        head.addChild(flat(polygon([CGPoint(x: -3, y: 8.6), CGPoint(x: -10, y: 1.6), CGPoint(x: -8, y: 6.4)]), shade(plume, 0.22).withAlphaComponent(0.8)))

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var armX: CGFloat = 0
        var armRot: CGFloat = 0.08
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var targetX: CGFloat = 0
            var targetRot: CGFloat = 0.08 + sin(t * 2.0) * 0.03
            var glow: CGFloat = 3.0
            var bob = sin(t * 2.4) * 0.5
            switch phase {
            case .idle:
                bob = sin(t * 2.4) * 0.5
            case .move:
                bob = abs(sin(t * 7)) * 1.3
                targetRot = 0.08 + sin(t * 7) * 0.08
            case .windup:
                targetX = -3.5
                targetRot = -0.32
                glow = 6.0
                bob = 1.0
                ty = 1.04
            case .attack:
                targetX = 6.5
                targetRot = 0.42
                glow = 4.4
                tx = 1.06; ty = 0.95
            case .hurt:
                tx = 0.9; ty = 0.9
                targetX = -2
                glow = 1.2
            }
            cape.zRotation = sin(t * 2.2) * 0.06 + (phase == .attack ? 0.16 : (phase == .windup ? -0.1 : 0))
            cape.xScale = 1 + sin(t * 2.2 + 0.6) * 0.04
            wings.zRotation = sin(t * 2.6) * 0.03
            plumeNode.zRotation = sin(t * 3.0) * 0.07
            lerp(&armX, targetX, dt, 18)
            lerp(&armRot, targetRot, dt, 18)
            lanceArm.position = CGPoint(x: 19 + armX, y: -4 + bob)
            lanceArm.zRotation = armRot
            shieldArm.zRotation = sin(t * 2.4) * 0.04
            body.position.y = bob
            head.position.y = 15.5 + bob
            shieldArm.position.y = -4 + bob
            visor.glowWidth = glow
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            body.xScale = sx; body.yScale = sy
            head.xScale = sx; head.yScale = sy
        }
    }

    // MARK: - Void Leech

    private static func buildVoidLeech(_ rig: CreatureRig) {
        let tint = EnemyKind.voidLeech.tint
        let light = shade(tint, 0.24)
        let dark = shade(tint, -0.24)
        let deep = shade(tint, -0.42)
        let magenta = UIColor(red: 0.95, green: 0.38, blue: 0.74, alpha: 1)

        // Tiny cilia legs.
        for i in 0..<5 {
            let x: CGFloat = -16 + CGFloat(i) * 6.4
            let leg = shape(rect(x - 1.1, -13, 2.2, 5, 1.1), deep, line: 1.0)
            leg.zRotation = CGFloat(i % 2 == 0 ? -0.22 : 0.22)
            rig.addChild(leg)
        }

        // Ringed, segmented slug body.
        var segments: [SKNode] = []
        let body = SKNode()
        rig.addChild(body)
        for (i, x) in [-19.0, -13.0, -6.0, 1.0].enumerated() {
            let seg = SKNode()
            seg.position = CGPoint(x: x, y: -6 + CGFloat(i) * 1.0)
            let fill = i == 0 ? deep : (i == 1 ? dark : (i == 2 ? tint : light))
            seg.addChild(shape(ellipse(-7, -8, 15, 15), fill, line: 1.5))
            seg.addChild(flat(ellipse(-4, -6.4, 9, 4.4), shade(fill, 0.2).withAlphaComponent(0.7)))
            seg.addChild(strokePath([CGPoint(x: -5.4, y: -3), CGPoint(x: 0, y: 1.4), CGPoint(x: 5.4, y: -3)], width: 1.1, color: deep.withAlphaComponent(0.8)))
            body.addChild(seg)
            segments.append(seg)
        }
        // Pale belly strip.
        body.addChild(flat(ellipse(-14, -12.4, 24, 4.2), light.withAlphaComponent(0.55)))
        // Glowing back spots.
        for (x, y) in [(-14.0, 1.6), (-6.4, 3.4), (1.6, 4.0)] as [(CGFloat, CGFloat)] {
            let spot = SKShapeNode(path: ellipse(x, y, 3.2, 3.2))
            spot.fillColor = magenta
            spot.strokeColor = .clear
            spot.lineWidth = 0
            spot.glowWidth = 2.2
            body.addChild(spot)
        }

        // Raised head with a ringed maw.
        let head = SKNode()
        head.position = CGPoint(x: 9, y: 0)
        head.zPosition = 2
        rig.addChild(head)
        head.addChild(shape(ellipse(-7.5, -7.5, 15, 15), tint, line: 1.6))
        head.addChild(flat(ellipse(-5.2, 2.0, 7, 3.2), light.withAlphaComponent(0.8)))
        let mawRoot = SKNode()
        mawRoot.position = CGPoint(x: 2.6, y: 0)
        head.addChild(mawRoot)
        mawRoot.addChild(flat(ellipse(-4.6, -4.6, 9.2, 9.2), deep))
        mawRoot.addChild(shape(ellipse(-2.6, -2.6, 5.2, 5.2), GameColors.ink, line: 1.0))
        for i in 0..<8 {
            let angle = CGFloat(i) * (.pi / 4)
            let tooth = shape(polygon([CGPoint(x: -1.0, y: 0.4), CGPoint(x: 1.0, y: 0.4), CGPoint(x: 0, y: -3.2)]), boneLight, line: 0.7)
            tooth.position = CGPoint(x: cos(angle) * 3.6, y: sin(angle) * 3.6)
            tooth.zRotation = angle - .pi / 2
            mawRoot.addChild(tooth)
        }
        let maw = flat(ellipse(-1.6, -1.6, 3.2, 3.2), magenta)
        maw.glowWidth = 2.4
        mawRoot.addChild(maw)

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var headX: CGFloat = 9
        var headY: CGFloat = 0
        var mawScale: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var targetX: CGFloat = 9 + sin(t * 2.4) * 0.6
            var targetY: CGFloat = -0.5 + sin(t * 2.4 + 0.6) * 0.8
            var targetMaw: CGFloat = 0.9 + sin(t * 3.0) * 0.08
            var waveAmp: CGFloat = 0.06
            var waveSpeed: CGFloat = 2.6
            switch phase {
            case .idle:
                waveAmp = 0.06; waveSpeed = 2.6
            case .move:
                waveAmp = 0.16; waveSpeed = 5.2
                targetY = 0.5
            case .windup:
                targetX = 7.5
                targetY = 6
                targetMaw = 1.42
                waveAmp = 0.1; waveSpeed = 12
                ty = 1.08
            case .attack:
                targetX = 15.5
                targetY = -1.5
                targetMaw = 0.72
                tx = 1.1; ty = 0.94
                waveAmp = 0.03; waveSpeed = 12
            case .hurt:
                tx = 1.12; ty = 0.84
                targetMaw = 0.8
            }
            for (i, seg) in segments.enumerated() {
                let wave = sin(t * waveSpeed - CGFloat(i) * 0.8)
                seg.position.y = -6 + CGFloat(i) * 1.0 + wave * (waveAmp * 10)
                seg.yScale = 1 + wave * waveAmp
                seg.xScale = 1 - wave * waveAmp * 0.5
            }
            for (i, node) in rig.children.enumerated() where node.position.y < -9 && node.children.count == 0 {
                node.zRotation = CGFloat(i % 2 == 0 ? -0.22 : 0.22) + sin(t * waveSpeed + CGFloat(i) * 0.9) * (waveAmp * 2.5)
            }
            lerp(&headX, targetX, dt, 18)
            lerp(&headY, targetY, dt, 18)
            lerp(&mawScale, targetMaw, dt, 18)
            head.position = CGPoint(x: headX, y: headY)
            mawRoot.xScale = mawScale
            mawRoot.yScale = mawScale
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            body.xScale = sx; body.yScale = sy
            head.xScale = sx; head.yScale = sy
        }
    }

    // MARK: - Mirror Shadow

    private static func buildShadowMirror(_ rig: CreatureRig) {
        let tint = EnemyKind.shadowMirror.tint
        let light = shade(tint, 0.26)
        let dark = shade(tint, -0.26)
        let deep = shade(tint, -0.42)
        let magenta = UIColor(red: 0.95, green: 0.34, blue: 0.72, alpha: 1)

        // Orbiting mirror shards.
        let orbit = SKNode()
        orbit.zPosition = 3
        rig.addChild(orbit)
        var shards: [SKNode] = []
        for i in 0..<2 {
            let shard = SKNode()
            let angle = CGFloat(i) * .pi
            shard.position = CGPoint(x: cos(angle) * 18, y: sin(angle) * 10 + 3)
            shard.addChild(shape(polygon([CGPoint(x: 0, y: 4.6), CGPoint(x: 2.8, y: 0), CGPoint(x: 0, y: -4.6), CGPoint(x: -2.8, y: 0)]), cyanLight.withAlphaComponent(0.9), line: 1.1, stroke: cyanDark))
            shard.zRotation = angle + .pi / 2
            orbit.addChild(shard)
            shards.append(shard)
        }

        // Tattered cloak with a jagged hem.
        let cloak = SKNode()
        rig.addChild(cloak)
        let cloakPath = CGMutablePath()
        cloakPath.move(to: CGPoint(x: 0, y: 16))
        cloakPath.addCurve(to: CGPoint(x: 11, y: 2), control1: CGPoint(x: 7, y: 13), control2: CGPoint(x: 10.5, y: 8))
        cloakPath.addQuadCurve(to: CGPoint(x: 12, y: -11), control: CGPoint(x: 14, y: -5))
        cloakPath.addLine(to: CGPoint(x: 8, y: -17))
        cloakPath.addLine(to: CGPoint(x: 5.5, y: -10))
        cloakPath.addLine(to: CGPoint(x: 2.5, y: -19))
        cloakPath.addLine(to: CGPoint(x: -0.5, y: -11))
        cloakPath.addLine(to: CGPoint(x: -4, y: -18))
        cloakPath.addLine(to: CGPoint(x: -6.5, y: -10))
        cloakPath.addLine(to: CGPoint(x: -10.5, y: -16))
        cloakPath.addQuadCurve(to: CGPoint(x: -12, y: -2), control: CGPoint(x: -13, y: -10))
        cloakPath.addCurve(to: CGPoint(x: 0, y: 16), control1: CGPoint(x: -11, y: 7), control2: CGPoint(x: -7, y: 13))
        cloakPath.closeSubpath()
        cloak.addChild(shape(cloakPath, dark, line: 1.6))
        cloak.addChild(flat(polygon([CGPoint(x: -8, y: 2), CGPoint(x: -5, y: -9), CGPoint(x: -3, y: -14), CGPoint(x: -2, y: -3)]), tint.withAlphaComponent(0.85)))
        cloak.addChild(strokePath([CGPoint(x: 6.5, y: 4), CGPoint(x: 8.6, y: -6), CGPoint(x: 7, y: -12)], width: 1.3, color: light.withAlphaComponent(0.65)))

        // Faceted glass mask with one glowing eye.
        cloak.addChild(shape(ellipse(-7, -2.6, 14, 11.5), GameColors.ink, line: 1.3))
        let mask = shape(polygon([CGPoint(x: -6.6, y: 2.4), CGPoint(x: 0, y: 6.6), CGPoint(x: 6.6, y: 2.4), CGPoint(x: 5.0, y: -4.4), CGPoint(x: 0, y: -6.6), CGPoint(x: -5.0, y: -4.4)]), cyanLight.withAlphaComponent(0.88), line: 1.3, stroke: cyanDark)
        mask.position = CGPoint(x: 0, y: 0.6)
        cloak.addChild(mask)
        let facet = flat(polygon([CGPoint(x: 0, y: 6.6), CGPoint(x: 6.6, y: 2.4), CGPoint(x: 0, y: 1.0)]), cyanMid.withAlphaComponent(0.75))
        facet.position = mask.position
        cloak.addChild(facet)
        let crack = strokePath([CGPoint(x: -3.4, y: 4.6), CGPoint(x: -1.6, y: 1.6), CGPoint(x: -3.0, y: -1.2), CGPoint(x: -1.4, y: -3.6)], width: 0.9, color: cyanDark)
        crack.position = mask.position
        cloak.addChild(crack)
        let maskEye = SKShapeNode(path: ellipse(0.4, 0.0, 4.0, 2.6))
        maskEye.fillColor = magenta
        maskEye.strokeColor = .clear
        maskEye.lineWidth = 0
        maskEye.glowWidth = 3.2
        maskEye.position = mask.position
        cloak.addChild(maskEye)

        // Mirrored Pick-Blade.
        let bladeArm = SKNode()
        bladeArm.position = CGPoint(x: 11, y: -1)
        bladeArm.zPosition = 2
        rig.addChild(bladeArm)
        bladeArm.addChild(shape(rect(-1.8, -9, 3.6, 11, 1.6), deep, line: 1.2))
        let blade = shape(polygon([CGPoint(x: 0, y: 2), CGPoint(x: 3.6, y: 5), CGPoint(x: 3.2, y: 17), CGPoint(x: 0, y: 21.5), CGPoint(x: -3.2, y: 17), CGPoint(x: -3.6, y: 5)]), cyanLight, line: 1.4, stroke: cyanDark)
        bladeArm.addChild(blade)
        bladeArm.addChild(strokePath([CGPoint(x: 0, y: 4.2), CGPoint(x: 0, y: 19.6)], width: 1.0, color: UIColor.white.withAlphaComponent(0.85)))
        bladeArm.addChild(shape(rect(-5.2, 1.2, 10.4, 2.4, 1.0), dark, line: 1.1))
        blade.zRotation = -0.18
        bladeArm.childNode(withName: "guard")?.zRotation = -0.18

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var armRot: CGFloat = -0.2
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var targetArm: CGFloat = -0.2 + sin(t * 2.2) * 0.05
            var glow: CGFloat = 3.2
            var alpha: CGFloat = 1
            var orbitScale: CGFloat = 1
            var tilt: CGFloat = 0
            switch phase {
            case .idle:
                orbitScale = 1 + sin(t * 2.4) * 0.05
            case .move:
                tilt = 0.08
                orbitScale = 1.04
            case .windup:
                targetArm = -1.65
                glow = 6.0
                orbitScale = 1.22
                ty = 1.05
            case .attack:
                targetArm = 0.95
                glow = 4.6
                orbitScale = 1.4
                tx = 1.08; ty = 0.94
                tilt = 0.16
            case .hurt:
                alpha = 0.6
                orbitScale = 1.5
                tx = 0.9; ty = 0.9
                glow = 1.2
            }
            lerp(&armRot, targetArm, dt, 20)
            bladeArm.zRotation = armRot
            orbit.zRotation = -t * 1.8
            orbit.xScale = orbitScale; orbit.yScale = orbitScale
            for (i, shard) in shards.enumerated() {
                shard.alpha = 0.75 + sin(t * 3.4 + CGFloat(i) * 2.4) * 0.22
            }
            cloak.zRotation = tilt + sin(t * 2.0) * 0.03
            cloak.xScale = 1 + sin(t * 2.6) * 0.03
            maskEye.glowWidth = glow
            lerp(&sx, tx, dt, 18)
            lerp(&sy, ty, dt, 18)
            cloak.xScale *= sx
            cloak.yScale = sy
            bladeArm.xScale = sx
            bladeArm.yScale = sy
            rig.alpha = alpha
        }
    }

    // MARK: - Void Sentinel

    private static func buildVoidSentinel(_ rig: CreatureRig) {
        let base = UIColor(red: 0.23, green: 0.19, blue: 0.43, alpha: 1)
        let light = shade(base, 0.22)
        let dark = shade(base, -0.2)
        let rune = UIColor(red: 0.72, green: 0.52, blue: 1.0, alpha: 1)

        // Wispy tail strips.
        var tails: [SKShapeNode] = []
        for (i, x) in [-7.0, 0.0, 7.0].enumerated() {
            let strip = shape(polygon([CGPoint(x: -3.4, y: 0), CGPoint(x: 3.4, y: 0), CGPoint(x: 1.2, y: -9 - CGFloat(i % 2) * 4), CGPoint(x: 0, y: -14 - CGFloat(i % 2) * 4), CGPoint(x: -1.4, y: -8)]), i == 1 ? dark : base, line: 1.2)
            strip.position = CGPoint(x: CGFloat(x), y: -11)
            rig.addChild(strip)
            tails.append(strip)
        }

        // Shield-shaped torso with glowing runes.
        let body = SKNode()
        rig.addChild(body)
        let torsoPath = polygon([CGPoint(x: -15, y: 9), CGPoint(x: -17, y: -3), CGPoint(x: -10, y: -13), CGPoint(x: 0, y: -17), CGPoint(x: 10, y: -13), CGPoint(x: 17, y: -3), CGPoint(x: 15, y: 9), CGPoint(x: 0, y: 13)])
        body.addChild(shape(torsoPath, base, line: 1.9))
        body.addChild(flat(polygon([CGPoint(x: -12, y: 6), CGPoint(x: -13.4, y: -2.6), CGPoint(x: -8, y: -10.6), CGPoint(x: -2, y: -12.6), CGPoint(x: -5, y: 4)]), light.withAlphaComponent(0.4)))
        body.addChild(flat(polygon([CGPoint(x: 12, y: 5), CGPoint(x: 13.4, y: -2.6), CGPoint(x: 8, y: -10.6), CGPoint(x: 3, y: -12.6), CGPoint(x: 6, y: 4)]), dark.withAlphaComponent(0.7)))
        let runeV = strokePath([CGPoint(x: 0, y: 8), CGPoint(x: 0, y: -10)], width: 2.0, color: rune)
        runeV.glowWidth = 2.2
        body.addChild(runeV)
        let runeH1 = strokePath([CGPoint(x: -7, y: 2.6), CGPoint(x: 7, y: 2.6)], width: 1.8, color: rune)
        runeH1.glowWidth = 2.0
        body.addChild(runeH1)
        let runeH2 = strokePath([CGPoint(x: -4.6, y: -5.4), CGPoint(x: 4.6, y: -5.4)], width: 1.6, color: rune)
        runeH2.glowWidth = 2.0
        body.addChild(runeH2)

        // Floating gauntlets.
        func makeGauntlet() -> SKNode {
            let fist = SKNode()
            fist.addChild(shape(rect(-5.4, -6.4, 10.8, 12.8, 3.6), light, line: 1.6))
            fist.addChild(flat(rect(-3.6, 1.4, 7.2, 3.0, 1.2), shade(base, 0.32)))
            let gem = SKShapeNode(path: ellipse(-2.0, -3.6, 4.0, 4.0))
            gem.fillColor = rune
            gem.strokeColor = .clear
            gem.lineWidth = 0
            gem.glowWidth = 2.4
            fist.addChild(gem)
            for x in [-3.2, 0.0, 3.2] as [CGFloat] {
                fist.addChild(flat(rect(x - 1.0, -8.4, 2.0, 3.0, 0.9), base))
            }
            rig.addChild(fist)
            return fist
        }
        let fistL = makeGauntlet()
        let fistR = makeGauntlet()

        // Horned helm with a single violet visor slit.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 14)
        head.zPosition = 2
        rig.addChild(head)
        let helm = shape(polygon([CGPoint(x: -8, y: -2), CGPoint(x: -9, y: 5), CGPoint(x: -13.5, y: 12), CGPoint(x: -5, y: 8), CGPoint(x: -3.6, y: 2.4), CGPoint(x: 3.6, y: 2.4), CGPoint(x: 5, y: 8), CGPoint(x: 13.5, y: 12), CGPoint(x: 9, y: 5), CGPoint(x: 8, y: -2), CGPoint(x: 4, y: -6), CGPoint(x: -4, y: -6)]), light, line: 1.7)
        head.addChild(helm)
        head.addChild(flat(polygon([CGPoint(x: -6, y: 4.6), CGPoint(x: -1.4, y: 1.8), CGPoint(x: -2.2, y: -2.6), CGPoint(x: -6, y: -1)]), dark.withAlphaComponent(0.7)))
        head.addChild(flat(rect(-5.6, -2.6, 11.2, 5.2, 2.4), GameColors.ink))
        let visor = SKShapeNode(path: rect(-3.4, -0.8, 6.8, 2.4, 1.2))
        visor.fillColor = rune
        visor.strokeColor = .clear
        visor.lineWidth = 0
        visor.glowWidth = 3.2
        head.addChild(visor)

        // Void flame crest.
        let flame = shape(polygon([CGPoint(x: -6, y: 4), CGPoint(x: -4, y: 11), CGPoint(x: -1.4, y: 7.4), CGPoint(x: 0.6, y: 15), CGPoint(x: 3, y: 7.4), CGPoint(x: 5.6, y: 10.6), CGPoint(x: 6, y: 4), CGPoint(x: 0, y: 2.4)]), rune, line: 1.3)
        flame.glowWidth = 2.6
        flame.position = CGPoint(x: 0, y: 6)
        head.addChild(flame)
        let flameCore = flat(polygon([CGPoint(x: -2.4, y: 2.4), CGPoint(x: 0, y: 8.6), CGPoint(x: 2.4, y: 2.4)]), UIColor(red: 0.96, green: 0.82, blue: 1.0, alpha: 1))
        head.addChild(flameCore)
        flameCore.position = flame.position

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var bob: CGFloat = 0
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var glow: CGFloat = 3.2
            var runeGlow: CGFloat = 2.2
            var hover: CGFloat = sin(t * 2.6) * 1.4
            var fistSpread: CGFloat = 1
            var fistPush: CGFloat = 0
            switch phase {
            case .idle:
                hover = sin(t * 2.6) * 1.4
            case .move:
                hover = sin(t * 6) * 1.6
                fistSpread = 1.08
            case .windup:
                hover = 2.2
                glow = 6.0
                runeGlow = 5.0
                fistSpread = 1.18
                fistPush = 3
                ty = 1.05
            case .attack:
                hover = -1.4
                glow = 4.4
                runeGlow = 4.0
                fistPush = -15
                tx = 1.05; ty = 0.95
            case .hurt:
                tx = 0.9; ty = 0.9
                glow = 1.2
                runeGlow = 0.8
                fistSpread = 0.8
            }
            lerp(&bob, hover + (phase == .attack ? fistPush * 0.2 : 0), dt, 14)
            body.position.y = bob
            head.position.y = 14 + bob
            let orbit = sin(t * 3.0) * 1.6
            fistL.position = CGPoint(x: -21 * fistSpread - (phase == .attack ? -6 : 0), y: 1 + bob * 0.6 + orbit)
            fistR.position = CGPoint(x: 21 * fistSpread + fistPush, y: 1 + bob * 0.6 - orbit - (phase == .attack ? 4 : 0))
            fistL.zRotation = 0.15 + sin(t * 2.4) * 0.08
            fistR.zRotation = -0.15 - sin(t * 2.4 + 0.8) * 0.08
            for (i, strip) in tails.enumerated() {
                strip.zRotation = sin(t * 3.2 + CGFloat(i) * 0.9) * 0.2
                strip.xScale = 1 + sin(t * 3.2 + CGFloat(i)) * 0.1
            }
            let flick = 1 + sin(t * 9) * 0.08
            flame.xScale = flick
            flame.yScale = flick
            flameCore.xScale = flick
            flameCore.yScale = 1 + sin(t * 11 + 0.8) * 0.12
            visor.glowWidth = glow
            runeV.glowWidth = runeGlow
            runeH1.glowWidth = runeGlow - 0.2
            runeH2.glowWidth = runeGlow - 0.2
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            body.xScale = sx; body.yScale = sy
            head.xScale = sx; head.yScale = sy
        }
    }

    // MARK: - Echo of Malakor (elite)

    private static func buildEchoMalakor(_ rig: CreatureRig) {
        let dark = UIColor(red: 0.25, green: 0.16, blue: 0.42, alpha: 1)
        let mid = UIColor(red: 0.42, green: 0.28, blue: 0.66, alpha: 1)
        let light = UIColor(red: 0.62, green: 0.46, blue: 0.90, alpha: 1)
        let magenta = UIColor(red: 0.96, green: 0.30, blue: 0.72, alpha: 1)
        let shard = UIColor(red: 0.98, green: 0.58, blue: 0.86, alpha: 1)

        // Cloak strips that trail below the reaper.
        var strips: [SKNode] = []
        for (i, x) in [-9.0, -3.0, 3.0, 9.0].enumerated() {
            let strip = SKNode()
            strip.position = CGPoint(x: CGFloat(x), y: -10)
            strip.addChild(shape(polygon([CGPoint(x: -3.6, y: 0), CGPoint(x: 3.6, y: 0), CGPoint(x: 1.4, y: -8), CGPoint(x: 0, y: -15 - CGFloat(i % 2) * 4), CGPoint(x: -1.4, y: -8)]), i % 2 == 0 ? dark : mid, line: 1.3))
            rig.addChild(strip)
            strips.append(strip)
        }

        // Hooded cloak.
        let cloak = SKNode()
        rig.addChild(cloak)
        let cloakPath = CGMutablePath()
        cloakPath.move(to: CGPoint(x: 0, y: 20))
        cloakPath.addCurve(to: CGPoint(x: 13, y: 2), control1: CGPoint(x: 8, y: 16), control2: CGPoint(x: 12.5, y: 9))
        cloakPath.addQuadCurve(to: CGPoint(x: 11, y: -12), control: CGPoint(x: 14, y: -5))
        cloakPath.addLine(to: CGPoint(x: 0, y: -10))
        cloakPath.addLine(to: CGPoint(x: -11, y: -12))
        cloakPath.addQuadCurve(to: CGPoint(x: -13, y: 2), control: CGPoint(x: -14, y: -5))
        cloakPath.addCurve(to: CGPoint(x: 0, y: 20), control1: CGPoint(x: -12.5, y: 9), control2: CGPoint(x: -8, y: 16))
        cloakPath.closeSubpath()
        cloak.addChild(shape(cloakPath, mid, line: 1.7))
        cloak.addChild(flat(polygon([CGPoint(x: -10, y: 2), CGPoint(x: -8, y: -9), CGPoint(x: -4, y: -2), CGPoint(x: -3, y: 12)]), dark.withAlphaComponent(0.85)))
        cloak.addChild(strokePath([CGPoint(x: 7.4, y: 4), CGPoint(x: 10.2, y: -4), CGPoint(x: 8.4, y: -10)], width: 1.4, color: light.withAlphaComponent(0.7)))
        // Void crown.
        for x in [-5.0, 0.0, 5.0] as [CGFloat] {
            let spike = shape(polygon([CGPoint(x: x - 2.2, y: 15), CGPoint(x: x + 2.2, y: 15), CGPoint(x: x * 1.4, y: 23)]), dark, line: 1.2)
            cloak.addChild(spike)
        }
        // Shadowed hood and blazing eyes.
        cloak.addChild(shape(ellipse(-7.4, 0.4, 14.8, 13), GameColors.ink, line: 1.3))
        let eyeL = eye(1.9, magenta, glow: 3.2)
        eyeL.position = CGPoint(x: -3.4, y: 5.6)
        cloak.addChild(eyeL)
        let eyeR = eye(1.9, magenta, glow: 3.2)
        eyeR.position = CGPoint(x: 3.4, y: 5.6)
        cloak.addChild(eyeR)

        // Great scythe.
        let scythe = SKNode()
        scythe.position = CGPoint(x: 13, y: 1)
        scythe.zPosition = 2
        rig.addChild(scythe)
        scythe.addChild(shape(rect(-1.6, -20, 3.2, 40, 1.4), dark, line: 1.4))
        scythe.addChild(flat(rect(-0.8, -18, 1.0, 34, 0.5), light.withAlphaComponent(0.6)))
        let bladePath = CGMutablePath()
        bladePath.move(to: CGPoint(x: 1.4, y: 21))
        bladePath.addQuadCurve(to: CGPoint(x: -21, y: 12), control: CGPoint(x: -5, y: 32))
        bladePath.addQuadCurve(to: CGPoint(x: 1.0, y: 14), control: CGPoint(x: -9, y: 18.5))
        bladePath.closeSubpath()
        let blade = shape(bladePath, shard, line: 1.5, stroke: magenta)
        blade.glowWidth = 1.6
        scythe.addChild(blade)
        let edge = strokePath([CGPoint(x: 0.6, y: 20.6), CGPoint(x: -8, y: 24.4), CGPoint(x: -18, y: 14)], width: 1.2, color: .white.withAlphaComponent(0.85))
        scythe.addChild(edge)
        scythe.addChild(shape(ellipse(-3.2, 2.4, 6.4, 5.4), boneMid, line: 1.2))
        scythe.addChild(shape(ellipse(-2.6, -3.6, 5.2, 4.6), boneDark, line: 1.1))

        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var scytheRot: CGFloat = 0.12
        var scytheLift: CGFloat = 0
        rig.animator = { phase, t, _, dt in
            var tx: CGFloat = 1
            var ty: CGFloat = 1
            var targetRot: CGFloat = 0.12 + sin(t * 2.0) * 0.05
            var targetLift: CGFloat = 0
            var glow: CGFloat = 3.2
            var alpha: CGFloat = 1
            var bladeGlow: CGFloat = 1.6
            switch phase {
            case .idle:
                targetLift = sin(t * 2.2) * 0.8
            case .move:
                targetRot = 0.24 + sin(t * 5) * 0.06
                targetLift = sin(t * 5) * 1.0
            case .windup:
                targetRot = -0.85
                targetLift = 6
                glow = 6.0
                bladeGlow = 4.0
                ty = 1.05
            case .attack:
                targetRot = 0.85
                targetLift = -3
                glow = 4.6
                bladeGlow = 3.2
                tx = 1.08; ty = 0.94
            case .hurt:
                tx = 0.9; ty = 0.9
                alpha = 0.62
                glow = 1.2
                bladeGlow = 0.6
            }
            lerp(&scytheRot, targetRot, dt, 16)
            lerp(&scytheLift, targetLift, dt, 16)
            scythe.zRotation = scytheRot
            scythe.position.y = 1 + scytheLift
            blade.glowWidth = bladeGlow
            for (i, strip) in strips.enumerated() {
                strip.zRotation = sin(t * 3.0 + CGFloat(i) * 0.9) * 0.16 + scytheRot * 0.2
                strip.xScale = 1 + sin(t * 3.0 + CGFloat(i)) * 0.1
            }
            cloak.zRotation = sin(t * 2.0) * 0.04
            cloak.xScale = 1 + sin(t * 2.6) * 0.03
            setGlow(eyeL, glow)
            setGlow(eyeR, glow)
            lerp(&sx, tx, dt, 16)
            lerp(&sy, ty, dt, 16)
            cloak.xScale *= sx
            cloak.yScale = sy
            scythe.xScale = sx
            scythe.yScale = sy
            rig.alpha = alpha
        }
    }
}
