//
//  PlayerEntity.swift
//  Zelraria
//
//  The young Tinkerer-Hero: mossy green scout tunic, leather belt and boots,
//  detailed chestnut hair, expressive eyes and a copper Pick-Blade. The rig
//  is built from outlined SKShapeNodes with three shades per colour and a
//  three-segment cape that moves with every step. Animations: idle, run,
//  jump, fall, land, 3-hit attack combo, Spin-Mine, hurt and death.
//

import SpriteKit
import UIKit

final class PlayerEntity: SKSpriteNode {
    static let bodyRadius: CGFloat = 11
    static let moveSpeed: CGFloat = 158
    static let gravity: CGFloat = -1120
    static let jumpVelocity: CGFloat = 362

    private(set) var facing: CGVector = CGVector(dx: 1, dy: 0)
    private(set) var isSwinging = false
    private(set) var isInvulnerable = false
    private(set) var weaponTier = 1
    private(set) var velocityY: CGFloat = 0
    private(set) var isGrounded = true
    private(set) var isDead = false
    private(set) var isSpinning = false
    private(set) var isMoving = false

    // Movement feel: horizontal velocity smoothing, coyote time, jump buffering.
    private var horizontalVelocity: CGFloat = 0
    private var coyoteTimer: TimeInterval = 0
    private var jumpBufferTimer: TimeInterval = 0
    private var jumpCutApplied: Bool = false
    /// Set by the scene each frame from the jump button/stick state.
    var jumpHeld: Bool = false
    /// Attack input buffering timer (counts down in update).
    var attackBufferTimer: TimeInterval = 0

    /// Applies the saved avatar colours to the knight palette. Call before a
    /// PlayerEntity is built (on scene creation).
    static var faceIndex = 0

    static func applyLook(_ look: PlayerLook) {
        faceIndex = look.face
        let skin = look.skinColor
        Palette.skinMid = skin
        Palette.skinLight = skin.lighter(by: 0.16)
        Palette.skinDark = skin.darker(by: 0.18)
        let hair = look.hairColor
        Palette.hairMid = hair
        Palette.hairLight = hair.lighter(by: 0.14)
        Palette.hairDark = hair.darker(by: 0.32)
        let cloth = look.clothColor
        Palette.mossMid = cloth
        Palette.mossLight = cloth.lighter(by: 0.22)
        Palette.mossDark = cloth.darker(by: 0.36)
    }

    /// Queue a jump press for coyote/buffer handling.
    func requestJump() { jumpBufferTimer = 0.13 }
    /// Queue an attack press for input buffering.
    func requestAttack() { attackBufferTimer = 0.14 }

    /// Called when the hero lands after a jump, with the foot position.
    var onLand: ((CGPoint) -> Void)?

    // MARK: - Palette (three shades per colour)

    private enum Palette {
        static let ink = GameColors.ink
        // Tunic, skin and hair follow the avatar look in GameStateManager.
        static var mossMid = UIColor(red: 0.357, green: 0.549, blue: 0.286, alpha: 1)
        static var mossLight = UIColor(red: 0.565, green: 0.741, blue: 0.424, alpha: 1)
        static var mossDark = UIColor(red: 0.204, green: 0.345, blue: 0.196, alpha: 1)
        // Leather belt and boots
        static let leatherMid = UIColor(red: 0.580, green: 0.376, blue: 0.212, alpha: 1)
        static let leatherLight = UIColor(red: 0.788, green: 0.565, blue: 0.345, alpha: 1)
        static let leatherDark = UIColor(red: 0.345, green: 0.212, blue: 0.114, alpha: 1)
        // Skin
        static var skinMid = UIColor(red: 0.949, green: 0.769, blue: 0.596, alpha: 1)
        static var skinLight = UIColor(red: 1.0, green: 0.878, blue: 0.737, alpha: 1)
        static var skinDark = UIColor(red: 0.788, green: 0.580, blue: 0.416, alpha: 1)
        // Hair
        static var hairMid = UIColor(red: 0.420, green: 0.251, blue: 0.129, alpha: 1)
        static var hairLight = UIColor(red: 0.627, green: 0.400, blue: 0.216, alpha: 1)
        static var hairDark = UIColor(red: 0.265, green: 0.149, blue: 0.078, alpha: 1)
        // Gold buckle
        static let goldMid = UIColor(red: 0.949, green: 0.769, blue: 0.353, alpha: 1)
        static let goldLight = UIColor(red: 1.0, green: 0.925, blue: 0.639, alpha: 1)
        static let goldDark = UIColor(red: 0.616, green: 0.443, blue: 0.161, alpha: 1)
        // Wood + copper Pick-Blade
        static let woodMid = UIColor(red: 0.522, green: 0.353, blue: 0.204, alpha: 1)
        static let woodLight = UIColor(red: 0.702, green: 0.522, blue: 0.322, alpha: 1)
        static let woodDark = UIColor(red: 0.318, green: 0.204, blue: 0.114, alpha: 1)
        static let copperMid = UIColor(red: 0.867, green: 0.565, blue: 0.345, alpha: 1)
        static let copperLight = UIColor(red: 0.988, green: 0.757, blue: 0.549, alpha: 1)
        static let copperDark = UIColor(red: 0.549, green: 0.318, blue: 0.176, alpha: 1)
        // Eyes, cloth shading
        static let eyeWhite = UIColor(red: 0.972, green: 0.957, blue: 0.902, alpha: 1)
        static let irisMid = UIColor(red: 0.251, green: 0.463, blue: 0.302, alpha: 1)
        static let irisDark = UIColor(red: 0.102, green: 0.204, blue: 0.129, alpha: 1)
        static let clothLight = UIColor(red: 0.482, green: 0.404, blue: 0.275, alpha: 1)
        static let clothDark = UIColor(red: 0.282, green: 0.235, blue: 0.157, alpha: 1)
    }

    private enum AnimState {
        case idle, run, jump, fall, land, attack, spinMine, hurt, dead
    }

    // MARK: - Nodes

    private let shadow = SKShapeNode(ellipseOf: CGSize(width: 26, height: 8))
    private let rig = SKNode()
    private let bodyContainer = SKNode()
    private let capeRoot = SKNode()
    private var capeSegments: [SKShapeNode] = []
    private let legL = SKNode()
    private let legR = SKNode()
    private let torsoBase = SKShapeNode()
    private let backArm = SKNode()
    private let frontArm = SKNode()
    private let head = SKNode()
    private let eyeL = SKNode()
    private let eyeR = SKNode()
    private let lidL = SKShapeNode()
    private let lidR = SKShapeNode()
    private let browL = SKShapeNode()
    private let browR = SKShapeNode()
    private let mouth = SKShapeNode()
    private let weaponPivot = SKNode()
    private let blade = SKShapeNode()
    private let bladeHighlight = SKShapeNode()
    private let bladeShadow = SKShapeNode()
    private let bladeFerrule = SKShapeNode()
    private let bladeShaft = SKShapeNode()

    // MARK: - State

    private var animState: AnimState = .idle
    private var animTime: CGFloat = 0
    private var knockback = CGVector.zero
    private var facingSign: CGFloat = 1
    private var landTimer: CGFloat = 0
    private var hurtTimer: CGFloat = 0
    private var spinTimer: CGFloat = 0
    private var spinDuration: CGFloat = 0.52
    private var deathTimer: CGFloat = 0
    private static let deathDuration: CGFloat = 0.85
    private var blinkClock: CGFloat = 0
    private var blinkNext: CGFloat = 2.4
    private var blinkTimer: CGFloat = 0
    private var baseTorsoColor: UIColor = Palette.mossMid

    // MARK: - Init

    init() {
        super.init(texture: nil, color: .clear, size: CGSize(width: 34, height: 44))
        zPosition = 10
        name = "player"
        buildVisuals()
        buildPhysics()
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("PlayerEntity is created in code only.")
    }

    // MARK: - Shape helpers

    private func makeShape(_ path: CGPath, fill: UIColor, lineWidth: CGFloat = 1.5,
                           stroke: UIColor = Palette.ink, z: CGFloat = 0) -> SKShapeNode {
        let node = SKShapeNode(path: path)
        node.fillColor = fill
        node.strokeColor = stroke
        node.lineWidth = lineWidth
        node.lineJoin = .round
        node.lineCap = .round
        node.zPosition = z
        node.isAntialiased = true
        return node
    }

    private func roundedRect(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
        UIBezierPath(roundedRect: rect, cornerRadius: radius).cgPath
    }

    private func ellipse(_ rect: CGRect) -> CGPath {
        CGPath(ellipseIn: rect, transform: nil)
    }

    private func polygon(_ points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        path.closeSubpath()
        return path
    }

    private func shade(_ color: UIColor, _ delta: CGFloat) -> UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard color.getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return color }
        return UIColor(hue: h,
                       saturation: max(0, min(1, s + delta * 0.18)),
                       brightness: max(0, min(1, b + delta)),
                       alpha: a)
    }

    // MARK: - Visual rig

    private func buildVisuals() {
        shadow.fillColor = UIColor.black.withAlphaComponent(0.30)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -17)
        shadow.zPosition = -2
        addChild(shadow)

        rig.zPosition = 0
        addChild(rig)
        rig.addChild(bodyContainer)

        buildCape()
        buildLegs()
        buildTorso()
        buildArms()
        buildHead()
        buildWeapon()

        bodyContainer.xScale = 1
    }

    private func buildCape() {
        capeRoot.position = CGPoint(x: 0, y: 8)
        capeRoot.zPosition = -4
        bodyContainer.addChild(capeRoot)

        // Three overlapping cloth segments: dark inner, mid body, light hem.
        let colors: [(fill: UIColor, hem: UIColor)] = [
            (Palette.mossDark, Palette.mossLight),
            (shade(Palette.mossDark, 0.06), Palette.mossLight),
            (Palette.mossMid, Palette.mossLight)
        ]
        var parent: SKNode = capeRoot
        for index in 0..<3 {
            let segment = SKShapeNode()
            let path = CGMutablePath()
            let width: CGFloat = 6.4 - CGFloat(index) * 0.5
            let drop: CGFloat = 8.4
            path.move(to: CGPoint(x: -width, y: 0))
            path.addQuadCurve(to: CGPoint(x: -width * 0.86, y: -drop),
                              control: CGPoint(x: -width * 1.15, y: -drop * 0.5))
            path.addQuadCurve(to: CGPoint(x: 0, y: -drop - 1.6),
                              control: CGPoint(x: -width * 0.45, y: -drop - 1.8))
            path.addQuadCurve(to: CGPoint(x: width * 0.86, y: -drop),
                              control: CGPoint(x: width * 0.45, y: -drop - 1.8))
            path.addQuadCurve(to: CGPoint(x: width, y: 0),
                              control: CGPoint(x: width * 1.15, y: -drop * 0.5))
            path.closeSubpath()
            segment.path = path
            segment.fillColor = colors[index].fill
            segment.strokeColor = Palette.ink
            segment.lineWidth = 1.35
            segment.lineJoin = .round
            segment.zPosition = CGFloat(-index)
            segment.position = index == 0 ? .zero : CGPoint(x: 0, y: -6.6)
            segment.xScale = index == 0 ? 1 : 0.93
            parent.addChild(segment)
            capeSegments.append(segment)
            parent = segment

            // Light hem stripe gives the cloth a third visible shade.
            if index == 2 {
                let hem = SKShapeNode(path: roundedRect(CGRect(x: -width * 0.62, y: -drop - 1.0, width: width * 1.24, height: 1.9), 0.9))
                hem.fillColor = colors[index].hem
                hem.strokeColor = .clear
                hem.zPosition = 0.5
                segment.addChild(hem)
            }
        }
    }

    private func buildLegs() {
        for (node, x) in [(legL, CGFloat(-4.6)), (legR, CGFloat(4.6))] {
            node.position = CGPoint(x: x, y: -2.5)
            node.zPosition = 0
            bodyContainer.addChild(node)

            let trouser = makeShape(roundedRect(CGRect(x: -3.0, y: -8.5, width: 6.0, height: 10.0), 2.2),
                                    fill: x < 0 ? Palette.clothDark : Palette.clothLight,
                                    lineWidth: 1.3)
            node.addChild(trouser)

            // Boot: shaft, lighter cuff, dark sole and a rounded toe.
            let boot = SKNode()
            boot.position = CGPoint(x: 0, y: -8.6)
            node.addChild(boot)

            let shaft = makeShape(roundedRect(CGRect(x: -3.6, y: -3.8, width: 7.2, height: 7.6), 2.1),
                                  fill: Palette.leatherMid, lineWidth: 1.4)
            boot.addChild(shaft)
            let cuff = SKShapeNode(path: roundedRect(CGRect(x: -3.6, y: 2.0, width: 7.2, height: 2.0), 0.9))
            cuff.fillColor = Palette.leatherLight
            cuff.strokeColor = .clear
            boot.addChild(cuff)
            let toe = makeShape(roundedRect(CGRect(x: -4.0, y: -6.2, width: 8.6, height: 3.6), 1.7),
                                fill: Palette.leatherMid, lineWidth: 1.3)
            toe.position.x = x < 0 ? -0.6 : 0.6
            boot.addChild(toe)
            let sole = SKShapeNode(path: roundedRect(CGRect(x: -3.8, y: -7.2, width: 8.4, height: 1.7), 0.8))
            sole.fillColor = Palette.leatherDark
            sole.strokeColor = .clear
            sole.position.x = toe.position.x
            boot.addChild(sole)
            let buckle = SKShapeNode(path: roundedRect(CGRect(x: -1.1, y: -1.4, width: 2.2, height: 2.2), 0.5))
            buckle.fillColor = Palette.goldMid
            buckle.strokeColor = Palette.goldDark
            buckle.lineWidth = 0.6
            boot.addChild(buckle)
        }
    }

    private func buildTorso() {
        let torso = SKNode()
        torso.position = CGPoint(x: 0, y: 2)
        torso.zPosition = 1
        bodyContainer.addChild(torso)

        // Tunic silhouette: shoulders, fitted waist, flared scout skirt.
        let basePath = CGMutablePath()
        basePath.move(to: CGPoint(x: -7.6, y: 8.2))
        basePath.addQuadCurve(to: CGPoint(x: 0, y: 9.6), control: CGPoint(x: -3.6, y: 9.4))
        basePath.addQuadCurve(to: CGPoint(x: 7.6, y: 8.2), control: CGPoint(x: 3.6, y: 9.4))
        basePath.addQuadCurve(to: CGPoint(x: 6.2, y: -4.4), control: CGPoint(x: 7.4, y: 2.0))
        basePath.addLine(to: CGPoint(x: 8.2, y: -8.2))
        basePath.addQuadCurve(to: CGPoint(x: 0, y: -9.6), control: CGPoint(x: 4.4, y: -10.2))
        basePath.addQuadCurve(to: CGPoint(x: -8.2, y: -8.2), control: CGPoint(x: -4.4, y: -10.2))
        basePath.addLine(to: CGPoint(x: -6.2, y: -4.4))
        basePath.addQuadCurve(to: CGPoint(x: -7.6, y: 8.2), control: CGPoint(x: -7.4, y: 2.0))
        basePath.closeSubpath()
        torsoBase.path = basePath
        torsoBase.fillColor = Palette.mossMid
        torsoBase.strokeColor = Palette.ink
        torsoBase.lineWidth = 1.6
        torsoBase.lineJoin = .round
        torso.addChild(torsoBase)
        baseTorsoColor = Palette.mossMid

        // Shade 2: lit shoulder/chest. Shade 3: shadow down the right side and hem.
        let lit = CGMutablePath()
        lit.move(to: CGPoint(x: -6.4, y: 7.2))
        lit.addQuadCurve(to: CGPoint(x: -0.6, y: 8.4), control: CGPoint(x: -3.4, y: 8.6))
        lit.addQuadCurve(to: CGPoint(x: -1.6, y: 0.6), control: CGPoint(x: -2.2, y: 4.4))
        lit.addQuadCurve(to: CGPoint(x: -5.0, y: 0.2), control: CGPoint(x: -3.4, y: 0.4))
        lit.closeSubpath()
        let litNode = SKShapeNode(path: lit)
        litNode.fillColor = Palette.mossLight
        litNode.strokeColor = .clear
        litNode.alpha = 0.85
        torso.addChild(litNode)

        let shadowPath = CGMutablePath()
        shadowPath.move(to: CGPoint(x: 6.6, y: 6.6))
        shadowPath.addQuadCurve(to: CGPoint(x: 5.8, y: -4.2), control: CGPoint(x: 6.8, y: 1.0))
        shadowPath.addLine(to: CGPoint(x: 7.6, y: -8.0))
        shadowPath.addQuadCurve(to: CGPoint(x: 2.2, y: -8.9), control: CGPoint(x: 5.0, y: -9.2))
        shadowPath.addQuadCurve(to: CGPoint(x: 3.0, y: 2.4), control: CGPoint(x: 3.6, y: -3.0))
        shadowPath.closeSubpath()
        let shadowNode = SKShapeNode(path: shadowPath)
        shadowNode.fillColor = Palette.mossDark
        shadowNode.strokeColor = .clear
        shadowNode.alpha = 0.85
        torso.addChild(shadowNode)

        // Hem highlight stitch.
        let hem = SKShapeNode(path: roundedRect(CGRect(x: -6.4, y: -8.4, width: 12.8, height: 1.5), 0.7))
        hem.fillColor = Palette.mossLight
        hem.strokeColor = .clear
        hem.alpha = 0.6
        torso.addChild(hem)

        // Leather belt with highlight, shadow and a three-shade gold buckle.
        let belt = makeShape(roundedRect(CGRect(x: -6.8, y: -5.2, width: 13.6, height: 3.6), 1.2),
                             fill: Palette.leatherMid, lineWidth: 1.3)
        torso.addChild(belt)
        let beltLight = SKShapeNode(path: roundedRect(CGRect(x: -6.2, y: -2.5, width: 12.4, height: 0.9), 0.4))
        beltLight.fillColor = Palette.leatherLight
        beltLight.strokeColor = .clear
        torso.addChild(beltLight)
        let beltDark = SKShapeNode(path: roundedRect(CGRect(x: -6.2, y: -5.0, width: 12.4, height: 0.8), 0.4))
        beltDark.fillColor = Palette.leatherDark
        beltDark.strokeColor = .clear
        torso.addChild(beltDark)

        let buckle = makeShape(roundedRect(CGRect(x: -2.4, y: -5.6, width: 4.8, height: 4.4), 1.0),
                               fill: Palette.goldMid, lineWidth: 1.1)
        buckle.zPosition = 1
        torso.addChild(buckle)
        let buckleLight = SKShapeNode(path: roundedRect(CGRect(x: -1.8, y: -1.7, width: 3.6, height: 1.2), 0.5))
        buckleLight.fillColor = Palette.goldLight
        buckleLight.strokeColor = .clear
        buckle.addChild(buckleLight)
        let buckleDark = SKShapeNode(path: roundedRect(CGRect(x: -1.8, y: -4.9, width: 3.6, height: 0.9), 0.4))
        buckleDark.fillColor = Palette.goldDark
        buckleDark.strokeColor = .clear
        buckle.addChild(buckleDark)

        // Scout satchel strap across the chest.
        let strap = makeShape(roundedRect(CGRect(x: -7.2, y: 3.2, width: 14.4, height: 2.2), 1.0),
                              fill: Palette.leatherDark, lineWidth: 1.0)
        strap.zRotation = -0.62
        strap.zPosition = 0.6
        torso.addChild(strap)
        let strapLight = SKShapeNode(path: roundedRect(CGRect(x: -6.6, y: 0.7, width: 13.2, height: 0.8), 0.4))
        strapLight.fillColor = Palette.leatherLight
        strapLight.strokeColor = .clear
        strapLight.alpha = 0.8
        strap.addChild(strapLight)

        // Moss-green collar.
        let collar = makeShape(roundedRect(CGRect(x: -5.2, y: 7.4, width: 10.4, height: 2.8), 1.3),
                               fill: Palette.mossDark, lineWidth: 1.2)
        collar.zPosition = 0.8
        torso.addChild(collar)
    }

    private func buildArms() {
        backArm.position = CGPoint(x: -8.0, y: 5.4)
        backArm.zRotation = 0.14
        backArm.zPosition = -2
        backArm.addChild(makeArmVisual(mirrored: true))
        bodyContainer.addChild(backArm)

        frontArm.position = CGPoint(x: 8.0, y: 5.4)
        frontArm.zRotation = -0.14
        frontArm.zPosition = 2
        frontArm.addChild(makeArmVisual(mirrored: false))
        bodyContainer.addChild(frontArm)
    }

    /// Arm drawn around its shoulder pivot.
    private func makeArmVisual(mirrored: Bool) -> SKNode {
        let arm = SKNode()
        let sleeve = makeShape(roundedRect(CGRect(x: -2.6, y: -6.8, width: 5.2, height: 9.0), 2.3),
                               fill: mirrored ? Palette.mossDark : Palette.mossMid, lineWidth: 1.4)
        arm.addChild(sleeve)
        let sleeveLight = SKShapeNode(path: roundedRect(CGRect(x: -1.9, y: -5.6, width: 1.5, height: 6.2), 0.7))
        sleeveLight.fillColor = Palette.mossLight
        sleeveLight.strokeColor = .clear
        sleeveLight.alpha = 0.75
        arm.addChild(sleeveLight)
        let bracer = makeShape(roundedRect(CGRect(x: -2.8, y: -8.6, width: 5.6, height: 2.6), 1.0),
                               fill: Palette.leatherMid, lineWidth: 1.1)
        arm.addChild(bracer)
        let hand = makeShape(ellipse(CGRect(x: -2.6, y: -12.4, width: 5.2, height: 5.0)),
                             fill: Palette.skinMid, lineWidth: 1.3)
        arm.addChild(hand)
        let handShade = SKShapeNode(path: ellipse(CGRect(x: -1.4, y: -12.0, width: 1.6, height: 3.4)))
        handShade.fillColor = Palette.skinDark
        handShade.strokeColor = .clear
        handShade.alpha = 0.7
        arm.addChild(handShade)
        return arm
    }

    private func buildHead() {
        head.position = CGPoint(x: 0, y: 12.6)
        head.zPosition = 3
        bodyContainer.addChild(head)

        // Neck
        let neck = makeShape(roundedRect(CGRect(x: -2.6, y: -6.6, width: 5.2, height: 4.2), 1.4),
                             fill: Palette.skinDark, lineWidth: 1.2)
        neck.zPosition = -1
        head.addChild(neck)

        // Back hair mass
        let backHair = makeShape(roundedRect(CGRect(x: -8.4, y: -4.2, width: 16.8, height: 13.4), 6.0),
                                 fill: Palette.hairDark, lineWidth: 1.6)
        backHair.zPosition = -0.5
        head.addChild(backHair)

        // Face
        let face = makeShape(roundedRect(CGRect(x: -6.6, y: -4.6, width: 13.2, height: 10.6), 4.8),
                             fill: Palette.skinMid, lineWidth: 1.5)
        head.addChild(face)
        // Face light + shadow (three skin shades)
        let faceLight = SKShapeNode(path: ellipse(CGRect(x: -4.8, y: 0.4, width: 5.2, height: 4.0)))
        faceLight.fillColor = Palette.skinLight
        faceLight.strokeColor = .clear
        faceLight.alpha = 0.75
        head.addChild(faceLight)
        let faceShade = SKShapeNode(path: roundedRect(CGRect(x: 3.0, y: -4.0, width: 3.2, height: 8.6), 1.5))
        faceShade.fillColor = Palette.skinDark
        faceShade.strokeColor = .clear
        faceShade.alpha = 0.55
        head.addChild(faceShade)
        // Ear
        let ear = makeShape(ellipse(CGRect(x: -8.0, y: -1.4, width: 3.0, height: 3.8)),
                            fill: Palette.skinMid, lineWidth: 1.2)
        head.addChild(ear)

        // Detailed hair: crown, swept fringe tufts and highlights.
        let crownPath = CGMutablePath()
        crownPath.move(to: CGPoint(x: -8.2, y: 2.6))
        crownPath.addQuadCurve(to: CGPoint(x: -5.6, y: 6.6), control: CGPoint(x: -8.6, y: 5.6))
        crownPath.addLine(to: CGPoint(x: -4.4, y: 8.4))
        crownPath.addLine(to: CGPoint(x: -2.2, y: 6.4))
        crownPath.addLine(to: CGPoint(x: 0.2, y: 9.0))
        crownPath.addLine(to: CGPoint(x: 2.2, y: 6.5))
        crownPath.addLine(to: CGPoint(x: 5.4, y: 8.0))
        crownPath.addQuadCurve(to: CGPoint(x: 8.2, y: 2.8), control: CGPoint(x: 8.8, y: 5.8))
        crownPath.addQuadCurve(to: CGPoint(x: 3.6, y: 4.6), control: CGPoint(x: 6.4, y: 4.2))
        crownPath.addLine(to: CGPoint(x: 1.8, y: 3.0))
        crownPath.addLine(to: CGPoint(x: 0.2, y: 4.8))
        crownPath.addLine(to: CGPoint(x: -2.6, y: 3.1))
        crownPath.addLine(to: CGPoint(x: -4.6, y: 4.9))
        crownPath.addQuadCurve(to: CGPoint(x: -8.2, y: 2.6), control: CGPoint(x: -6.2, y: 3.4))
        crownPath.closeSubpath()
        let crown = makeShape(crownPath, fill: Palette.hairMid, lineWidth: 1.5)
        head.addChild(crown)

        let hairLight = SKShapeNode(path: polygon([
            CGPoint(x: -5.4, y: 5.6), CGPoint(x: -3.4, y: 7.0), CGPoint(x: -1.6, y: 5.6),
            CGPoint(x: -2.8, y: 5.0)
        ]))
        hairLight.fillColor = Palette.hairLight
        hairLight.strokeColor = .clear
        head.addChild(hairLight)
        let hairLight2 = SKShapeNode(path: polygon([
            CGPoint(x: 1.4, y: 6.0), CGPoint(x: 2.6, y: 7.0), CGPoint(x: 4.2, y: 5.8), CGPoint(x: 2.6, y: 5.4)
        ]))
        hairLight2.fillColor = Palette.hairLight
        hairLight2.strokeColor = .clear
        hairLight2.alpha = 0.9
        head.addChild(hairLight2)
        let hairShade = SKShapeNode(path: roundedRect(CGRect(x: 4.6, y: 0.0, width: 2.6, height: 5.2), 1.2))
        hairShade.fillColor = Palette.hairDark
        hairShade.strokeColor = .clear
        head.addChild(hairShade)
        // Sideburn
        let sideburn = makeShape(roundedRect(CGRect(x: 5.0, y: -1.6, width: 2.2, height: 4.8), 1.0),
                                 fill: Palette.hairMid, lineWidth: 1.1)
        head.addChild(sideburn)

        // Eyes: white, coloured iris, dark pupil and a bright glint.
        for (eye, x) in [(eyeL, CGFloat(-3.1)), (eyeR, CGFloat(3.1))] {
            eye.position = CGPoint(x: x, y: 0.4)
            head.addChild(eye)

            let white = makeShape(ellipse(CGRect(x: -1.75, y: -2.1, width: 3.5, height: 4.2)),
                                  fill: Palette.eyeWhite, lineWidth: 1.0)
            eye.addChild(white)
            let iris = SKShapeNode(path: ellipse(CGRect(x: -1.15, y: -1.5, width: 2.3, height: 2.6)))
            iris.fillColor = Palette.irisMid
            iris.strokeColor = Palette.irisDark
            iris.lineWidth = 0.5
            eye.addChild(iris)
            let pupil = SKShapeNode(path: ellipse(CGRect(x: -0.55, y: -0.8, width: 1.1, height: 1.3)))
            pupil.fillColor = Palette.irisDark
            pupil.strokeColor = .clear
            eye.addChild(pupil)
            let glint = SKShapeNode(path: ellipse(CGRect(x: -0.9, y: 0.3, width: 0.95, height: 0.95)))
            glint.fillColor = .white
            glint.strokeColor = .clear
            eye.addChild(glint)
        }

        // Closed-eye lids (hidden until blinking or hurt/dead).
        for (lid, x) in [(lidL, CGFloat(-3.1)), (lidR, CGFloat(3.1))] {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -1.7, y: -0.3))
            path.addQuadCurve(to: CGPoint(x: 1.7, y: -0.3), control: CGPoint(x: 0, y: -1.5))
            lid.path = path
            lid.strokeColor = Palette.ink
            lid.lineWidth = 1.2
            lid.lineCap = .round
            lid.fillColor = .clear
            lid.position = CGPoint(x: x, y: 0.4)
            lid.zPosition = 1
            lid.isHidden = true
            head.addChild(lid)
        }

        // Eyebrows
        for (brow, x) in [(browL, CGFloat(-3.1)), (browR, CGFloat(3.1))] {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -1.9, y: 0))
            path.addLine(to: CGPoint(x: 1.9, y: 0))
            brow.path = path
            brow.strokeColor = Palette.hairDark
            brow.lineWidth = 1.15
            brow.lineCap = .round
            brow.position = CGPoint(x: x, y: 3.7)
            brow.zPosition = 1
            head.addChild(brow)
        }

        // Mouth
        mouth.strokeColor = UIColor(red: 0.36, green: 0.18, blue: 0.14, alpha: 1)
        mouth.lineWidth = 1.0
        mouth.lineCap = .round
        mouth.fillColor = .clear
        mouth.position = CGPoint(x: 0, y: -2.4)
        mouth.zPosition = 1
        head.addChild(mouth)
        setMouth(.calm)

        // Face detail chosen in the avatar editor (scar on the brow).
        if PlayerEntity.faceIndex == 3 {
            let scar = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 4.6, y: 5.4))
            path.addLine(to: CGPoint(x: 2.6, y: 0.2))
            scar.path = path
            scar.strokeColor = Palette.skinLight
            scar.lineWidth = 0.9
            scar.lineCap = .round
            scar.zPosition = 1
            head.addChild(scar)
        }
    }

    private enum MouthStyle { case calm, shout, hurt, dead }

    private func setMouth(_ style: MouthStyle) {
        let path = CGMutablePath()
        switch style {
        case .calm:
            path.move(to: CGPoint(x: -1.4, y: 0.3))
            path.addQuadCurve(to: CGPoint(x: 1.4, y: 0.3), control: CGPoint(x: 0, y: -0.8))
            mouth.fillColor = .clear
        case .shout:
            path.addEllipse(in: CGRect(x: -1.5, y: -1.1, width: 3.0, height: 2.3))
            mouth.fillColor = UIColor(red: 0.28, green: 0.11, blue: 0.10, alpha: 1)
        case .hurt:
            path.move(to: CGPoint(x: -1.5, y: -0.4))
            path.addQuadCurve(to: CGPoint(x: 1.5, y: -0.4), control: CGPoint(x: 0, y: 0.7))
            mouth.fillColor = .clear
        case .dead:
            path.move(to: CGPoint(x: -1.3, y: 0))
            path.addLine(to: CGPoint(x: 1.3, y: 0))
            mouth.fillColor = .clear
        }
        mouth.path = path
    }

    private func buildWeapon() {
        weaponPivot.zPosition = 4
        rig.addChild(weaponPivot)

        // Shaft (wood with a highlight strip and leather grip bands).
        bladeShaft.path = roundedRect(CGRect(x: -2.1, y: -3.0, width: 4.2, height: 30.0), 1.6)
        bladeShaft.fillColor = Palette.woodMid
        bladeShaft.strokeColor = Palette.ink
        bladeShaft.lineWidth = 1.4
        weaponPivot.addChild(bladeShaft)
        let shaftLight = SKShapeNode(path: roundedRect(CGRect(x: -1.6, y: -1.6, width: 1.2, height: 26.5), 0.5))
        shaftLight.fillColor = Palette.woodLight
        shaftLight.strokeColor = .clear
        shaftLight.alpha = 0.85
        weaponPivot.addChild(shaftLight)
        for y in [CGFloat(3.0), 6.4, 9.0] {
            let wrap = SKShapeNode(path: roundedRect(CGRect(x: -2.4, y: y, width: 4.8, height: 1.5), 0.6))
            wrap.fillColor = Palette.leatherDark
            wrap.strokeColor = .clear
            weaponPivot.addChild(wrap)
        }
        let pommel = makeShape(roundedRect(CGRect(x: -2.8, y: -3.8, width: 5.6, height: 2.6), 1.1),
                               fill: Palette.copperDark, lineWidth: 1.2)
        weaponPivot.addChild(pommel)

        // Copper pick head: curved pick spike one side, axe-like blade the other.
        let headPath = CGMutablePath()
        headPath.move(to: CGPoint(x: -2.0, y: 30.2))
        headPath.addQuadCurve(to: CGPoint(x: -15.4, y: 22.2), control: CGPoint(x: -12.4, y: 30.2))
        headPath.addQuadCurve(to: CGPoint(x: -14.4, y: 19.6), control: CGPoint(x: -16.4, y: 20.8))
        headPath.addQuadCurve(to: CGPoint(x: -2.0, y: 23.6), control: CGPoint(x: -9.0, y: 21.6))
        headPath.addLine(to: CGPoint(x: 2.0, y: 23.6))
        headPath.addQuadCurve(to: CGPoint(x: 13.8, y: 19.4), control: CGPoint(x: 8.4, y: 21.2))
        headPath.addQuadCurve(to: CGPoint(x: 13.0, y: 23.4), control: CGPoint(x: 14.8, y: 21.4))
        headPath.addQuadCurve(to: CGPoint(x: 2.0, y: 30.2), control: CGPoint(x: 8.8, y: 28.6))
        headPath.closeSubpath()
        blade.path = headPath
        blade.fillColor = Palette.copperMid
        blade.strokeColor = Palette.ink
        blade.lineWidth = 1.4
        blade.lineJoin = .round
        weaponPivot.addChild(blade)

        let hiPath = CGMutablePath()
        hiPath.move(to: CGPoint(x: -10.8, y: 27.4))
        hiPath.addQuadCurve(to: CGPoint(x: -2.2, y: 29.0), control: CGPoint(x: -6.4, y: 29.2))
        hiPath.addLine(to: CGPoint(x: 2.2, y: 29.0))
        hiPath.addQuadCurve(to: CGPoint(x: 9.6, y: 26.4), control: CGPoint(x: 6.0, y: 28.0))
        hiPath.addQuadCurve(to: CGPoint(x: 1.8, y: 27.2), control: CGPoint(x: 5.6, y: 27.4))
        hiPath.addLine(to: CGPoint(x: -2.0, y: 27.2))
        hiPath.closeSubpath()
        bladeHighlight.path = hiPath
        bladeHighlight.fillColor = Palette.copperLight
        bladeHighlight.strokeColor = .clear
        weaponPivot.addChild(bladeHighlight)

        let loPath = CGMutablePath()
        loPath.move(to: CGPoint(x: -13.0, y: 21.4))
        loPath.addQuadCurve(to: CGPoint(x: -2.0, y: 24.4), control: CGPoint(x: -8.0, y: 22.4))
        loPath.addLine(to: CGPoint(x: 2.0, y: 24.4))
        loPath.addQuadCurve(to: CGPoint(x: 12.2, y: 21.0), control: CGPoint(x: 7.6, y: 22.2))
        loPath.addQuadCurve(to: CGPoint(x: 2.0, y: 25.6), control: CGPoint(x: 7.0, y: 24.0))
        loPath.addLine(to: CGPoint(x: -2.0, y: 25.6))
        loPath.closeSubpath()
        bladeShadow.path = loPath
        bladeShadow.fillColor = Palette.copperDark
        bladeShadow.strokeColor = .clear
        weaponPivot.addChild(bladeShadow)

        // Copper ferrule joining head to shaft.
        bladeFerrule.path = roundedRect(CGRect(x: -2.9, y: 21.4, width: 5.8, height: 3.4), 1.2)
        bladeFerrule.fillColor = Palette.copperDark
        bladeFerrule.strokeColor = Palette.ink
        bladeFerrule.lineWidth = 1.1
        weaponPivot.addChild(bladeFerrule)
        let ferruleLight = SKShapeNode(path: roundedRect(CGRect(x: -2.2, y: 23.2, width: 4.4, height: 1.0), 0.4))
        ferruleLight.fillColor = Palette.copperLight
        ferruleLight.strokeColor = .clear
        weaponPivot.addChild(ferruleLight)

        setWeaponTier(1)
        updateWeaponPose()
    }

    func setWeaponTier(_ tier: Int) {
        weaponTier = tier
        // Pick-Blade evolution colours: copper, iron, sunstone, obsidian,
        // mythril, astral and true master.
        let palette: [(fill: UIColor, stroke: UIColor)] = [
            (Palette.copperMid, Palette.copperDark),
            (UIColor(red: 0.851, green: 0.898, blue: 0.949, alpha: 1), UIColor(red: 0.475, green: 0.565, blue: 0.663, alpha: 1)),
            (UIColor(red: 1.0, green: 0.8, blue: 0.42, alpha: 1), UIColor(red: 0.85, green: 0.52, blue: 0.16, alpha: 1)),
            (UIColor(red: 0.56, green: 0.44, blue: 0.76, alpha: 1), UIColor(red: 0.30, green: 0.22, blue: 0.44, alpha: 1)),
            (UIColor(red: 0.46, green: 0.9, blue: 0.84, alpha: 1), UIColor(red: 0.2, green: 0.62, blue: 0.58, alpha: 1)),
            (UIColor(red: 0.74, green: 0.85, blue: 1.0, alpha: 1), UIColor(red: 0.45, green: 0.6, blue: 0.92, alpha: 1)),
            (UIColor(red: 1.0, green: 0.86, blue: 0.48, alpha: 1), UIColor(red: 0.92, green: 0.42, blue: 0.28, alpha: 1))
        ]
        let colors = palette[max(0, min(palette.count - 1, tier - 1))]
        blade.fillColor = colors.fill
        blade.strokeColor = Palette.ink
        blade.lineWidth = tier >= 5 ? 1.6 : 1.4
        blade.glowWidth = tier >= 7 ? 2.0 : 0
        bladeHighlight.fillColor = shade(colors.fill, 0.2)
        bladeShadow.fillColor = shade(colors.fill, -0.2)
        bladeFerrule.fillColor = colors.stroke
        bladeFerrule.strokeColor = Palette.ink
    }

    private func buildPhysics() {
        let body = SKPhysicsBody(circleOfRadius: Self.bodyRadius)
        body.isDynamic = true
        body.affectedByGravity = false
        body.allowsRotation = false
        body.friction = 0
        body.restitution = 0
        body.linearDamping = 1
        body.velocity = .zero
        body.categoryBitMask = PhysicsCategory.player
        body.collisionBitMask = 0
        body.contactTestBitMask = PhysicsCategory.enemy | PhysicsCategory.enemyAttack
        body.usesPreciseCollisionDetection = false
        physicsBody = body
    }

    // MARK: - Movement, jump and gravity

    func isStandingOnGround(world: WorldGenerator) -> Bool {
        world.collides(center: CGPoint(x: position.x, y: position.y - (Self.bodyRadius + 1.0)),
                       radius: Self.bodyRadius - 2.0)
    }

    /// A/Cross (and the on-screen JUMP button). Honours coyote time.
    @discardableResult
    func jump() -> Bool {
        guard (isGrounded || coyoteTimer > 0), !isDead, spinTimer <= 0, hurtTimer <= 0 else { return false }
        velocityY = Self.jumpVelocity
        isGrounded = false
        coyoteTimer = 0
        jumpBufferTimer = 0
        jumpCutApplied = false
        landTimer = 0
        return true
    }

    func update(dt: TimeInterval, input: CGVector, world: WorldGenerator,
                speedMultiplier: CGFloat = 1, aim: CGVector = .zero) {
        let step = CGFloat(dt)
        animTime += step

        if isDead {
            updateDeathAnimation(step)
            return
        }

        if hurtTimer > 0 { hurtTimer = max(0, hurtTimer - step) }
        if landTimer > 0 { landTimer = max(0, landTimer - step) }
        if jumpBufferTimer > 0 { jumpBufferTimer = max(0, jumpBufferTimer - step) }
        if attackBufferTimer > 0 { attackBufferTimer = max(0, attackBufferTimer - step) }
        if isGrounded { coyoteTimer = 0.12 } else { coyoteTimer = max(0, coyoteTimer - step) }

        let magnitude = min(1, input.length)
        let direction = magnitude > 0.12 ? input.normalized : .zero

        if aim.length > 0.25 {
            facing = aim.normalized
        } else if magnitude > 0.12 && spinTimer <= 0 {
            facing = direction
        }
        if abs(facing.dx) > 0.15 {
            facingSign = facing.dx < 0 ? -1 : 1
        }

        // Consume buffered jump press when grounded or within coyote time.
        if jumpBufferTimer > 0 && !isDead && spinTimer <= 0 && hurtTimer <= 0 {
            if isGrounded || coyoteTimer > 0 {
                if jump() { jumpBufferTimer = 0 }
            }
        }

        // Variable jump height: cut the arc when the button is released early.
        if !jumpHeld && !isGrounded && velocityY > 0 && !jumpCutApplied {
            velocityY *= 0.45
            jumpCutApplied = true
        }
        if isGrounded { jumpCutApplied = false }

        // Movement control is reduced while spinning or reeling from a hit.
        let control: CGFloat = spinTimer > 0 ? 0.3 : (hurtTimer > 0 ? 0.35 : 1)
        let targetSpeed = Self.moveSpeed * max(0.2, speedMultiplier) * control
        let targetVX = direction.dx * targetSpeed * magnitude
        // Smooth acceleration / quick stop and turn.
        let accel: CGFloat = direction.dx == 0 ? 3400 : (abs(horizontalVelocity) > 0.1 && (horizontalVelocity > 0) != (targetVX > 0) ? 4200 : 2600)
        let maxDelta = accel * step
        let diff = targetVX - horizontalVelocity
        horizontalVelocity += max(-maxDelta, min(maxDelta, diff))
        if abs(horizontalVelocity) < 0.5 && targetVX == 0 { horizontalVelocity = 0 }
        let dx = (horizontalVelocity + knockback.dx) * step

        // Vertical velocity: jump arc and gravity.
        if !isGrounded || velocityY > 0 {
            velocityY = max(-660, velocityY + Self.gravity * step)
        }
        let dy = (velocityY + knockback.dy) * step

        let before = position
        position = world.resolveMove(from: position, delta: CGVector(dx: dx, dy: dy), radius: Self.bodyRadius)

        if velocityY <= 0 {
            let blockedBelow = dy < -0.0001 && (position.y - before.y) > dy + 0.001
            if blockedBelow {
                if !isGrounded && velocityY < -150 {
                    landTimer = 0.16
                    onLand?(CGPoint(x: position.x, y: position.y - Self.bodyRadius - 1))
                }
                velocityY = 0
                isGrounded = true
            } else if isGrounded && !isStandingOnGround(world: world) {
                isGrounded = false
            }
        } else {
            isGrounded = false
        }

        let decay = CGFloat(exp(-9.0 * dt))
        knockback.dx *= decay
        knockback.dy *= decay
        if abs(knockback.dx) < 2 { knockback.dx = 0 }
        if abs(knockback.dy) < 2 { knockback.dy = 0 }

        isMoving = magnitude > 0.12 && spinTimer <= 0 && hurtTimer <= 0

        if spinTimer > 0 {
            spinTimer = max(0, spinTimer - step)
            if spinTimer == 0 { isSpinning = false }
        }

        updateAnimState(moving: isMoving)
        updateWeaponPose()
        animateRig(step)
        physicsBody?.velocity = .zero
    }

    private func updateAnimState(moving: Bool) {
        if hurtTimer > 0 {
            animState = .hurt
        } else if spinTimer > 0 {
            animState = .spinMine
        } else if isSwinging {
            animState = .attack
        } else if !isGrounded {
            animState = velocityY > 20 ? .jump : .fall
        } else if landTimer > 0 {
            animState = .land
        } else if moving {
            animState = .run
        } else {
            animState = .idle
        }
    }

    private func updateWeaponPose() {
        guard !isSwinging, spinTimer <= 0 else { return }
        let base = atan2(facing.dy, facing.dx) - .pi / 2
        weaponPivot.zRotation = base
        weaponPivot.zPosition = facing.dy > 0.25 ? -1 : 4
    }

    func applyKnockback(_ impulse: CGVector) {
        knockback = knockback + impulse
    }

    /// Points the hero (and the Pick-Blade) at a direction. Used by the
    /// right stick and the capture harness.
    func face(_ direction: CGVector) {
        guard direction.length > 0.01 else { return }
        facing = direction.normalized
        if abs(facing.dx) > 0.1 {
            facingSign = facing.dx < 0 ? -1 : 1
        }
        bodyContainer.xScale = facingSign
        updateWeaponPose()
    }

    // MARK: - Combat

    /// Starts one swing of the 3-hit combo (0, 1, 2). Returns false if busy.
    @discardableResult
    func startSwordSwing(combo: Int = 0) -> Bool {
        guard !isSwinging, !isDead, spinTimer <= 0, hurtTimer <= 0 else { return false }
        isSwinging = true
        let base = atan2(facing.dy, facing.dx) - .pi / 2
        weaponPivot.removeAllActions()
        weaponPivot.zPosition = 4

        let startAngle: CGFloat
        let endAngle: CGFloat
        var slashDuration: TimeInterval = 0.10
        switch ((combo % 3) + 3) % 3 {
        case 0:
            startAngle = base + 1.05
            endAngle = base - 1.15
        case 1:
            startAngle = base - 1.0
            endAngle = base + 1.15
        default:
            startAngle = base + 1.6
            endAngle = base - 1.7
            slashDuration = 0.13
        }
        weaponPivot.zRotation = startAngle

        let windUp = SKAction.rotate(toAngle: startAngle, duration: 0.015, shortestUnitArc: true)
        let slash = SKAction.rotate(toAngle: endAngle, duration: slashDuration, shortestUnitArc: true)
        slash.timingMode = .easeOut
        let recover = SKAction.rotate(toAngle: base, duration: 0.10, shortestUnitArc: true)
        let done = SKAction.run { [weak self] in
            self?.isSwinging = false
            self?.updateWeaponPose()
        }
        weaponPivot.run(SKAction.sequence([windUp, slash, recover, done]), withKey: "swing")
        return true
    }

    /// Hold attack: the hero whirls the Pick-Blade for a Spin-Mine.
    func startSpinMine(duration: TimeInterval = 0.52) {
        guard !isDead else { return }
        isSwinging = false
        isSpinning = true
        spinDuration = CGFloat(duration)
        spinTimer = CGFloat(duration)
        weaponPivot.removeAllActions()
        let base = atan2(facing.dy, facing.dx) - .pi / 2
        weaponPivot.zRotation = base + 1.15
        weaponPivot.zPosition = 4
    }

    func beginInvulnerability(duration: TimeInterval = 0.9) {
        isInvulnerable = true
        removeAction(forKey: "iframes")
        let blink = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.35, duration: 0.07),
            SKAction.fadeAlpha(to: 1.0, duration: 0.07)
        ])
        let cycles = max(1, Int(duration / 0.14))
        let finish = SKAction.run { [weak self] in
            self?.isInvulnerable = false
            self?.alpha = 1
        }
        run(.sequence([.repeat(blink, count: cycles), finish]), withKey: "iframes")
    }

    func flashHurt() {
        hurtTimer = max(hurtTimer, 0.26)
        removeAction(forKey: "hurtFlash")
        let tint = baseTorsoColor
        run(.sequence([
            .run { [weak self] in
                self?.torsoBase.fillColor = GameColors.blood
                self?.torsoBase.run(.sequence([.scale(to: 1.06, duration: 0.06), .scale(to: 1.0, duration: 0.12)]))
            },
            .wait(forDuration: 0.13),
            .run { [weak self] in self?.torsoBase.fillColor = tint }
        ]), withKey: "hurtFlash")
    }

    /// Plays the full death animation. The scene shows the overlay afterwards.
    func playDeath() {
        guard !isDead else { return }
        isDead = true
        deathTimer = 0
        isSwinging = false
        isSpinning = false
        spinTimer = 0
        isMoving = false
        velocityY = 0
        horizontalVelocity = 0
        knockback = .zero
        weaponPivot.removeAllActions()
        rig.removeAllActions()
        animState = .dead
        shadow.isHidden = true
        applyEyeExpression(blinking: false)
    }

    private func updateDeathAnimation(_ step: CGFloat) {
        deathTimer = min(Self.deathDuration, deathTimer + step)
        let progress = deathTimer / Self.deathDuration
        let ease = 1 - (1 - progress) * (1 - progress)
        rig.zRotation = -ease * .pi * 0.5
        rig.position = CGPoint(x: 0, y: -6 * ease)
        rig.alpha = 1 - 0.55 * ease
        bodyContainer.xScale = facingSign
        bodyContainer.yScale = 1
        landTimer = 0
        if progress >= 1 {
            applyEyeExpression(blinking: false)
        }
    }

    var isDeathAnimationFinished: Bool {
        isDead && deathTimer >= Self.deathDuration
    }

    func resetForRespawn() {
        removeAllActions()
        alpha = 1
        isInvulnerable = false
        isSwinging = false
        isSpinning = false
        isDead = false
        isMoving = false
        isGrounded = true
        velocityY = 0
        knockback = .zero
        landTimer = 0
        hurtTimer = 0
        spinTimer = 0
        deathTimer = 0
        horizontalVelocity = 0
        coyoteTimer = 0
        jumpBufferTimer = 0
        attackBufferTimer = 0
        jumpCutApplied = false
        animState = .idle
        shadow.isHidden = false
        rig.removeAllActions()
        rig.zRotation = 0
        rig.position = .zero
        rig.alpha = 1
        bodyContainer.xScale = facingSign
        bodyContainer.yScale = 1
        bodyContainer.position = .zero
        weaponPivot.removeAllActions()
        weaponPivot.zRotation = atan2(facing.dy, facing.dx) - .pi / 2
        weaponPivot.zPosition = 4
        torsoBase.fillColor = baseTorsoColor
        physicsBody?.velocity = .zero
    }

    var facingAngle: CGFloat {
        atan2(facing.dy, facing.dx)
    }

    // MARK: - Rig animation

    private func animateRig(_ dt: CGFloat) {
        var bob: CGFloat = 0
        var squash = CGSize(width: 1, height: 1)
        var legLTarget: CGFloat = 0
        var legRTarget: CGFloat = 0
        var armTarget: CGFloat = 0
        var backArmTarget: CGFloat = 0
        var capeBase: CGFloat = 0
        var capeWave: CGFloat = 0
        var bodyTilt: CGFloat = 0
        var rigOffset = CGPoint.zero

        switch animState {
        case .idle:
            bob = sin(animTime * 2.4) * 0.8
            legLTarget = 0.03
            legRTarget = -0.03
            armTarget = sin(animTime * 2.4) * 0.05 - 0.14
            backArmTarget = -0.14 - sin(animTime * 2.4) * 0.04
            capeBase = sin(animTime * 1.8) * 0.09
            capeWave = sin(animTime * 2.1) * 0.10
            bodyTilt = sin(animTime * 1.2) * 0.022
        case .run:
            let t = animTime * 13.5
            let s = sin(t)
            bob = abs(s) * 1.9
            legLTarget = s * 0.74
            legRTarget = -s * 0.74
            armTarget = -s * 0.42 - 0.14
            backArmTarget = s * 0.42 - 0.14
            bodyTilt = 0.07
            capeBase = -0.34 + sin(t * 0.5) * 0.07
            capeWave = sin(t * 0.9) * 0.20
        case .jump:
            legLTarget = 0.52
            legRTarget = -0.34
            armTarget = -0.62
            backArmTarget = 0.42
            bodyTilt = 0.05
            capeBase = 0.34
            capeWave = sin(animTime * 11) * 0.14
            squash = CGSize(width: 0.94, height: 1.08)
        case .fall:
            legLTarget = 0.28
            legRTarget = -0.30
            armTarget = -0.95
            backArmTarget = 0.85
            capeBase = 0.72
            capeWave = sin(animTime * 13) * 0.22
            squash = CGSize(width: 1.04, height: 0.97)
        case .land:
            let k = max(0, landTimer / 0.16)
            squash = CGSize(width: 1 + 0.17 * k, height: 1 - 0.22 * k)
            legLTarget = 0.36 * k
            legRTarget = -0.36 * k
            armTarget = -0.14 + 0.3 * k
            backArmTarget = -0.14 - 0.3 * k
            capeBase = -0.22 * k
            capeWave = 0.1 * k
        case .attack:
            rigOffset = CGPoint(x: facing.dx * 2.8, y: facing.dy * 2.8)
            bodyTilt = 0.11
            legLTarget = 0.24
            legRTarget = -0.24
            armTarget = 0.25
            backArmTarget = -0.35
            capeBase = -0.30
            capeWave = sin(animTime * 20) * 0.18
            squash = CGSize(width: 1.05, height: 0.97)
        case .spinMine:
            legLTarget = 0.16
            legRTarget = -0.16
            armTarget = 0.5
            backArmTarget = -0.5
            capeBase = 0.58
            capeWave = sin(animTime * 28) * 0.30
            squash = CGSize(width: 1.06, height: 0.96)
            let progress = spinDuration > 0 ? 1 - max(0, spinTimer) / spinDuration : 1
            rig.zRotation = -progress * .pi * 4
        case .hurt:
            rigOffset = CGPoint(x: -facing.dx * 3.5, y: -facing.dy * 3.5)
            bodyTilt = -0.17
            legLTarget = -0.22
            legRTarget = 0.22
            armTarget = -0.55
            backArmTarget = 0.45
            squash = CGSize(width: 1.08, height: 0.93)
            capeBase = 0.2
        case .dead:
            break
        }

        // Smooth pose blending for limbs and cloth.
        let blend = min(1, dt * 20)
        legL.zRotation += (legLTarget - legL.zRotation) * (animState == .run ? 1 : blend)
        legR.zRotation += (legRTarget - legR.zRotation) * (animState == .run ? 1 : blend)
        frontArm.zRotation += (armTarget - frontArm.zRotation) * blend
        backArm.zRotation += (backArmTarget - backArm.zRotation) * blend
        capeRoot.zRotation += (capeBase + capeWave - capeRoot.zRotation) * blend
        capeSegments[0].zRotation += (capeBase - capeSegments[0].zRotation) * blend
        capeSegments[1].zRotation = capeWave * 1.25
        capeSegments[2].zRotation = capeWave * 1.6

        bodyContainer.position = CGPoint(x: 0, y: bob)
        bodyContainer.xScale = facingSign * squash.width
        bodyContainer.yScale = squash.height
        head.zRotation = -bodyTilt * 0.6

        if animState != .dead && animState != .spinMine {
            rig.zRotation = 0
        }
        if animState != .dead {
            rig.position = rigOffset
            rig.alpha = 1
        }

        // Shadow shrinks while airborne.
        let air = animState == .jump || animState == .fall
        shadow.xScale += ((air ? 0.72 : 1) - shadow.xScale) * blend
        shadow.yScale = shadow.xScale
        shadow.alpha = air ? 0.65 : 1

        // Blink timer for the expressive eyes.
        blinkClock += dt
        if blinkClock > blinkNext {
            blinkClock = 0
            blinkNext = CGFloat.random(in: 2.2...4.6)
            blinkTimer = 0.12
        }
        if blinkTimer > 0 { blinkTimer -= dt }
        applyEyeExpression(blinking: blinkTimer > 0)
    }

    private func applyEyeExpression(blinking: Bool) {
        var closed = blinking
        var eyeHidden = false
        var browInward: CGFloat = 0     // + = fierce, - = worried
        var browLift: CGFloat = 0
        var mouthStyle: MouthStyle = .calm
        var eyeScale: CGFloat = 1

        switch animState {
        case .attack, .spinMine:
            closed = false
            browInward = 1
            browLift = -0.15
            mouthStyle = .shout
            eyeScale = 1.08
        case .hurt:
            closed = true
            browInward = -0.9
            browLift = 0.35
            mouthStyle = .hurt
        case .dead:
            closed = true
            eyeHidden = true
            browInward = -0.7
            mouthStyle = .dead
        case .jump:
            browLift = 0.25
            eyeScale = 1.05
        case .fall:
            browLift = 0.3
            browInward = -0.3
            mouthStyle = .shout
        default:
            break
        }

        let eyes = [eyeL, eyeR]
        for eye in eyes {
            eye.isHidden = eyeHidden
            eye.yScale += (eyeScale - eye.yScale) * 0.35
        }
        lidL.isHidden = !closed || eyeHidden
        lidR.isHidden = !closed || eyeHidden
        browL.position = CGPoint(x: -3.1, y: 3.7 + browLift)
        browR.position = CGPoint(x: 3.1, y: 3.7 + browLift)
        // Left brow tilts down toward the centre when fierce, up when worried.
        browL.zRotation = -browInward * 0.42
        browR.zRotation = browInward * 0.42
        setMouth(mouthStyle)
    }
}

private extension UIColor {
    func lighter(by amount: CGFloat) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(red: min(1, r + amount), green: min(1, g + amount), blue: min(1, b + amount), alpha: a)
    }

    func darker(by amount: CGFloat) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(red: max(0, r * (1 - amount)), green: max(0, g * (1 - amount)), blue: max(0, b * (1 - amount)), alpha: a)
    }
}
