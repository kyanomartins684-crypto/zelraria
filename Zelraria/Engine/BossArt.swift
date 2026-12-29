//
//  BossArt.swift
//  Zelraria
//
//  Giant, multi-layer SKShapeNode rigs for the five bosses. Each rig has a
//  phase updater so its look changes clearly as the fight goes on
//  (Barkolith loses its bark armour and exposes the amber core, Ignis-Rex
//  cracks open, Valkor summons the storm, Malakor sheds void layers and the
//  Architect unfolds its blueprint halo).
//

import SpriteKit
import UIKit

enum BossArt {

    static func build(_ kind: EnemyKind, on rig: CreatureRig) {
        switch kind {
        case .barkolith: buildBarkolith(rig)
        case .ignisRex: buildIgnisRex(rig)
        case .valkor: buildValkor(rig)
        case .malakor: buildMalakor(rig)
        case .architect: buildArchitect(rig)
        default: break
        }
    }

    // Shared boss palette.
    private static let stoneMid = UIColor(red: 0.47, green: 0.51, blue: 0.46, alpha: 1)
    private static let stoneLight = CreatureArt.shade(stoneMid, 0.22)
    private static let stoneDark = CreatureArt.shade(stoneMid, -0.22)
    private static let amberMid = UIColor(red: 1.0, green: 0.68, blue: 0.20, alpha: 1)
    private static let amberLight = UIColor(red: 1.0, green: 0.90, blue: 0.56, alpha: 1)
    private static let amberDark = UIColor(red: 0.62, green: 0.34, blue: 0.08, alpha: 1)

    private static func glowShape(_ path: CGPath, _ fill: UIColor, line: CGFloat = 1.4,
                                  stroke: UIColor = GameColors.ink, glow: CGFloat = 3.0) -> SKShapeNode {
        let node = CreatureArt.shape(path, fill, line: line, stroke: stroke)
        node.glowWidth = glow
        return node
    }

    // MARK: - Barkolith, the Mossbound Colossus

    private static func buildBarkolith(_ rig: CreatureRig) {
        let woodMid = CreatureArt.woodMid
        let woodLight = CreatureArt.woodLight
        let woodDark = CreatureArt.woodDark
        let mossMid = CreatureArt.leafMid
        let mossLight = CreatureArt.leafLight
        let mossDark = CreatureArt.leafDark

        // Legs and feet: carved stone pillars with wooden shin guards.
        for (x, mirror) in [(-26.0, -1.0), (4.0, 1.0)] {
            let leg = SKNode()
            leg.position = CGPoint(x: CGFloat(x), y: -60)
            rig.addChild(leg)
            leg.addChild(CreatureArt.shape(CreatureArt.rect(-1, -2, 23, 36, 6), stoneDark, line: 2.0))
            leg.addChild(CreatureArt.flat(CreatureArt.rect(13, 2, 7, 28, 3), CreatureArt.shade(stoneMid, -0.38)))
            leg.addChild(CreatureArt.flat(CreatureArt.rect(2, 14, 8, 18, 3.5), stoneLight.withAlphaComponent(0.45)))
            // Wooden knee guard.
            leg.addChild(CreatureArt.shape(CreatureArt.rect(-2, 20, 25, 11, 4), woodMid, line: 1.7))
            leg.addChild(CreatureArt.flat(CreatureArt.rect(0, 26, 21, 3, 1.4), woodLight))
            leg.addChild(CreatureArt.strokePath([CGPoint(x: 4, y: 23), CGPoint(x: 10, y: 27), CGPoint(x: 17, y: 23)], width: 1.2, color: woodDark))
            // Moss on the shin.
            leg.addChild(CreatureArt.shape(CreatureArt.ellipse(mirror < 0 ? -1 : 8, 12, 13, 7), mossMid, line: 1.2))
            leg.addChild(CreatureArt.flat(CreatureArt.ellipse(mirror < 0 ? 1 : 10, 14.6, 7, 2.6), mossLight))
            // Stone toes.
            for tx in [2.0, 12.0] as [CGFloat] {
                leg.addChild(CreatureArt.shape(CreatureArt.rect(tx, -7, 10, 8, 3), CreatureArt.shade(stoneMid, -0.32), line: 1.5))
            }
        }
        // Pelvis block.
        rig.addChild(CreatureArt.shape(CreatureArt.rect(-28, -38, 56, 20, 7), stoneDark, line: 2.1))
        rig.addChild(CreatureArt.flat(CreatureArt.rect(-22, -32, 20, 5, 2.4), stoneLight.withAlphaComponent(0.4)))
        rig.addChild(CreatureArt.flat(CreatureArt.ellipse(-22, -28, 16, 7), mossDark.withAlphaComponent(0.85)))

        // Massive torso boulder.
        let body = SKNode()
        rig.addChild(body)
        body.addChild(CreatureArt.shape(CreatureArt.rect(-34, -24, 68, 62, 18), stoneMid, line: 2.3))
        body.addChild(CreatureArt.flat(CreatureArt.rect(-27, -15, 21, 36, 9), stoneLight.withAlphaComponent(0.42)))
        body.addChild(CreatureArt.flat(CreatureArt.rect(11, -18, 19, 48, 8), stoneDark.withAlphaComponent(0.72)))
        body.addChild(CreatureArt.strokePath([CGPoint(x: -28, y: 24), CGPoint(x: -20, y: 14), CGPoint(x: -24, y: 6)], width: 1.8, color: stoneDark))
        body.addChild(CreatureArt.strokePath([CGPoint(x: 18, y: 30), CGPoint(x: 24, y: 18), CGPoint(x: 20, y: 10)], width: 1.8, color: stoneDark))
        // Moss blanket draped over the shoulders.
        body.addChild(CreatureArt.shape(CreatureArt.ellipse(-32, 26, 30, 13), mossMid, line: 1.5))
        body.addChild(CreatureArt.shape(CreatureArt.ellipse(4, 26, 28, 12), mossDark, line: 1.5))
        body.addChild(CreatureArt.flat(CreatureArt.ellipse(-27, 32, 14, 4), mossLight))
        body.addChild(CreatureArt.shape(CreatureArt.ellipse(-22, -14, 14, 7), mossDark, line: 1.2))

        // Glowing amber core set in the chest.
        let core = glowShape(CreatureArt.ellipse(-13, -13, 26, 26), amberMid, line: 1.6, stroke: amberDark, glow: 5)
        core.position = CGPoint(x: 0, y: 6)
        core.zPosition = 2
        body.addChild(core)
        let coreInner = glowShape(CreatureArt.ellipse(-6.5, -6.5, 13, 13), amberLight, line: 0, stroke: .clear, glow: 3)
        coreInner.position = CGPoint(x: 0, y: 6)
        coreInner.zPosition = 2
        body.addChild(coreInner)
        // Light spill on the surrounding stone.
        let coreHalo = CreatureArt.flat(CreatureArt.ellipse(-20, -17, 40, 40), amberMid.withAlphaComponent(0.20))
        coreHalo.position = CGPoint(x: 0, y: 6)
        coreHalo.zPosition = 1
        body.addChild(coreHalo)

        // Four breakable bark armour plates covering the core.
        let platesRoot = SKNode()
        platesRoot.position = CGPoint(x: 0, y: 6)
        platesRoot.zPosition = 4
        body.addChild(platesRoot)
        var plates: [SKNode] = []
        func makePlate(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ mossSide: Bool) -> SKNode {
            let plate = SKNode()
            plate.position = CGPoint(x: x, y: y)
            plate.addChild(CreatureArt.shape(CreatureArt.rect(-w / 2, -h / 2, w, h, min(4.5, h / 2.4)), woodMid, line: 1.9))
            plate.addChild(CreatureArt.flat(CreatureArt.rect(-w / 2 + 2, h / 2 - 3.6, w - 4, 2.6, 1.2), woodLight.withAlphaComponent(0.8)))
            plate.addChild(CreatureArt.flat(CreatureArt.rect(w / 2 - 4.6, -h / 2 + 2.4, 3.4, h - 5, 1.4), woodDark.withAlphaComponent(0.8)))
            plate.addChild(CreatureArt.strokePath([CGPoint(x: -w / 2 + 3.4, y: -1.6), CGPoint(x: 0, y: 1.8), CGPoint(x: w / 2 - 3.4, y: -2.2)], width: 1.2, color: woodDark))
            if mossSide {
                plate.addChild(CreatureArt.shape(CreatureArt.ellipse(-w / 2 + 1.0, h / 2 - 5.6, w * 0.46, 5.6), mossMid, line: 1.1))
                plate.addChild(CreatureArt.flat(CreatureArt.ellipse(-w / 2 + 2.6, h / 2 - 3.2, w * 0.24, 1.8), mossLight))
            }
            plate.zPosition = 1
            platesRoot.addChild(plate)
            return plate
        }
        let topPlate = makePlate(0, 13.5, 36, 13, true)
        let bottomPlate = makePlate(0, -14.0, 30, 11, true)
        let leftPlate = makePlate(-15.5, 0, 11, 24, false)
        let rightPlate = makePlate(15.5, 0, 11, 24, false)
        plates = [topPlate, bottomPlate, leftPlate, rightPlate]

        // Glowing fissures that light up when the core is exposed.
        var fissures: [SKShapeNode] = []
        let fissurePaths: [[CGPoint]] = [
            [CGPoint(x: -32, y: 20), CGPoint(x: -26, y: 12), CGPoint(x: -30, y: 2), CGPoint(x: -24, y: -8)],
            [CGPoint(x: 32, y: 18), CGPoint(x: 27, y: 9), CGPoint(x: 31, y: 0), CGPoint(x: 26, y: -10)],
            [CGPoint(x: -18, y: -21), CGPoint(x: -12, y: -17)],
            [CGPoint(x: 14, y: -20), CGPoint(x: 20, y: -16)]
        ]
        for pts in fissurePaths {
            let fissure = CreatureArt.strokePath(pts, width: 2.2, color: amberMid)
            fissure.glowWidth = 2.2
            fissure.alpha = 0.45
            fissure.zPosition = 3
            body.addChild(fissure)
            fissures.append(fissure)
        }

        // Huge shoulder boulders.
        let shoulderL = SKNode()
        shoulderL.position = CGPoint(x: -46, y: 26)
        shoulderL.zPosition = 1
        rig.addChild(shoulderL)
        shoulderL.addChild(CreatureArt.shape(CreatureArt.ellipse(-15, -15, 30, 30), stoneDark, line: 2.1))
        shoulderL.addChild(CreatureArt.flat(CreatureArt.ellipse(-10, 4, 16, 7), stoneLight.withAlphaComponent(0.5)))
        shoulderL.addChild(CreatureArt.shape(CreatureArt.ellipse(-13, 5, 25, 11), mossMid, line: 1.4))
        shoulderL.addChild(CreatureArt.flat(CreatureArt.ellipse(-9, 11, 11, 3.2), mossLight))
        let shoulderR = SKNode()
        shoulderR.position = CGPoint(x: 46, y: 26)
        shoulderR.zPosition = 1
        rig.addChild(shoulderR)
        shoulderR.addChild(CreatureArt.shape(CreatureArt.ellipse(-15, -15, 30, 30), stoneDark, line: 2.1))
        shoulderR.addChild(CreatureArt.flat(CreatureArt.ellipse(-4, 4, 16, 7), stoneLight.withAlphaComponent(0.45)))
        shoulderR.addChild(CreatureArt.shape(CreatureArt.ellipse(2, 5, 24, 11), mossDark, line: 1.4))
        shoulderR.addChild(CreatureArt.flat(CreatureArt.ellipse(6, 11, 10, 3.0), mossLight.withAlphaComponent(0.8)))

        // Arms: stone upper arm, wooden forearm, mossy boulder fist.
        func makeArm() -> SKNode {
            let arm = SKNode()
            arm.addChild(CreatureArt.shape(CreatureArt.rect(-10, -28, 20, 32, 7), stoneMid, line: 2.0))
            arm.addChild(CreatureArt.flat(CreatureArt.rect(-7, -25, 6, 24, 2.6), stoneLight.withAlphaComponent(0.42)))
            // Forearm trunk with bark.
            arm.addChild(CreatureArt.shape(CreatureArt.rect(-11, -56, 22, 31, 7), woodMid, line: 2.0))
            arm.addChild(CreatureArt.flat(CreatureArt.rect(-8, -52, 6, 22, 2.6), woodLight.withAlphaComponent(0.7)))
            arm.addChild(CreatureArt.strokePath([CGPoint(x: 3, y: -51), CGPoint(x: 6, y: -40), CGPoint(x: 2, y: -30)], width: 1.4, color: woodDark))
            arm.addChild(CreatureArt.strokePath([CGPoint(x: -5, y: -44), CGPoint(x: 1, y: -39)], width: 1.2, color: woodDark))
            arm.addChild(CreatureArt.shape(CreatureArt.ellipse(-7, -34, 14, 6), mossDark, line: 1.1))
            // Fist boulder.
            arm.addChild(CreatureArt.shape(CreatureArt.ellipse(-15, -80, 31, 27), stoneDark, line: 2.2))
            arm.addChild(CreatureArt.flat(CreatureArt.ellipse(-10, -62, 16, 7), stoneLight.withAlphaComponent(0.45)))
            arm.addChild(CreatureArt.shape(CreatureArt.ellipse(-12, -58, 22, 9), mossMid, line: 1.3))
            arm.addChild(CreatureArt.flat(CreatureArt.ellipse(-8, -55, 9, 2.6), mossLight))
            // Amber knuckle fissures.
            for x in [-9.0, -1.0, 7.0] as [CGFloat] {
                let knuckle = glowShape(CreatureArt.rect(x, -72.6, 4.0, 6.4, 1.6), amberMid, line: 0, stroke: .clear, glow: 2.2)
                knuckle.alpha = 0.55
                knuckle.name = "knuckle"
                arm.addChild(knuckle)
            }
            return arm
        }
        let armL = makeArm()
        armL.position = CGPoint(x: -46, y: 14)
        armL.zPosition = 5
        rig.addChild(armL)
        let armR = makeArm()
        armR.position = CGPoint(x: 46, y: 14)
        armR.zPosition = 5
        rig.addChild(armR)

        // Head: carved stone with a moss cap, wooden antlers and amber eyes.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 46)
        head.zPosition = 2
        rig.addChild(head)
        head.addChild(CreatureArt.shape(CreatureArt.rect(-18, -12, 36, 27, 10), stoneMid, line: 2.1))
        head.addChild(CreatureArt.flat(CreatureArt.rect(-14, 4.4, 28, 6.6, 3.2), stoneDark.withAlphaComponent(0.85)))
        head.addChild(CreatureArt.flat(CreatureArt.rect(-13, -9.4, 10, 4, 2), stoneLight.withAlphaComponent(0.4)))
        head.addChild(CreatureArt.strokePath([CGPoint(x: -7, y: -6.4), CGPoint(x: 0, y: -8.4), CGPoint(x: 7, y: -6.4)], width: 1.8, color: stoneDark))
        // Eyes.
        let eyeL = glowShape(CreatureArt.rect(-11.5, 0.6, 8, 4.4, 2.2), amberLight, line: 1.0, stroke: amberDark, glow: 3.6)
        head.addChild(eyeL)
        let eyeR = glowShape(CreatureArt.rect(3.5, 0.6, 8, 4.4, 2.2), amberLight, line: 1.0, stroke: amberDark, glow: 3.6)
        head.addChild(eyeR)
        // Moss cap.
        head.addChild(CreatureArt.shape(CreatureArt.ellipse(-19, 9, 38, 13), mossMid, line: 1.5))
        head.addChild(CreatureArt.flat(CreatureArt.ellipse(-13, 16, 17, 4.4), mossLight))
        head.addChild(CreatureArt.shape(CreatureArt.ellipse(7, 10, 12, 6), mossDark, line: 1.1))
        // Antler branches.
        for side in [-1, 1] as [CGFloat] {
            let antler = SKNode()
            antler.position = CGPoint(x: side * 15, y: 16)
            antler.xScale = side
            let branch = strokePath3([(0, 0), (5, 10), (11, 14)], width: 3.0, color: woodMid)
            antler.addChild(branch)
            antler.addChild(strokePath3([(5, 10), (0, 16)], width: 2.4, color: woodMid))
            antler.addChild(CreatureArt.shape(CreatureArt.ellipse(7, 11, 9, 6), mossMid, line: 1.1))
            antler.addChild(CreatureArt.shape(CreatureArt.ellipse(-4, 13, 8, 5.6), mossLight, line: 1.1))
            head.addChild(antler)
        }

        // Enraged vines that burst out in phase 2.
        let enrage = SKNode()
        enrage.zPosition = 6
        enrage.isHidden = true
        rig.addChild(enrage)
        for (side, y, reach) in [(-1.0, 30.0, 24.0), (1.0, 24.0, 26.0), (-1.0, -6.0, 20.0), (1.0, -10.0, 22.0)] as [(CGFloat, CGFloat, CGFloat)] {
            let vine = SKNode()
            vine.position = CGPoint(x: side * 32, y: y)
            let path = CGMutablePath()
            path.move(to: .zero)
            path.addQuadCurve(to: CGPoint(x: side * reach, y: 12), control: CGPoint(x: side * reach * 0.4, y: 16))
            vine.addChild(strokePath3([(0, 0), (side * reach * 0.45, 12), (side * reach, 9)], width: 3.2, color: mossMid))
            for tx in [0.4, 0.72] as [CGFloat] {
                let leaf = CreatureArt.shape(CreatureArt.ellipse(side * reach * tx - 4, 8 + tx * 6, 9, 5.4), tx > 0.5 ? mossLight : mossMid, line: 1.1)
                leaf.zRotation = side * 0.5
                vine.addChild(leaf)
            }
            enrage.addChild(vine)
        }
        // Ember motes around the core in phase 2.
        let embers = SKNode()
        embers.zPosition = 7
        embers.isHidden = true
        body.addChild(embers)
        for i in 0..<6 {
            let angle = CGFloat(i) * (.pi / 3)
            let mote = glowShape(CreatureArt.ellipse(-2.4, -2.4, 4.8, 4.8), amberLight, line: 0, stroke: .clear, glow: 3)
            mote.position = CGPoint(x: cos(angle) * 26, y: 6 + sin(angle) * 26)
            mote.name = "mote\(i)"
            embers.addChild(mote)
        }

        // Animation and phase look.
        var phaseIndex = 1
        var coreBoost: CGFloat = 1
        var armLift: CGFloat = 0
        var armRot: CGFloat = 0.1
        var bodyLift: CGFloat = 0
        var bodyScaleY: CGFloat = 1

        rig.phaseUpdater = { index, fraction in
            phaseIndex = index
            // Bark plates crack off one by one as health falls.
            let thresholds: [Double] = [0.80, 0.68, 0.58, 0.50]
            for (i, plate) in plates.enumerated() {
                plate.isHidden = fraction <= thresholds[i]
            }
            let enraged = fraction <= 0.5
            enrage.isHidden = !enraged
            embers.isHidden = !enraged
            coreBoost = enraged ? 1.18 : 1.0
            coreHalo.alpha = enraged ? 0.42 : 0.20
            for fissure in fissures { fissure.alpha = enraged ? 1.0 : 0.5 }
            for arm in [armL, armR] {
                arm.enumerateChildNodes(withName: "knuckle") { node, _ in node.alpha = enraged ? 1.0 : 0.5 }
            }
        }

        rig.animator = { phase, t, _, dt in
            var tLift: CGFloat = 0
            var tRot: CGFloat = 0.1 + sin(t * 1.5) * 0.03
            var tBodyLift: CGFloat = sin(t * 1.6) * 1.0
            var tScaleY: CGFloat = 1 + sin(t * 1.6) * 0.015
            var targetGlow: CGFloat = phaseIndex >= 2 ? 6.4 : 3.6
            switch phase {
            case .idle:
                break
            case .move:
                tBodyLift = abs(sin(t * 3.0)) * 3.0
                tRot = 0.1 + sin(t * 3.0) * 0.16
            case .windup:
                tLift = 12
                tRot = 0.85
                targetGlow += 2.6
                tScaleY = 1.03
            case .attack:
                tLift = -10
                tRot = 0.24
                tScaleY = 0.95
                targetGlow += 1.2
            case .hurt:
                tRot = 0.4
                tScaleY = 0.96
                targetGlow = 1.6
            }
            lerp(&armLift, tLift, dt, 10)
            lerp(&armRot, tRot, dt, 10)
            lerp(&bodyLift, tBodyLift, dt, 10)
            lerp(&bodyScaleY, tScaleY, dt, 10)
            armL.position = CGPoint(x: -46, y: 14 + armLift + bodyLift)
            armR.position = CGPoint(x: 46, y: 14 + armLift + bodyLift)
            armL.zRotation = -armRot
            armR.zRotation = armRot
            shoulderL.position.y = 26 + bodyLift
            shoulderR.position.y = 26 + bodyLift
            body.position.y = bodyLift * 0.4
            body.yScale = bodyScaleY
            head.position.y = 46 + bodyLift
            let pulse = 1 + sin(t * 3.2) * (phaseIndex >= 2 ? 0.10 : 0.05)
            core.setScale(pulse * coreBoost)
            coreInner.setScale(pulse * coreBoost)
            coreHalo.setScale(pulse * coreBoost)
            if phaseIndex >= 2 {
                embers.zRotation = t * 1.2
                for i in 0..<6 {
                    embers.childNode(withName: "mote\(i)")?.alpha = 0.7 + sin(t * 5 + CGFloat(i) * 1.4) * 0.3
                }
                core.glowWidth = targetGlow + sin(t * 6) * 1.5
                coreInner.glowWidth = 5
            } else {
                core.glowWidth = targetGlow
                coreInner.glowWidth = 3
            }
            eyeL.glowWidth = targetGlow
            eyeR.glowWidth = targetGlow
        }
    }

    private static func strokePath3(_ points: [(CGFloat, CGFloat)], width: CGFloat, color: UIColor) -> SKShapeNode {
        CreatureArt.strokePath(points.map { CGPoint(x: $0.0, y: $0.1) }, width: width, color: color)
    }

    private static func lerp(_ current: inout CGFloat, _ target: CGFloat, _ dt: TimeInterval, _ speed: CGFloat = 16) {
        CreatureArt.lerp(&current, target, dt, speed)
    }

    // MARK: - Ignis-Rex, the Cinder Maw

    private static func buildIgnisRex(_ rig: CreatureRig) {
        let scaleDark = UIColor(red: 0.22, green: 0.16, blue: 0.20, alpha: 1)
        let scaleMid = UIColor(red: 0.37, green: 0.27, blue: 0.29, alpha: 1)
        let scaleLight = UIColor(red: 0.56, green: 0.42, blue: 0.40, alpha: 1)
        let lavaMid = CreatureArt.lavaMid
        let lavaLight = CreatureArt.lavaLight
        let lavaDark = CreatureArt.lavaDark
        let boneLight = CreatureArt.boneLight

        // Ragged charred wings.
        let wings = SKNode()
        wings.position = CGPoint(x: -12, y: 24)
        wings.zPosition = -2
        rig.addChild(wings)
        func makeWing(mirrored: Bool) -> SKNode {
            let wing = SKNode()
            wing.xScale = mirrored ? 1 : -1
            let p = CGMutablePath()
            p.move(to: .zero)
            p.addQuadCurve(to: CGPoint(x: -80, y: 38), control: CGPoint(x: -42, y: 44))
            p.addLine(to: CGPoint(x: -62, y: 22))
            p.addLine(to: CGPoint(x: -84, y: 6))
            p.addLine(to: CGPoint(x: -56, y: 12))
            p.addLine(to: CGPoint(x: -68, y: -14))
            p.addLine(to: CGPoint(x: -40, y: 2))
            p.addLine(to: CGPoint(x: -46, y: -24))
            p.addLine(to: CGPoint(x: -22, y: 0))
            p.addLine(to: CGPoint(x: -4, y: -10))
            p.closeSubpath()
            wing.addChild(CreatureArt.shape(p, scaleDark, line: 2.2))
            let m = CGMutablePath()
            m.move(to: CGPoint(x: -4, y: 0))
            m.addQuadCurve(to: CGPoint(x: -66, y: 30), control: CGPoint(x: -34, y: 34))
            m.addLine(to: CGPoint(x: -48, y: 8))
            m.addLine(to: CGPoint(x: -30, y: -4))
            m.closeSubpath()
            wing.addChild(CreatureArt.flat(m, scaleMid.withAlphaComponent(0.85)))
            let veins: [[CGPoint]] = [
                [CGPoint(x: -6, y: 0), CGPoint(x: -34, y: 22), CGPoint(x: -72, y: 34)],
                [CGPoint(x: -8, y: -2), CGPoint(x: -38, y: 8), CGPoint(x: -76, y: 8)],
                [CGPoint(x: -8, y: -4), CGPoint(x: -30, y: -8), CGPoint(x: -44, y: -18)]
            ]
            for pts in veins {
                let vein = CreatureArt.strokePath(pts, width: 2.0, color: lavaMid)
                vein.glowWidth = 1.8
                vein.name = "vein"
                wing.addChild(vein)
            }
            return wing
        }
        let wingL = makeWing(mirrored: true)
        wings.addChild(wingL)
        let wingR = makeWing(mirrored: false)
        wings.addChild(wingR)

        // Tail chain with a burning tip.
        var tailSegs: [SKNode] = []
        var tailParent: SKNode = rig
        for i in 0..<4 {
            let seg = SKNode()
            seg.position = i == 0 ? CGPoint(x: -48, y: -14) : CGPoint(x: -17, y: -2)
            seg.zPosition = -1
            let w: CGFloat = 30 - CGFloat(i) * 5
            seg.addChild(CreatureArt.shape(CreatureArt.ellipse(-w, -w * 0.55, w, w * 1.1), i % 2 == 0 ? scaleMid : scaleDark, line: 1.9))
            seg.addChild(CreatureArt.flat(CreatureArt.ellipse(-w * 0.8, -w * 0.12, w * 0.6, w * 0.24), scaleLight.withAlphaComponent(0.6)))
            let crack = CreatureArt.strokePath([CGPoint(x: -w * 0.5, y: w * 0.2), CGPoint(x: -w * 0.2, y: 0), CGPoint(x: -w * 0.42, y: -w * 0.24)], width: 1.8, color: lavaMid)
            crack.glowWidth = 1.6
            crack.name = "vein"
            seg.addChild(crack)
            tailParent.addChild(seg)
            tailSegs.append(seg)
            tailParent = seg
        }
        let tailFlame = glowShape(CreatureArt.polygon([CGPoint(x: -2, y: -9), CGPoint(x: -20, y: -2), CGPoint(x: -30, y: 5), CGPoint(x: -15, y: 4), CGPoint(x: -3, y: 9)]), lavaMid, line: 1.6, stroke: lavaDark, glow: 3)
        tailFlame.position = CGPoint(x: -12, y: 0)
        tailParent.addChild(tailFlame)
        let tailCore = CreatureArt.flat(CreatureArt.polygon([CGPoint(x: -2, y: -4.4), CGPoint(x: -11, y: -1), CGPoint(x: -17, y: 3), CGPoint(x: -8, y: 2.2), CGPoint(x: -2, y: 4.6)]), lavaLight)
        tailCore.position = CGPoint(x: -11, y: 0)
        tailParent.addChild(tailCore)

        // Clawed legs.
        for x in [-28.0, 12.0] {
            let leg = SKNode()
            leg.position = CGPoint(x: CGFloat(x), y: -34)
            leg.zPosition = 1
            rig.addChild(leg)
            leg.addChild(CreatureArt.shape(CreatureArt.ellipse(-14, -18, 28, 30), scaleDark, line: 2.0))
            leg.addChild(CreatureArt.flat(CreatureArt.ellipse(-9, -8, 10, 14), scaleLight.withAlphaComponent(0.4)))
            leg.addChild(CreatureArt.shape(CreatureArt.rect(-8, -34, 16, 20, 6), scaleMid, line: 1.9))
            for cx in [-13.0, -3.0, 7.0] as [CGFloat] {
                leg.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: cx, y: -33), CGPoint(x: cx + 8, y: -33), CGPoint(x: cx + 3, y: -42)]), boneLight, line: 1.3))
            }
        }

        // Heavy body with glowing belly plates and dorsal spikes.
        let body = SKNode()
        rig.addChild(body)
        body.addChild(CreatureArt.shape(CreatureArt.ellipse(-60, -32, 100, 76), scaleMid, line: 2.4))
        body.addChild(CreatureArt.flat(CreatureArt.ellipse(-48, -8, 40, 34), scaleLight.withAlphaComponent(0.35)))
        body.addChild(CreatureArt.flat(CreatureArt.ellipse(10, -28, 28, 18), scaleDark.withAlphaComponent(0.7)))
        for (i, x) in [-44.0, -28.0, -11.0, 6.0].enumerated() {
            let plate = glowShape(CreatureArt.ellipse(CGFloat(x), -26 - CGFloat(i % 2) * 1.5, 20, 12), lavaDark, line: 1.4, stroke: scaleDark, glow: 1.6)
            plate.zRotation = -0.25
            body.addChild(plate)
            let hot = CreatureArt.flat(CreatureArt.ellipse(CGFloat(x) + 4, CGFloat(-24) - CGFloat(i % 2) * 1.5, 12, 5.6), lavaMid.withAlphaComponent(0.85))
            hot.zRotation = -0.25
            body.addChild(hot)
        }
        let spikeXs: [CGFloat] = [-38, -22, -5, 12, 27]
        let spikeBaseY: [CGFloat] = [30, 36, 41, 40, 34]
        for i in 0..<5 {
            let h: CGFloat = i == 2 ? 26 : 20
            let spike = CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -7, y: 0), CGPoint(x: 7, y: 0), CGPoint(x: 4, y: h)]), i % 2 == 0 ? scaleDark : scaleMid, line: 1.7)
            spike.position = CGPoint(x: spikeXs[i], y: spikeBaseY[i] - 4)
            spike.zRotation = -0.25 + CGFloat(i) * 0.1
            body.addChild(spike)
            let tip = glowShape(CreatureArt.polygon([CGPoint(x: 1, y: h * 0.5), CGPoint(x: 4, y: h * 0.5), CGPoint(x: 4, y: h)]), lavaLight, line: 0, stroke: .clear, glow: 1.8)
            tip.name = "vein"
            spike.addChild(tip)
        }
        let crackDefs: [[CGPoint]] = [
            [CGPoint(x: -52, y: -2), CGPoint(x: -44, y: 6), CGPoint(x: -48, y: 16), CGPoint(x: -38, y: 22)],
            [CGPoint(x: -30, y: 26), CGPoint(x: -24, y: 16), CGPoint(x: -14, y: 12), CGPoint(x: -8, y: 2)],
            [CGPoint(x: -58, y: -18), CGPoint(x: -50, y: -12), CGPoint(x: -54, y: -4)],
            [CGPoint(x: 14, y: 22), CGPoint(x: 20, y: 12), CGPoint(x: 14, y: 4), CGPoint(x: 22, y: -4)]
        ]
        for pts in crackDefs {
            let crack = CreatureArt.strokePath(pts, width: 2.4, color: lavaMid)
            crack.glowWidth = 2.2
            crack.name = "vein"
            crack.zPosition = 1
            body.addChild(crack)
        }
        // White-hot chest furnace that opens in phase 2.
        let chestCore = glowShape(CreatureArt.ellipse(-17, -17, 34, 34), lavaMid, line: 1.8, stroke: lavaDark, glow: 5)
        chestCore.position = CGPoint(x: -16, y: 4)
        chestCore.zPosition = 2
        chestCore.isHidden = true
        body.addChild(chestCore)
        let chestInner = glowShape(CreatureArt.ellipse(-8, -8, 16, 16), lavaLight, line: 0, stroke: .clear, glow: 4)
        chestInner.position = chestCore.position
        chestInner.zPosition = 2
        chestInner.isHidden = true
        body.addChild(chestInner)

        // Neck and horned head with a furnace maw.
        let head = SKNode()
        head.position = CGPoint(x: 56, y: 24)
        head.zPosition = 3
        rig.addChild(head)
        head.addChild(CreatureArt.shape(CreatureArt.rect(-32, -10, 36, 26, 11), scaleMid, line: 2.2))
        head.addChild(CreatureArt.flat(CreatureArt.rect(-27, 2, 25, 7, 3.4), scaleLight.withAlphaComponent(0.45)))
        head.addChild(CreatureArt.strokePath([CGPoint(x: -24, y: -4), CGPoint(x: -13, y: -1), CGPoint(x: -4, y: -4)], width: 2.0, color: scaleDark))
        head.addChild(CreatureArt.shape(CreatureArt.ellipse(-24, -18, 46, 36), scaleMid, line: 2.4))
        head.addChild(CreatureArt.flat(CreatureArt.ellipse(-14, 6, 26, 9), scaleLight.withAlphaComponent(0.5)))
        // Snout.
        head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: 2, y: 4), CGPoint(x: 28, y: -2), CGPoint(x: 34, y: -8), CGPoint(x: 8, y: -6), CGPoint(x: 0, y: -3)]), scaleMid, line: 2.2))
        head.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: 6, y: 3.2), CGPoint(x: 26, y: -1.6), CGPoint(x: 12, y: 0.4)]), scaleLight.withAlphaComponent(0.5)))
        // Furnace maw.
        let mawGlow = glowShape(CreatureArt.ellipse(-2, -16, 36, 15), lavaMid, line: 1.4, stroke: lavaDark, glow: 4)
        head.addChild(mawGlow)
        let mawCore = glowShape(CreatureArt.ellipse(6, -13, 20, 8), lavaLight, line: 0, stroke: .clear, glow: 3)
        head.addChild(mawCore)
        for tx in [10.0, 17.0, 24.0] as [CGFloat] {
            head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: tx - 2.2, y: -5.4), CGPoint(x: tx + 2.2, y: -5.4), CGPoint(x: tx, y: -11.4)]), boneLight, line: 0.9))
        }
        // Hinged lower jaw.
        let jaw = SKNode()
        jaw.position = CGPoint(x: 2, y: -8)
        head.addChild(jaw)
        jaw.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: 0, y: 0), CGPoint(x: 30, y: -3), CGPoint(x: 32, y: -9), CGPoint(x: 8, y: -12), CGPoint(x: -2, y: -7)]), scaleDark, line: 2.1))
        jaw.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: 6, y: -3), CGPoint(x: 26, y: -4), CGPoint(x: 27, y: -7), CGPoint(x: 8, y: -8)]), lavaMid.withAlphaComponent(0.8)))
        for tx in [7.0, 14.0, 21.0, 27.0] as [CGFloat] {
            jaw.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: tx - 2.0, y: -1.8), CGPoint(x: tx + 2.0, y: -1.8), CGPoint(x: tx, y: 3.4)]), boneLight, line: 0.9))
        }
        // Curved horns.
        head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -12, y: 4), CGPoint(x: -34, y: 24), CGPoint(x: -26, y: 6), CGPoint(x: -16, y: -2)]), scaleLight, line: 1.9))
        head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -18, y: 10), CGPoint(x: -30, y: 30), CGPoint(x: -22, y: 16)]), scaleDark, line: 1.7))
        head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -4, y: 12), CGPoint(x: -14, y: 28), CGPoint(x: -8, y: 10)]), scaleLight, line: 1.7))
        // Glowing eyes and nostril ember.
        let eyeA = glowShape(CreatureArt.ellipse(-3.6, -2.4, 7.2, 4.8), lavaLight, line: 1.0, stroke: lavaDark, glow: 4)
        eyeA.position = CGPoint(x: 7.5, y: 6.5)
        eyeA.zRotation = -0.3
        head.addChild(eyeA)
        let eyeB = glowShape(CreatureArt.ellipse(-3.2, -2.2, 6.4, 4.4), lavaLight, line: 1.0, stroke: lavaDark, glow: 4)
        eyeB.position = CGPoint(x: 17.5, y: 3.6)
        eyeB.zRotation = -0.3
        head.addChild(eyeB)
        let nostril = glowShape(CreatureArt.ellipse(-1.6, -1.4, 3.2, 2.8), lavaMid, line: 0, stroke: .clear, glow: 2.0)
        nostril.position = CGPoint(x: 27, y: 0)
        head.addChild(nostril)

        // Animation and phase look.
        var phaseIndex = 1
        var headX: CGFloat = 56
        var headY: CGFloat = 24
        var headTilt: CGFloat = 0
        var jawOpen: CGFloat = 0.12
        var wingLift: CGFloat = 0.42
        var bodyScale: CGFloat = 1

        rig.phaseUpdater = { index, fraction in
            phaseIndex = index
            let enraged = fraction <= 0.5
            chestCore.isHidden = !enraged
            chestInner.isHidden = !enraged
            body.enumerateChildNodes(withName: "vein") { node, _ in node.alpha = enraged ? 1.0 : 0.6 }
            for seg in tailSegs {
                seg.enumerateChildNodes(withName: "vein") { node, _ in node.alpha = enraged ? 1.0 : 0.6 }
            }
            wings.enumerateChildNodes(withName: "//vein") { node, _ in node.alpha = enraged ? 1.0 : 0.62 }
        }

        rig.animator = { phase, t, _, dt in
            var tX: CGFloat = 56 + sin(t * 1.8) * 1.5
            var tY: CGFloat = 24 + sin(t * 2.2) * 2.0
            var tTilt: CGFloat = sin(t * 2.0) * 0.04
            var tJaw: CGFloat = 0.12 + sin(t * 2.6) * 0.05
            var flap: CGFloat = 0.42 + sin(t * 7) * 0.26
            var tScale: CGFloat = 1
            var glow: CGFloat = phaseIndex >= 2 ? 6.2 : 4.0
            switch phase {
            case .idle:
                break
            case .move:
                flap = 0.46 + sin(t * 10) * 0.34
                tY += sin(t * 4) * 1.5
                tScale = 1.02
            case .windup:
                tX = 46; tY = 36; tTilt = 0.3; tJaw = 0.95
                flap = 0.85; tScale = 1.04; glow += 2.4
            case .attack:
                tX = 70; tY = 16; tTilt = -0.22; tJaw = 0.05
                flap = 0.05; tScale = 1.03; glow += 1.2
            case .hurt:
                tScale = 0.96; flap = 0.2; glow = 1.6; tTilt = -0.1
            }
            lerp(&headX, tX, dt, 14)
            lerp(&headY, tY, dt, 14)
            lerp(&headTilt, tTilt, dt, 14)
            lerp(&jawOpen, tJaw, dt, 16)
            lerp(&wingLift, flap, dt, 14)
            lerp(&bodyScale, tScale, dt, 14)
            head.position = CGPoint(x: headX, y: headY)
            head.zRotation = headTilt
            jaw.zRotation = -jawOpen
            wingL.zRotation = -wingLift
            wingR.zRotation = wingLift
            wings.position.y = 24 + sin(t * 2.2) * 1.0
            tailSegs[0].zRotation = 0.1 + sin(t * 2.2) * 0.07
            for i in 1..<tailSegs.count {
                tailSegs[i].zRotation = 0.2 + sin(t * 2.2 - CGFloat(i) * 0.7) * 0.12
            }
            tailFlame.setScale(1 + sin(t * 9) * 0.1)
            tailCore.setScale(1 + sin(t * 11 + 0.8) * 0.14)
            body.setScale(bodyScale)
            body.position.y = sin(t * 2.2) * 1.5
            let mawScale: CGFloat = phase == .windup ? 1.25 : (phase == .attack ? 1.45 : 1.0)
            mawGlow.setScale(mawScale)
            mawCore.setScale(1 + sin(t * 8) * 0.1)
            eyeA.glowWidth = glow
            eyeB.glowWidth = glow
            nostril.glowWidth = glow * 0.5
            if phaseIndex >= 2 {
                chestCore.setScale(1 + sin(t * 5) * 0.1)
                chestInner.setScale(1 + sin(t * 5) * 0.14)
                chestCore.glowWidth = 7 + sin(t * 6) * 1.5
            }
        }
    }

    // MARK: - Valkor, the Storm Warden

    private static func buildValkor(_ rig: CreatureRig) {
        let steelMid = UIColor(red: 0.36, green: 0.48, blue: 0.66, alpha: 1)
        let steelLight = CreatureArt.shade(steelMid, 0.24)
        let steelDark = CreatureArt.shade(steelMid, -0.22)
        let storm = UIColor(red: 0.64, green: 0.76, blue: 0.93, alpha: 1)
        let bolt = UIColor(red: 1.0, green: 0.95, blue: 0.60, alpha: 1)
        let goldMid = CreatureArt.goldMid
        let goldLight = CreatureArt.goldLight
        let goldDark = CreatureArt.goldDark

        // Storm-cloud cape behind the titan.
        let cape = SKNode()
        cape.position = CGPoint(x: -12, y: 24)
        cape.zPosition = -3
        rig.addChild(cape)
        cape.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: 4, y: 8), CGPoint(x: -24, y: 10), CGPoint(x: -44, y: -8), CGPoint(x: -50, y: -34), CGPoint(x: -38, y: -40), CGPoint(x: -34, y: -54), CGPoint(x: -22, y: -46), CGPoint(x: -14, y: -56), CGPoint(x: -6, y: -40), CGPoint(x: 4, y: -30)]), steelDark, line: 2.0))
        cape.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: -2, y: 4), CGPoint(x: -22, y: 4), CGPoint(x: -38, y: -10), CGPoint(x: -42, y: -30), CGPoint(x: -28, y: -26), CGPoint(x: -16, y: -34), CGPoint(x: -8, y: -20)]), steelMid.withAlphaComponent(0.85)))
        cape.addChild(CreatureArt.flat(CreatureArt.ellipse(-36, -22, 22, 14), storm.withAlphaComponent(0.45)))
        let capeVeinA = glowShape(CreatureArt.rect(-8, -44, 3.4, 3.4, 1.6), bolt, line: 0, stroke: .clear, glow: 2.4)
        capeVeinA.name = "capeVein"
        capeVeinA.position = CGPoint(x: -28, y: -36)
        cape.addChild(capeVeinA)
        let capeBolt = CreatureArt.strokePath([CGPoint(x: -24, y: -4), CGPoint(x: -30, y: -14), CGPoint(x: -26, y: -18), CGPoint(x: -34, y: -30)], width: 1.8, color: bolt)
        capeBolt.glowWidth = 2.2
        capeBolt.name = "capeVein"
        cape.addChild(capeBolt)

        // Storm-cloud base where the legs disappear.
        let cloudBase = SKNode()
        cloudBase.position = CGPoint(x: 0, y: -46)
        rig.addChild(cloudBase)
        cloudBase.addChild(CreatureArt.shape(CreatureArt.ellipse(-46, -12, 34, 22), steelDark, line: 2.0))
        cloudBase.addChild(CreatureArt.shape(CreatureArt.ellipse(10, -12, 34, 22), steelDark, line: 2.0))
        cloudBase.addChild(CreatureArt.shape(CreatureArt.ellipse(-26, -8, 34, 22), steelMid, line: 2.0))
        cloudBase.addChild(CreatureArt.shape(CreatureArt.ellipse(-8, -4, 30, 20), storm, line: 1.8))
        cloudBase.addChild(CreatureArt.flat(CreatureArt.ellipse(-14, 6, 16, 5), .white.withAlphaComponent(0.6)))

        // Armoured legs hanging into the cloud.
        for side in [-1, 1] as [CGFloat] {
            let leg = SKNode()
            leg.position = CGPoint(x: side * 12, y: -34)
            leg.addChild(CreatureArt.shape(CreatureArt.rect(-7, -22, 14, 26, 5), steelDark, line: 2.0))
            leg.addChild(CreatureArt.flat(CreatureArt.rect(-4.6, -18, 4.4, 16, 2), steelLight.withAlphaComponent(0.5)))
            leg.addChild(CreatureArt.shape(CreatureArt.ellipse(-8, 0, 16, 10), goldMid, line: 1.6))
            leg.addChild(CreatureArt.flat(CreatureArt.ellipse(-4.4, 3, 8.6, 3.2), goldLight))
            rig.addChild(leg)
        }

        // Cuirass with gold trim.
        let body = SKNode()
        rig.addChild(body)
        body.addChild(CreatureArt.shape(CreatureArt.rect(-30, -32, 60, 60, 13), steelMid, line: 2.4))
        body.addChild(CreatureArt.flat(CreatureArt.rect(-23, -22, 15, 36, 6), steelLight.withAlphaComponent(0.55)))
        body.addChild(CreatureArt.flat(CreatureArt.rect(11, -26, 15, 46, 6), steelDark.withAlphaComponent(0.75)))
        let chestTrim1 = CreatureArt.strokePath([CGPoint(x: -18, y: 12), CGPoint(x: 0, y: 2), CGPoint(x: 18, y: 12)], width: 3.2, color: goldMid)
        body.addChild(chestTrim1)
        body.addChild(CreatureArt.strokePath([CGPoint(x: -18, y: 4), CGPoint(x: 0, y: -6), CGPoint(x: 18, y: 4)], width: 2.6, color: goldDark))
        body.addChild(CreatureArt.shape(CreatureArt.rect(-31, -28, 62, 8, 3), goldDark, line: 1.8))
        body.addChild(CreatureArt.shape(CreatureArt.rect(-6, -30, 12, 12, 3), goldMid, line: 1.6))
        body.addChild(CreatureArt.flat(CreatureArt.ellipse(-2.4, -26.4, 4.8, 4.8), goldLight))
        // Small storm sigil on the chest.
        let sigil = glowShape(CreatureArt.ellipse(-5, 6, 10, 10), storm, line: 1.2, stroke: steelDark, glow: 2.4)
        sigil.position = CGPoint(x: 0, y: 0)
        body.addChild(sigil)

        // Cloud pauldrons.
        for side in [-1, 1] as [CGFloat] {
            let pad = SKNode()
            pad.position = CGPoint(x: side * 40, y: 20)
            pad.addChild(CreatureArt.shape(CreatureArt.ellipse(-16, -10, 24, 18), steelDark, line: 2.0))
            pad.addChild(CreatureArt.shape(CreatureArt.ellipse(-6, -6, 22, 17), steelMid, line: 1.9))
            pad.addChild(CreatureArt.shape(CreatureArt.ellipse(-13, 0, 22, 16), storm, line: 1.8))
            pad.addChild(CreatureArt.flat(CreatureArt.ellipse(-8, 6, 11, 3.6), .white.withAlphaComponent(0.65)))
            pad.addChild(CreatureArt.strokePath([CGPoint(x: -13, y: 1), CGPoint(x: 0, y: -3), CGPoint(x: 12, y: 1)], width: 2.2, color: goldMid))
            rig.addChild(pad)
        }

        // Orbiting crystal pylons.
        let pylons = SKNode()
        pylons.zPosition = 6
        rig.addChild(pylons)
        var crystals: [SKShapeNode] = []
        for i in 0..<3 {
            let angle = CGFloat(i) * (2 * .pi / 3) + 0.5
            let crystal = glowShape(CreatureArt.polygon([CGPoint(x: 0, y: 9), CGPoint(x: 5.4, y: 0), CGPoint(x: 0, y: -9), CGPoint(x: -5.4, y: 0)]), CreatureArt.cyanMid, line: 1.6, stroke: CreatureArt.cyanDark, glow: 2.6)
            crystal.position = CGPoint(x: cos(angle) * 58, y: sin(angle) * 46 + 8)
            crystal.zRotation = angle + .pi / 2
            let glint = CreatureArt.flat(CreatureArt.polygon([CGPoint(x: 0.4, y: 6), CGPoint(x: 2.4, y: 0.4), CGPoint(x: 0.4, y: -0.6)]), .white.withAlphaComponent(0.85))
            crystal.addChild(glint)
            pylons.addChild(crystal)
            crystals.append(crystal)
        }

        // Arms; the right arm carries the storm spear.
        let armL = SKNode()
        armL.position = CGPoint(x: -43, y: 6)
        rig.addChild(armL)
        armL.addChild(CreatureArt.shape(CreatureArt.rect(-9, -24, 18, 28, 6), steelMid, line: 2.0))
        armL.addChild(CreatureArt.flat(CreatureArt.rect(-6, -21, 5, 20, 2.2), steelLight.withAlphaComponent(0.5)))
        armL.addChild(CreatureArt.shape(CreatureArt.rect(-11, -44, 22, 22, 6), steelDark, line: 2.0))
        armL.addChild(CreatureArt.shape(CreatureArt.rect(-11.5, -30, 23, 5.4, 2.4), goldMid, line: 1.4))

        let armR = SKNode()
        armR.position = CGPoint(x: 43, y: 6)
        armR.zPosition = 4
        rig.addChild(armR)
        armR.addChild(CreatureArt.shape(CreatureArt.rect(-9, -24, 18, 28, 6), steelMid, line: 2.0))
        armR.addChild(CreatureArt.shape(CreatureArt.rect(-11, -42, 22, 20, 6), steelDark, line: 2.0))
        armR.addChild(CreatureArt.shape(CreatureArt.rect(-11.5, -28, 23, 5.4, 2.4), goldMid, line: 1.4))
        let spear = SKNode()
        spear.position = CGPoint(x: 2, y: -34)
        armR.addChild(spear)
        spear.addChild(CreatureArt.shape(CreatureArt.rect(-2.6, 0, 5.2, 100, 2.2), steelDark, line: 1.8))
        spear.addChild(CreatureArt.flat(CreatureArt.rect(-1.2, 6, 1.4, 88, 0.6), goldLight.withAlphaComponent(0.65)))
        for by in [14.0, 46.0, 78.0] as [CGFloat] {
            spear.addChild(CreatureArt.shape(CreatureArt.rect(-4.4, by, 8.8, 5.4, 2.0), goldMid, line: 1.3))
        }
        // Spearhead.
        let spearHead = glowShape(CreatureArt.polygon([CGPoint(x: 0, y: 128), CGPoint(x: 11, y: 106), CGPoint(x: 7, y: 98), CGPoint(x: 0, y: 92), CGPoint(x: -7, y: 98), CGPoint(x: -11, y: 106)]), steelLight, line: 2.0, stroke: steelDark, glow: 2.4)
        spear.addChild(spearHead)
        spearHead.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: 0, y: 126), CGPoint(x: 3.2, y: 106), CGPoint(x: 0, y: 96), CGPoint(x: -3.2, y: 106)]), .white.withAlphaComponent(0.65)))
        spear.addChild(CreatureArt.shape(CreatureArt.rect(-13, 92, 26, 6, 2.4), goldMid, line: 1.6))
        // Lightning coiled round the shaft.
        let coil = CreatureArt.strokePath([CGPoint(x: 2, y: 8), CGPoint(x: 9, y: 22), CGPoint(x: 3, y: 34), CGPoint(x: 10, y: 48), CGPoint(x: 2, y: 60), CGPoint(x: 9, y: 74), CGPoint(x: 1, y: 88)], width: 2.2, color: bolt)
        coil.glowWidth = 2.4
        coil.name = "coil"
        spear.addChild(coil)

        // Helmed head with a storm beard.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 42)
        head.zPosition = 2
        rig.addChild(head)
        head.addChild(CreatureArt.shape(CreatureArt.ellipse(-15, -15, 30, 30), steelMid, line: 2.3))
        head.addChild(CreatureArt.flat(CreatureArt.ellipse(-10, 5, 15, 7), steelLight.withAlphaComponent(0.55)))
        head.addChild(CreatureArt.flat(CreatureArt.rect(-10.6, -9, 21.2, 10.4, 4), steelDark))
        let eyeSlit = glowShape(CreatureArt.rect(-8, -4.4, 16, 4.6, 2.2), bolt, line: 1.0, stroke: goldDark, glow: 4)
        eyeSlit.position = CGPoint(x: 0, y: 0)
        head.addChild(eyeSlit)
        // Gold horns and crown.
        head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -12, y: 3), CGPoint(x: -26, y: 20), CGPoint(x: -19, y: 4), CGPoint(x: -13, y: -3)]), goldMid, line: 1.8))
        head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: 12, y: 3), CGPoint(x: 26, y: 20), CGPoint(x: 19, y: 4), CGPoint(x: 13, y: -3)]), goldMid, line: 1.8))
        for (cx, ch) in [(-7.0, 9.0), (0.0, 13.0), (7.0, 9.0)] as [(CGFloat, CGFloat)] {
            head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: cx - 3, y: 12), CGPoint(x: cx + 3, y: 12), CGPoint(x: cx, y: 12 + ch)]), goldLight, line: 1.4))
        }
        //Storm beard.
        head.addChild(CreatureArt.shape(CreatureArt.ellipse(-13, -25, 26, 14), storm, line: 1.8))
        head.addChild(CreatureArt.shape(CreatureArt.ellipse(-7, -31, 14, 11), steelMid, line: 1.6))

        // Storm aura that wakes in phase 2.
        let aura = SKNode()
        aura.zPosition = 7
        aura.isHidden = true
        rig.addChild(aura)
        for i in 0..<4 {
            let pivot = SKNode()
            pivot.zRotation = CGFloat(i) * (.pi / 2) + 0.4
            let arc = CreatureArt.strokePath([CGPoint(x: 0, y: 44), CGPoint(x: 7, y: 54), CGPoint(x: 2, y: 60), CGPoint(x: 10, y: 72)], width: 2.4, color: bolt)
            arc.glowWidth = 2.6
            arc.name = "arc"
            pivot.addChild(arc)
            aura.addChild(pivot)
        }

        // Animation and phase look.
        var phaseIndex = 1
        var bob: CGFloat = 0
        var armRRot: CGFloat = -0.1
        var armRX: CGFloat = 43
        var scaleAll: CGFloat = 1

        rig.phaseUpdater = { index, fraction in
            phaseIndex = index
            let enraged = fraction <= 0.5
            aura.isHidden = !enraged
            cape.enumerateChildNodes(withName: "capeVein") { node, _ in node.alpha = enraged ? 1.0 : 0.35 }
            for crystal in crystals { crystal.setScale(enraged ? 1.16 : 1.0) }
            coil.alpha = enraged ? 1.0 : 0.55
            sigil.alpha = enraged ? 1.0 : 0.75
        }

        rig.animator = { phase, t, _, dt in
            var targetRot: CGFloat = -0.1 + sin(t * 1.8) * 0.05
            var targetX: CGFloat = 43
            var lift: CGFloat = sin(t * 1.9) * 3.0
            var targetScale: CGFloat = 1
            var glow: CGFloat = phaseIndex >= 2 ? 6.4 : 4.0
            switch phase {
            case .idle:
                break
            case .move:
                targetRot = -0.16 + sin(t * 4) * 0.1
                lift = sin(t * 4.4) * 3.0 + 1.5
            case .windup:
                targetRot = -0.5
                targetX = 38
                lift = 7
                targetScale = 1.04
                glow += 2.4
            case .attack:
                targetRot = 0.42
                targetX = 54
                lift = -3
                targetScale = 1.02
                glow += 1.2
            case .hurt:
                targetScale = 0.96
                glow = 1.6
                lift = -2
            }
            lerp(&bob, lift, dt, 12)
            lerp(&armRRot, targetRot, dt, 14)
            lerp(&armRX, targetX, dt, 16)
            lerp(&scaleAll, targetScale, dt, 14)
            armR.position = CGPoint(x: armRX, y: 6 + bob)
            armR.zRotation = armRRot
            armL.position = CGPoint(x: -43, y: 6 + bob)
            armL.zRotation = 0.08 + sin(t * 1.9) * 0.04
            body.position.y = bob
            head.position.y = 42 + bob
            cape.position.y = 24 + bob * 0.7
            cape.zRotation = sin(t * 1.7) * 0.05 + (phase == .attack ? 0.12 : 0)
            cloudBase.position.y = -46 + bob * 0.3
            cloudBase.xScale = 1 + sin(t * 2.2) * 0.04
            pylons.zRotation = t * 0.9
            pylons.position.y = bob * 0.5
            for (i, crystal) in crystals.enumerated() {
                crystal.alpha = 0.8 + sin(t * 3.0 + CGFloat(i) * 2.0) * 0.2
            }
            let coilFlick = phaseIndex >= 2 ? (0.65 + sin(t * 12) * 0.35) : (0.35 + sin(t * 6) * 0.2)
            coil.alpha = coilFlick
            for child in aura.children {
                child.childNode(withName: "arc")?.alpha = 0.6 + sin(t * 11 + child.zRotation * 3) * 0.4
                child.zRotation += CGFloat(dt) * 1.6
            }
            aura.position.y = bob * 0.5
            eyeSlit.glowWidth = glow
            spearHead.glowWidth = phaseIndex >= 2 ? 5.5 : 2.4
            rig.setScale(scaleAll)
        }
    }

    // MARK: - Malakor, the Void Sovereign

    private static func buildMalakor(_ rig: CreatureRig) {
        let voidDark = UIColor(red: 0.16, green: 0.10, blue: 0.28, alpha: 1)
        let voidMid = UIColor(red: 0.30, green: 0.20, blue: 0.50, alpha: 1)
        let voidLight = CreatureArt.shade(voidMid, 0.24)
        let magenta = UIColor(red: 0.95, green: 0.28, blue: 0.66, alpha: 1)
        let pink = UIColor(red: 1.0, green: 0.62, blue: 0.88, alpha: 1)
        let boneLight = CreatureArt.boneLight

        // Swirling vortex under the robe.
        let vortex = SKNode()
        vortex.position = CGPoint(x: 0, y: -56)
        vortex.zPosition = -2
        rig.addChild(vortex)
        let radii: [CGFloat] = [36, 27, 18]
        for (i, r) in radii.enumerated() {
            let ring = CreatureArt.shape(CreatureArt.ellipse(-r, -r * 0.32, r * 2, r * 0.64), .clear, line: 2.6, stroke: i == 0 ? voidMid : voidLight)
            ring.zRotation = CGFloat(i) * 0.4
            ring.alpha = 0.75
            vortex.addChild(ring)
        }

        // Tattered sovereign cloak.
        let cloak = SKNode()
        rig.addChild(cloak)
        var trimNodes: [SKShapeNode] = []
        for side in [-1, 1] as [CGFloat] {
            let collar = CreatureArt.shape(CreatureArt.polygon([CGPoint(x: side * 18, y: 30), CGPoint(x: side * 46, y: 54), CGPoint(x: side * 40, y: 24), CGPoint(x: side * 26, y: 14)]), voidDark, line: 2.2)
            cloak.addChild(collar)
            let trim = CreatureArt.shape(CreatureArt.rect(-2, -16, 4, 28, 1.6), .clear, line: 2.0, stroke: magenta)
            trim.position = CGPoint(x: side * 36, y: 36)
            trim.zRotation = side * -0.72
            trim.name = "trim"
            cloak.addChild(trim)
            trimNodes.append(trim)
        }
        let cloth = CGMutablePath()
        cloth.move(to: CGPoint(x: 0, y: 44))
        cloth.addCurve(to: CGPoint(x: -34, y: 20), control1: CGPoint(x: -20, y: 42), control2: CGPoint(x: -30, y: 32))
        cloth.addCurve(to: CGPoint(x: -30, y: -24), control1: CGPoint(x: -40, y: 4), control2: CGPoint(x: -36, y: -12))
        cloth.addLine(to: CGPoint(x: -24, y: -40))
        cloth.addLine(to: CGPoint(x: -16, y: -30))
        cloth.addLine(to: CGPoint(x: -8, y: -44))
        cloth.addLine(to: CGPoint(x: 0, y: -32))
        cloth.addLine(to: CGPoint(x: 8, y: -44))
        cloth.addLine(to: CGPoint(x: 16, y: -30))
        cloth.addLine(to: CGPoint(x: 24, y: -40))
        cloth.addLine(to: CGPoint(x: 30, y: -24))
        cloth.addCurve(to: CGPoint(x: 34, y: 20), control1: CGPoint(x: 36, y: -12), control2: CGPoint(x: 40, y: 4))
        cloth.addCurve(to: CGPoint(x: 0, y: 44), control1: CGPoint(x: 30, y: 32), control2: CGPoint(x: 20, y: 42))
        cloth.closeSubpath()
        cloak.addChild(CreatureArt.shape(cloth, voidDark, line: 2.4))
        cloak.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -30, y: 20), CGPoint(x: -22, y: -16), CGPoint(x: -12, y: -34), CGPoint(x: 0, y: -22), CGPoint(x: 12, y: -34), CGPoint(x: 22, y: -16), CGPoint(x: 30, y: 20), CGPoint(x: 0, y: 30)]), voidMid, line: 1.8))
        cloak.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: -24, y: 16), CGPoint(x: -18, y: -10), CGPoint(x: -10, y: -26), CGPoint(x: -4, y: -8), CGPoint(x: -6, y: 18)]), voidLight.withAlphaComponent(0.45)))
        let robeL = CreatureArt.strokePath([CGPoint(x: -10, y: 24), CGPoint(x: -14, y: 0), CGPoint(x: -8, y: -26)], width: 2.2, color: magenta)
        let robeR = CreatureArt.strokePath([CGPoint(x: 10, y: 24), CGPoint(x: 14, y: 0), CGPoint(x: 8, y: -26)], width: 2.2, color: magenta)
        cloak.addChild(robeL)
        cloak.addChild(robeR)
        trimNodes.append(robeL)
        trimNodes.append(robeR)

        // Hanging skirt strips.
        var strips: [SKNode] = []
        for (i, x) in [-24.0, -12.0, 0.0, 12.0, 24.0].enumerated() {
            let strip = SKNode()
            strip.position = CGPoint(x: CGFloat(x), y: -26)
            cloak.addChild(strip)
            strip.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -5.5, y: 4), CGPoint(x: 5.5, y: 4), CGPoint(x: 2.4, y: -14), CGPoint(x: 0, y: -26 - CGFloat(i % 2) * 6), CGPoint(x: -2.4, y: -14)]), i % 2 == 0 ? voidDark : voidMid, line: 1.9))
            strip.addChild(CreatureArt.flat(CreatureArt.rect(-1.2, -18, 2.4, 14, 1.0), magenta.withAlphaComponent(0.5)))
            strips.append(strip)
        }

        // Spiked void pauldrons.
        for side in [-1, 1] as [CGFloat] {
            let pauldron = SKNode()
            pauldron.position = CGPoint(x: side * 36, y: 26)
            pauldron.addChild(CreatureArt.shape(CreatureArt.ellipse(-15, -12, 28, 24), voidDark, line: 2.2))
            pauldron.addChild(CreatureArt.flat(CreatureArt.ellipse(-10, 2, 15, 6), voidLight.withAlphaComponent(0.5)))
            pauldron.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: side * 4, y: 6), CGPoint(x: side * 22, y: 24), CGPoint(x: side * 14, y: 4)]), voidMid, line: 1.9))
            let gem = glowShape(CreatureArt.ellipse(-3.4, -3.4, 6.8, 6.8), magenta, line: 1.0, stroke: voidDark, glow: 2.6)
            gem.position = CGPoint(x: side * 4, y: 0)
            pauldron.addChild(gem)
            rig.addChild(pauldron)
        }

        // Blazing void heart in the chest.
        let core = glowShape(CreatureArt.ellipse(-11, -11, 22, 22), magenta, line: 1.8, stroke: voidDark, glow: 3.2)
        core.position = CGPoint(x: 0, y: 2)
        core.zPosition = 3
        rig.addChild(core)
        let coreInner = glowShape(CreatureArt.ellipse(-5, -5, 10, 10), pink, line: 0, stroke: .clear, glow: 2.4)
        coreInner.position = CGPoint(x: 0, y: 2)
        coreInner.zPosition = 3
        rig.addChild(coreInner)
        let coreRays = SKNode()
        coreRays.position = CGPoint(x: 0, y: 2)
        coreRays.zPosition = 2
        coreRays.isHidden = true
        rig.addChild(coreRays)
        for i in 0..<8 {
            let ray = glowShape(CreatureArt.rect(-1.4, 14, 2.8, 14, 1.2), pink, line: 0, stroke: .clear, glow: 2.4)
            ray.zRotation = CGFloat(i) * (.pi / 4)
            coreRays.addChild(ray)
        }

        // Hooded head with a crown of void shards.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 36)
        head.zPosition = 4
        rig.addChild(head)
        head.addChild(CreatureArt.shape(CreatureArt.ellipse(-14, -13, 28, 28), voidDark, line: 2.3))
        head.addChild(CreatureArt.shape(CreatureArt.ellipse(-9.5, -8.5, 19, 19), GameColors.ink, line: 1.4))
        head.addChild(CreatureArt.strokePath([CGPoint(x: -12, y: 4), CGPoint(x: -8, y: 11), CGPoint(x: -2, y: 12)], width: 1.6, color: voidLight.withAlphaComponent(0.7)))
        let eyeL = CreatureArt.eye(1.9, magenta, glow: 4)
        eyeL.position = CGPoint(x: -4.0, y: 0.6)
        head.addChild(eyeL)
        let eyeR = CreatureArt.eye(1.9, magenta, glow: 4)
        eyeR.position = CGPoint(x: 4.0, y: 0.6)
        head.addChild(eyeR)
        let crownRoot = SKNode()
        crownRoot.position = CGPoint(x: 0, y: 11)
        head.addChild(crownRoot)
        var crownShards: [SKShapeNode] = []
        let shardSpecs: [(CGFloat, CGFloat, CGFloat)] = [(-16, 15, 4.0), (-8, 22, 4.4), (0, 30, 5.2), (8, 22, 4.4), (16, 15, 4.0)]
        for (sx, sh, sw) in shardSpecs {
            let shard = glowShape(CreatureArt.polygon([CGPoint(x: sx - sw, y: 0), CGPoint(x: sx + sw, y: 0), CGPoint(x: sx + sw * 0.34, y: sh), CGPoint(x: sx, y: sh + 4), CGPoint(x: sx - sw * 0.34, y: sh)]), sx == 0 ? voidLight : voidMid, line: 1.6, stroke: magenta, glow: 1.4)
            crownRoot.addChild(shard)
            crownShards.append(shard)
        }

        // Floating void orbs that multiply with each phase.
        let orbs = SKNode()
        orbs.zPosition = 6
        rig.addChild(orbs)
        var orbNodes: [SKNode] = []
        for i in 0..<6 {
            let angle = CGFloat(i) * (.pi / 3) + 0.3
            let orb = SKNode()
            orb.position = CGPoint(x: cos(angle) * 56, y: sin(angle) * 44 + 4)
            orb.addChild(CreatureArt.flat(CreatureArt.ellipse(-9, -9, 18, 18), magenta.withAlphaComponent(0.22)))
            orb.addChild(glowShape(CreatureArt.ellipse(-5.4, -5.4, 10.8, 10.8), voidLight, line: 1.4, stroke: magenta, glow: 2.4))
            orb.addChild(CreatureArt.flat(CreatureArt.ellipse(-2.4, 0.4, 4.8, 3.4), pink))
            orbs.addChild(orb)
            orbNodes.append(orb)
        }

        // Phantom eyes of the final phase.
        let finalEyes = SKNode()
        finalEyes.zPosition = 7
        finalEyes.isHidden = true
        rig.addChild(finalEyes)
        var finalEyeNodes: [SKShapeNode] = []
        for i in 0..<8 {
            let angle = CGFloat(i) * (.pi / 4) + 0.2
            let eye = glowShape(CreatureArt.ellipse(-4.6, -2.8, 9.2, 5.6), pink, line: 0.8, stroke: magenta, glow: 2.8)
            eye.position = CGPoint(x: cos(angle) * 64, y: sin(angle) * 54 + 8)
            eye.zRotation = angle + .pi / 2
            finalEyes.addChild(eye)
            finalEyeNodes.append(eye)
        }

        // Sleeves and skeletal hands.
        func makeArm() -> SKNode {
            let arm = SKNode()
            arm.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -8, y: -2), CGPoint(x: 8, y: -2), CGPoint(x: 11, y: -28), CGPoint(x: 3, y: -36), CGPoint(x: -6, y: -27)]), voidMid, line: 2.1))
            arm.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: -6, y: -4), CGPoint(x: -1, y: -4), CGPoint(x: -2, y: -28), CGPoint(x: -5, y: -24)]), voidLight.withAlphaComponent(0.5)))
            arm.addChild(CreatureArt.shape(CreatureArt.ellipse(-5.4, -43, 10.8, 10), boneLight, line: 1.6))
            for fx in [-4.2, -1.4, 1.4, 4.2] as [CGFloat] {
                arm.addChild(CreatureArt.shape(CreatureArt.rect(fx - 1.0, -52, 2.0, 9.5, 1.0), boneLight, line: 1.0))
            }
            return arm
        }
        let armL = makeArm()
        armL.position = CGPoint(x: -34, y: 14)
        rig.addChild(armL)
        let armR = makeArm()
        armR.position = CGPoint(x: 34, y: 14)
        armR.zPosition = 4
        rig.addChild(armR)

        // The great Void Scythe.
        let scythe = SKNode()
        scythe.position = CGPoint(x: 44, y: 8)
        scythe.zPosition = 5
        rig.addChild(scythe)
        scythe.addChild(CreatureArt.shape(CreatureArt.rect(-2.6, -58, 5.2, 104, 2.2), voidDark, line: 2.0))
        scythe.addChild(CreatureArt.flat(CreatureArt.rect(-1.2, -50, 1.6, 88, 0.8), voidLight.withAlphaComponent(0.55)))
        for ry in [28.0, 12.0, -6.0] as [CGFloat] {
            let rune = glowShape(CreatureArt.rect(-1.6, ry, 3.2, 5.2, 1.2), magenta, line: 0, stroke: .clear, glow: 2.2)
            scythe.addChild(rune)
        }
        let bladePath = CGMutablePath()
        bladePath.move(to: CGPoint(x: 2, y: 44))
        bladePath.addQuadCurve(to: CGPoint(x: -52, y: 16), control: CGPoint(x: -14, y: 70))
        bladePath.addQuadCurve(to: CGPoint(x: 0, y: 27), control: CGPoint(x: -23, y: 38))
        bladePath.closeSubpath()
        let blade = glowShape(bladePath, magenta, line: 2.2, stroke: pink, glow: 3.2)
        scythe.addChild(blade)
        let edge = CreatureArt.strokePath([CGPoint(x: 1, y: 42), CGPoint(x: -15, y: 50), CGPoint(x: -38, y: 27)], width: 1.9, color: .white.withAlphaComponent(0.85))
        scythe.addChild(edge)
        scythe.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: 2, y: -46), CGPoint(x: -11, y: -58), CGPoint(x: 5, y: -52)]), voidMid, line: 1.8))

        // Phase look and animation.
        var phaseIndex = 1
        var trimAlpha: CGFloat = 0.45
        var coreScale: CGFloat = 0.9
        var crownScale: CGFloat = 1
        var scytheBoost: CGFloat = 1
        var eyeGlowBoost: CGFloat = 4.0
        var scytheGlowBoost: CGFloat = 2.8
        var coreGlowBoost: CGFloat = 3.2
        var orbSpeed: CGFloat = 1.0

        rig.phaseUpdater = { index, fraction in
            phaseIndex = index
            let p = fraction <= 0.25 ? 3 : (fraction <= 0.5 ? 2 : 1)
            let visibleOrbs = p == 1 ? 2 : (p == 2 ? 4 : 6)
            for (i, orb) in orbNodes.enumerated() { orb.isHidden = i >= visibleOrbs }
            finalEyes.isHidden = p < 3
            coreRays.isHidden = p < 3
            trimAlpha = p >= 2 ? 1.0 : 0.45
            coreScale = p == 3 ? 1.28 : (p == 2 ? 1.1 : 0.9)
            crownScale = p == 3 ? 1.16 : 1.0
            scytheBoost = p == 3 ? 1.1 : 1.0
            eyeGlowBoost = p == 3 ? 8.0 : (p == 2 ? 6.0 : 4.0)
            scytheGlowBoost = p == 3 ? 7.0 : (p == 2 ? 4.6 : 2.8)
            coreGlowBoost = p == 3 ? 9.0 : (p == 2 ? 6.0 : 3.2)
            orbSpeed = p == 3 ? 2.2 : (p == 2 ? 1.6 : 1.0)
            for shard in crownShards { shard.glowWidth = p == 1 ? 1.4 : (p == 2 ? 3.4 : 5.5) }
        }

        var bob: CGFloat = 0
        var scytheRot: CGFloat = 0.15
        var scytheLift: CGFloat = 0
        var scaleAll: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tRot: CGFloat = 0.15 + sin(t * 1.6) * 0.06
            var tLift: CGFloat = 0
            var tBob: CGFloat = sin(t * 1.5) * 3.0
            var tScale: CGFloat = 1
            var eyeGlow: CGFloat = eyeGlowBoost
            switch phase {
            case .idle:
                break
            case .move:
                tBob = sin(t * 3.6) * 3.2 + 1.0
                tRot = 0.22 + sin(t * 3.6) * 0.08
            case .windup:
                tRot = -0.62; tLift = 9; tScale = 1.04; eyeGlow += 2.4; tBob = 2.5
            case .attack:
                tRot = 0.82; tLift = -4; tScale = 1.03; eyeGlow += 1.2; tBob = -1
            case .hurt:
                tScale = 0.96; eyeGlow = 1.4; tBob = -1.5
            }
            lerp(&bob, tBob, dt, 10)
            lerp(&scytheRot, tRot, dt, 14)
            lerp(&scytheLift, tLift, dt, 12)
            lerp(&scaleAll, tScale, dt, 14)
            scythe.position = CGPoint(x: 44, y: 8 + scytheLift + bob * 0.5)
            scythe.zRotation = scytheRot
            armR.position = CGPoint(x: 34, y: 14 + bob * 0.6)
            armL.position = CGPoint(x: -34, y: 14 + bob * 0.6)
            armR.zRotation = scytheRot * 0.55
            armL.zRotation = 0.12 + sin(t * 1.8) * 0.06
            cloak.position.y = bob
            head.position.y = 36 + bob
            vortex.position.y = -56 + bob * 0.2
            for (i, ring) in vortex.children.enumerated() {
                ring.zRotation = t * (i % 2 == 0 ? 0.8 : -1.1) + CGFloat(i)
            }
            for (i, strip) in strips.enumerated() {
                strip.zRotation = sin(t * 2.2 + CGFloat(i) * 0.8) * 0.1 + scytheRot * 0.12
            }
            let pulse = 1 + sin(t * 4) * 0.08
            core.setScale(coreScale * pulse)
            coreInner.setScale(coreScale * (1 + sin(t * 4) * 0.12))
            coreRays.setScale(coreScale)
            coreRays.zRotation = t * 0.6
            core.glowWidth = coreGlowBoost + sin(t * 5) * 1.2
            crownRoot.setScale(crownScale)
            for (i, shard) in crownShards.enumerated() {
                shard.alpha = 0.78 + sin(t * 3 + CGFloat(i)) * 0.22 * (phaseIndex >= 2 ? 1.0 : 0.4)
            }
            blade.glowWidth = scytheGlowBoost + sin(t * 6) * 1.0
            blade.setScale(scytheBoost)
            orbs.zRotation = t * 0.8 * orbSpeed
            orbs.position.y = bob * 0.5
            for (i, orb) in orbNodes.enumerated() {
                orb.alpha = 0.82 + sin(t * 3.6 + CGFloat(i) * 1.1) * 0.18
            }
            finalEyes.zRotation = -t * 0.5
            finalEyes.position.y = bob * 0.5
            for (i, eye) in finalEyeNodes.enumerated() {
                eye.alpha = 0.65 + sin(t * 5 + CGFloat(i) * 1.3) * 0.35
            }
            for trim in trimNodes { trim.alpha = trimAlpha }
            CreatureArt.setGlow(eyeL, eyeGlow)
            CreatureArt.setGlow(eyeR, eyeGlow)
            rig.setScale(scaleAll)
        }
    }

    // MARK: - The First Architect

    private static func buildArchitect(_ rig: CreatureRig) {
        let goldMid = CreatureArt.goldMid
        let goldLight = CreatureArt.goldLight
        let goldDark = CreatureArt.goldDark
        let blue = UIColor(red: 0.30, green: 0.56, blue: 0.92, alpha: 1)
        let blueLight = UIColor(red: 0.62, green: 0.82, blue: 1.0, alpha: 1)
        let blueDark = UIColor(red: 0.16, green: 0.32, blue: 0.62, alpha: 1)
        let white = UIColor(red: 0.98, green: 0.98, blue: 1.0, alpha: 1)

        // Golden drafting halo.
        let halo = SKNode()
        halo.position = CGPoint(x: 0, y: 14)
        halo.zPosition = -3
        rig.addChild(halo)
        let ringOuter = CreatureArt.shape(CreatureArt.ellipse(-48, -48, 96, 96), .clear, line: 5.0, stroke: goldMid)
        halo.addChild(ringOuter)
        halo.addChild(CreatureArt.shape(CreatureArt.ellipse(-39, -39, 78, 78), .clear, line: 2.0, stroke: goldLight))
        for i in 0..<12 {
            let tick = CreatureArt.shape(CreatureArt.rect(-1.2, 42, 2.4, 9, 1.0), goldLight, line: 0.8)
            tick.zRotation = CGFloat(i) * (.pi / 6)
            halo.addChild(tick)
        }
        // Blueprint ring that appears in phase 2.
        let halo2 = SKNode()
        halo2.position = CGPoint(x: 0, y: 14)
        halo2.zPosition = -4
        halo2.isHidden = true
        rig.addChild(halo2)
        halo2.addChild(CreatureArt.shape(CreatureArt.ellipse(-62, -62, 124, 124), .clear, line: 2.6, stroke: blue))
        for i in 0..<4 {
            let mark = CreatureArt.flat(CreatureArt.polygon([CGPoint(x: 0, y: 5), CGPoint(x: 5, y: 0), CGPoint(x: 0, y: -5), CGPoint(x: -5, y: 0)]), blueLight)
            let a = CGFloat(i) * (.pi / 2) + 0.6
            mark.position = CGPoint(x: cos(a) * 62, y: sin(a) * 62)
            halo2.addChild(mark)
        }

        // Floating blueprint panels.
        let panels = SKNode()
        panels.zPosition = -2
        rig.addChild(panels)
        var extraPanels: [SKNode] = []
        func makePanel(size: CGFloat, glyph: Int) -> SKNode {
            let panel = SKNode()
            panel.addChild(CreatureArt.shape(CreatureArt.rect(-size / 2, -size * 0.36, size, size * 0.72, 3), blue.withAlphaComponent(0.34), line: 1.4, stroke: blueLight.withAlphaComponent(0.85)))
            for k in 1..<3 {
                let x = -size / 2 + size * CGFloat(k) / 3
                panel.addChild(CreatureArt.strokePath([CGPoint(x: x, y: -size * 0.34), CGPoint(x: x, y: size * 0.34)], width: 0.8, color: blueLight.withAlphaComponent(0.4)))
            }
            panel.addChild(CreatureArt.strokePath([CGPoint(x: -size / 2 + 2, y: 0), CGPoint(x: size / 2 - 2, y: 0)], width: 0.8, color: blueLight.withAlphaComponent(0.4)))
            switch glyph % 3 {
            case 0:
                panel.addChild(CreatureArt.shape(CreatureArt.ellipse(-size * 0.22, -size * 0.22, size * 0.44, size * 0.44), .clear, line: 1.6, stroke: white))
                panel.addChild(CreatureArt.flat(CreatureArt.ellipse(-2, -2, 4, 4), white))
            case 1:
                panel.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: 0, y: size * 0.24), CGPoint(x: size * 0.24, y: -size * 0.2), CGPoint(x: -size * 0.24, y: -size * 0.2)]), .clear, line: 1.6, stroke: white))
            default:
                panel.addChild(CreatureArt.shape(CreatureArt.rect(-size * 0.2, -size * 0.18, size * 0.4, size * 0.36, 1.5), .clear, line: 1.5, stroke: white))
                panel.addChild(CreatureArt.strokePath([CGPoint(x: -size * 0.26, y: 0), CGPoint(x: size * 0.26, y: 0)], width: 1.2, color: white))
            }
            return panel
        }
        let panelAngles: [CGFloat] = [0.35, 1.85, 3.45, 5.05, 1.1, 2.65, 4.25, 5.85]
        for (i, a) in panelAngles.enumerated() {
            let panel = makePanel(size: i % 2 == 0 ? 30 : 24, glyph: i)
            let radius: CGFloat = i % 2 == 0 ? 68 : 56
            panel.position = CGPoint(x: cos(a) * radius, y: sin(a) * radius * 0.82 + 10)
            panel.zRotation = (a - .pi / 2) * 0.35
            panels.addChild(panel)
            if i >= 4 { panel.isHidden = true; extraPanels.append(panel) }
        }

        // Drafting-compass legs.
        let leftLeg = SKNode()
        leftLeg.position = CGPoint(x: -4, y: -24)
        leftLeg.zRotation = 0.24
        rig.addChild(leftLeg)
        leftLeg.addChild(CreatureArt.shape(CreatureArt.rect(-2.6, -44, 5.2, 46, 2.0), goldDark, line: 1.8))
        leftLeg.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -4.4, y: -42), CGPoint(x: 4.4, y: -42), CGPoint(x: 0, y: -56)]), white, line: 1.4, stroke: goldDark))
        leftLeg.addChild(CreatureArt.flat(CreatureArt.rect(-1.2, -38, 1.6, 30, 0.6), goldLight.withAlphaComponent(0.7)))
        let rightLeg = SKNode()
        rightLeg.position = CGPoint(x: 4, y: -24)
        rightLeg.zRotation = -0.24
        rig.addChild(rightLeg)
        rightLeg.addChild(CreatureArt.shape(CreatureArt.rect(-2.6, -44, 5.2, 46, 2.0), goldDark, line: 1.8))
        rightLeg.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -4.4, y: -42), CGPoint(x: 4.4, y: -42), CGPoint(x: 0, y: -56)]), white, line: 1.4, stroke: goldDark))
        rightLeg.addChild(CreatureArt.flat(CreatureArt.rect(-0.4, -38, 1.6, 30, 0.6), goldLight.withAlphaComponent(0.7)))
        // Compass hinge joining the legs.
        rig.addChild(CreatureArt.shape(CreatureArt.ellipse(-8, -32, 16, 16), goldMid, line: 2.0))
        rig.addChild(CreatureArt.flat(CreatureArt.ellipse(-4, -28, 8, 8), blueLight))

        // Golden prism body with a blueprint window.
        let body = SKNode()
        rig.addChild(body)
        body.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -32, y: 20), CGPoint(x: 32, y: 20), CGPoint(x: 0, y: -38)]), goldMid, line: 2.6))
        body.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: -24, y: 16), CGPoint(x: 6, y: 16), CGPoint(x: 0, y: -26)]), goldLight.withAlphaComponent(0.6)))
        body.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: 10, y: 16), CGPoint(x: 26, y: 16), CGPoint(x: 2, y: -28)]), goldDark.withAlphaComponent(0.65)))
        body.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -17, y: 10), CGPoint(x: 17, y: 10), CGPoint(x: 0, y: -24)]), blue, line: 1.8, stroke: blueDark))
        body.addChild(CreatureArt.strokePath([CGPoint(x: -11, y: 4), CGPoint(x: 11, y: 4)], width: 1.0, color: blueLight.withAlphaComponent(0.7)))
        body.addChild(CreatureArt.strokePath([CGPoint(x: -6, y: -5), CGPoint(x: 6, y: -5)], width: 1.0, color: blueLight.withAlphaComponent(0.7)))
        body.addChild(CreatureArt.strokePath([CGPoint(x: 0, y: 8), CGPoint(x: 0, y: -18)], width: 1.0, color: blueLight.withAlphaComponent(0.7)))
        body.addChild(CreatureArt.shape(CreatureArt.ellipse(-7, -8, 14, 14), .clear, line: 1.4, stroke: goldLight))
        let core = glowShape(CreatureArt.ellipse(-11, -11, 22, 22), white, line: 1.8, stroke: goldMid, glow: 4)
        core.position = CGPoint(x: 0, y: 2)
        core.zPosition = 2
        body.addChild(core)
        let coreInner = glowShape(CreatureArt.ellipse(-5.5, -5.5, 11, 11), blueLight, line: 0, stroke: .clear, glow: 2.6)
        coreInner.position = CGPoint(x: 0, y: 2)
        coreInner.zPosition = 2
        body.addChild(coreInner)
        for side in [-1, 1] as [CGFloat] {
            let padPos = CGPoint(x: side * 30, y: 16)
            let pad = CreatureArt.shape(CreatureArt.ellipse(-11, -9, 22, 18), goldDark, line: 2.0)
            pad.position = padPos
            body.addChild(pad)
            let rim = CreatureArt.shape(CreatureArt.ellipse(-7, -5.5, 14, 11), .clear, line: 1.8, stroke: goldLight)
            rim.position = padPos
            body.addChild(rim)
        }

        // Left arm: floating protractor.
        let protractorArm = SKNode()
        protractorArm.position = CGPoint(x: -40, y: 2)
        rig.addChild(protractorArm)
        let arc = CGMutablePath()
        arc.addArc(center: CGPoint(x: 8, y: 0), radius: 18, startAngle: .pi * 0.55, endAngle: .pi * 1.45, clockwise: false)
        protractorArm.addChild(CreatureArt.shape(arc, .clear, line: 4.0, stroke: goldMid))
        protractorArm.addChild(CreatureArt.shape(CreatureArt.ellipse(-2, -5, 10, 10), goldLight, line: 1.4))
        for i in 0..<5 {
            let a = .pi * 0.6 + CGFloat(i) * .pi * 0.18
            let tick = CreatureArt.strokePath([CGPoint(x: 8 + cos(a) * 14, y: sin(a) * 14), CGPoint(x: 8 + cos(a) * 19, y: sin(a) * 19)], width: 1.3, color: white)
            protractorArm.addChild(tick)
        }

        // Right arm: giant golden drafting pen.
        let stylusArm = SKNode()
        stylusArm.position = CGPoint(x: 40, y: 2)
        stylusArm.zPosition = 3
        rig.addChild(stylusArm)
        stylusArm.addChild(CreatureArt.shape(CreatureArt.ellipse(-6, -6, 12, 12), goldMid, line: 1.8))
        stylusArm.addChild(CreatureArt.shape(CreatureArt.rect(-2.8, -30, 5.6, 66, 2.2), goldMid, line: 1.9))
        stylusArm.addChild(CreatureArt.flat(CreatureArt.rect(-1.4, -26, 1.6, 56, 0.7), goldLight.withAlphaComponent(0.75)))
        for bandY in [6.0, 20.0] as [CGFloat] {
            stylusArm.addChild(CreatureArt.shape(CreatureArt.rect(-4.4, bandY, 8.8, 5.0, 2.0), goldDark, line: 1.3))
        }
        let penTip = glowShape(CreatureArt.polygon([CGPoint(x: -5, y: -30), CGPoint(x: 5, y: -30), CGPoint(x: 0, y: -50)]), white, line: 1.5, stroke: blueDark, glow: 3)
        stylusArm.addChild(penTip)
        stylusArm.addChild(CreatureArt.shape(CreatureArt.ellipse(-7, 30, 14, 14), goldDark, line: 1.8))
        stylusArm.addChild(CreatureArt.shape(CreatureArt.ellipse(-3.4, 33.6, 6.8, 6.8), .clear, line: 1.6, stroke: goldLight))

        // Geometric mask head with a single eye.
        let head = SKNode()
        head.position = CGPoint(x: 0, y: 40)
        head.zPosition = 4
        rig.addChild(head)
        head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -16, y: 0), CGPoint(x: -9, y: 13), CGPoint(x: 9, y: 13), CGPoint(x: 16, y: 0), CGPoint(x: 9, y: -13), CGPoint(x: -9, y: -13)]), goldLight, line: 2.2))
        head.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: -11, y: 2), CGPoint(x: -6.6, y: 10.4), CGPoint(x: -2, y: 10.4), CGPoint(x: -2, y: 2)]), goldMid.withAlphaComponent(0.8)))
        head.addChild(CreatureArt.flat(CreatureArt.polygon([CGPoint(x: 11, y: -2), CGPoint(x: 6.6, y: -10.4), CGPoint(x: 2, y: -10.4), CGPoint(x: 2, y: -2)]), goldDark.withAlphaComponent(0.8)))
        head.addChild(CreatureArt.strokePath([CGPoint(x: -12, y: 4), CGPoint(x: 12, y: 4)], width: 1.0, color: blueDark.withAlphaComponent(0.7)))
        let eye = glowShape(CreatureArt.ellipse(-6.6, -5.4, 13.2, 10.8), white, line: 1.6, stroke: blueDark, glow: 4)
        eye.position = CGPoint(x: 0, y: -1)
        head.addChild(eye)
        let iris = CreatureArt.flat(CreatureArt.ellipse(-3.2, -2.8, 6.4, 5.6), blue)
        iris.position = eye.position
        head.addChild(iris)
        let pupil = CreatureArt.flat(CreatureArt.ellipse(-1.4, -1.2, 2.8, 2.4), blueDark)
        pupil.position = eye.position
        head.addChild(pupil)
        head.addChild(CreatureArt.shape(CreatureArt.polygon([CGPoint(x: -4, y: 13), CGPoint(x: 4, y: 13), CGPoint(x: 0, y: 23)]), goldMid, line: 1.6))
        head.addChild(CreatureArt.flat(CreatureArt.ellipse(-2, 20, 4, 4), blueLight))

        // Phase look and animation.
        var phaseIndex = 1
        var coreBoost: CGFloat = 1
        var eyeGlowBoost: CGFloat = 4.0
        var tipGlowBoost: CGFloat = 3.0
        var panelBoost: CGFloat = 1

        rig.phaseUpdater = { index, fraction in
            phaseIndex = index
            let enraged = fraction <= 0.5
            halo2.isHidden = !enraged
            for panel in extraPanels { panel.isHidden = !enraged }
            coreBoost = enraged ? 1.22 : 1.0
            eyeGlowBoost = enraged ? 6.6 : 4.0
            tipGlowBoost = enraged ? 5.4 : 3.0
            panelBoost = enraged ? 1.12 : 1.0
            ringOuter.lineWidth = enraged ? 6.0 : 5.0
        }

        var bob: CGFloat = 0
        var stylusRot: CGFloat = -0.08
        var stylusX: CGFloat = 40
        var scaleAll: CGFloat = 1
        rig.animator = { phase, t, _, dt in
            var tRot: CGFloat = -0.08 + sin(t * 2.0) * 0.05
            var tX: CGFloat = 40
            var tBob: CGFloat = sin(t * 2.0) * 2.4
            var tScale: CGFloat = 1
            var eyeGlow: CGFloat = eyeGlowBoost
            var tipGlow: CGFloat = tipGlowBoost
            switch phase {
            case .idle:
                break
            case .move:
                tBob = sin(t * 5) * 2.6 + 1
                tRot = -0.14 + sin(t * 5) * 0.1
            case .windup:
                tRot = -1.35; tX = 34; tBob = 4; tScale = 1.04; eyeGlow += 2.4; tipGlow += 2.6
            case .attack:
                tRot = 0.72; tX = 52; tBob = -2; tScale = 1.03; eyeGlow += 1.2; tipGlow += 1.4
            case .hurt:
                tScale = 0.96; tBob = -1.5; eyeGlow = 1.4; tipGlow = 0.8
            }
            lerp(&bob, tBob, dt, 10)
            lerp(&stylusRot, tRot, dt, 14)
            lerp(&stylusX, tX, dt, 16)
            lerp(&scaleAll, tScale, dt, 14)
            body.position.y = bob
            head.position.y = 40 + bob
            halo.position.y = 14 + bob * 0.6
            halo2.position.y = 14 + bob * 0.6
            halo.zRotation = t * 0.45
            halo2.zRotation = -t * 0.65
            panels.zRotation = t * 0.35
            panels.position.y = bob * 0.4
            panels.xScale = panelBoost
            panels.yScale = panelBoost
            for (i, node) in panels.children.enumerated() {
                node.alpha = 0.82 + sin(t * 2.6 + CGFloat(i) * 1.2) * 0.18
            }
            protractorArm.position = CGPoint(x: -40, y: 2 + bob * 0.7)
            protractorArm.zRotation = 0.15 + sin(t * 2.2) * 0.08
            stylusArm.position = CGPoint(x: stylusX, y: 2 + bob * 0.7)
            stylusArm.zRotation = stylusRot
            leftLeg.zRotation = 0.24 + sin(t * 2.0) * 0.04
            rightLeg.zRotation = -0.24 - sin(t * 2.0) * 0.04
            let pulse = 1 + sin(t * 4.2) * 0.08
            core.setScale(coreBoost * pulse)
            coreInner.setScale(coreBoost * (1 + sin(t * 4.2) * 0.12))
            core.glowWidth = (phaseIndex >= 2 ? 7.5 : 4.0) + sin(t * 5) * 1.2
            eye.glowWidth = eyeGlow
            penTip.glowWidth = tipGlow
            rig.setScale(scaleAll)
        }
    }
}
