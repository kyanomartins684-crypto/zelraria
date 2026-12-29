//
//  EnemyManager.swift
//  Zelraria
//
//  Every creature of the four Acts, the four-way mini-bosses and the five
//  story bosses (plus the First Architect). The manager spawns wild creatures
//  from the current level's pool, raises the level guardian at the waygate,
//  drives boss Phase II, slams and Void orbs.
//

import SpriteKit
import UIKit

enum PhysicsCategory {
    static let player: UInt32 = 1 << 0
    static let enemy: UInt32 = 1 << 1
    static let playerAttack: UInt32 = 1 << 2
    static let enemyAttack: UInt32 = 1 << 3
    static let pickup: UInt32 = 1 << 4
}

enum EnemyStyle {
    case hop
    case flyer
    case charger
    case bruiser
}

enum EnemyKind: String, CaseIterable {
    // Act I — The Overgrown Surface
    case slime
    case brambleStalker
    case tunnelBeetle
    case bat
    case skeleton
    case thornTreant
    case barkolith
    // Act II — The Scorched Depths
    case antlion
    case glassWraith
    case ashWyvern
    case moltenColossus
    case ignisRex
    // Act III — The Shattered Skies
    case harpy
    case brassSentinel
    case tempestElemental
    case skyKnight
    case valkor
    // Act IV — The Void Rift
    case voidLeech
    case shadowMirror
    case voidSentinel
    case echoMalakor
    case malakor
    // Secret
    case architect

    var displayName: String {
        switch self {
        case .slime: return "Meadow Slime"
        case .brambleStalker: return "Bramble Stalker"
        case .tunnelBeetle: return "Tunnel Beetle"
        case .bat: return "Gloom Bat"
        case .skeleton: return "Skeleton Knight"
        case .thornTreant: return "Thorn-Back Treant"
        case .barkolith: return "Barkolith, the Elder Golem"
        case .antlion: return "Antlion Charger"
        case .glassWraith: return "Glass Wraith"
        case .ashWyvern: return "Ash Wyvern"
        case .moltenColossus: return "Molten Colossus"
        case .ignisRex: return "Ignis-Rex, the Molten Drake"
        case .harpy: return "Cloud Harpy"
        case .brassSentinel: return "Brass Sentinel"
        case .tempestElemental: return "Tempest Elemental"
        case .skyKnight: return "Sky-Knight Captain"
        case .valkor: return "Valkor, the Storm Warden"
        case .voidLeech: return "Void Leech"
        case .shadowMirror: return "Mirror Shadow"
        case .voidSentinel: return "Void Sentinel"
        case .echoMalakor: return "Echo of Malakor"
        case .malakor: return "Malakor, the Void Sovereign"
        case .architect: return "The First Architect"
        }
    }

    var maxHealth: Int {
        switch self {
        case .slime: return 3
        case .brambleStalker: return 5
        case .tunnelBeetle: return 4
        case .bat: return 2
        case .skeleton: return 9
        case .thornTreant: return 46
        case .barkolith: return 160
        case .antlion: return 5
        case .glassWraith: return 6
        case .ashWyvern: return 7
        case .moltenColossus: return 60
        case .ignisRex: return 260
        case .harpy: return 6
        case .brassSentinel: return 10
        case .tempestElemental: return 10
        case .skyKnight: return 70
        case .valkor: return 340
        case .voidLeech: return 8
        case .shadowMirror: return 12
        case .voidSentinel: return 14
        case .echoMalakor: return 90
        case .malakor: return 460
        case .architect: return 600
        }
    }

    var speed: CGFloat {
        switch self {
        case .slime: return 46
        case .brambleStalker: return 52
        case .tunnelBeetle: return 72
        case .bat: return 94
        case .skeleton: return 62
        case .thornTreant: return 40
        case .barkolith: return 46
        case .antlion: return 80
        case .glassWraith: return 62
        case .ashWyvern: return 96
        case .moltenColossus: return 44
        case .ignisRex: return 70
        case .harpy: return 92
        case .brassSentinel: return 56
        case .tempestElemental: return 74
        case .skyKnight: return 60
        case .valkor: return 76
        case .voidLeech: return 50
        case .shadowMirror: return 78
        case .voidSentinel: return 54
        case .echoMalakor: return 64
        case .malakor: return 80
        case .architect: return 68
        }
    }

    var damage: Int {
        switch self {
        case .slime, .bat: return 1
        case .brambleStalker, .tunnelBeetle, .skeleton, .antlion, .glassWraith, .ashWyvern, .harpy, .voidLeech: return 2
        case .thornTreant, .moltenColossus, .brassSentinel, .tempestElemental, .shadowMirror, .voidSentinel: return 3
        case .barkolith, .ignisRex, .skyKnight, .valkor, .echoMalakor: return 4
        case .malakor, .architect: return 5
        }
    }

    var score: Int {
        switch self {
        case .slime: return 12
        case .brambleStalker: return 22
        case .tunnelBeetle: return 26
        case .bat: return 16
        case .skeleton: return 34
        case .antlion: return 40
        case .glassWraith: return 46
        case .ashWyvern: return 52
        case .harpy: return 58
        case .brassSentinel: return 66
        case .tempestElemental: return 72
        case .voidLeech: return 80
        case .shadowMirror: return 96
        case .voidSentinel: return 110
        case .thornTreant: return 220
        case .moltenColossus: return 340
        case .skyKnight: return 480
        case .echoMalakor: return 640
        case .barkolith: return 800
        case .ignisRex: return 1100
        case .valkor: return 1500
        case .malakor: return 2400
        case .architect: return 4000
        }
    }

    var radius: CGFloat {
        switch self {
        case .slime: return 11
        case .brambleStalker: return 12
        case .tunnelBeetle: return 12
        case .bat: return 9
        case .skeleton: return 12
        case .thornTreant: return 22
        case .barkolith: return 34
        case .antlion: return 13
        case .glassWraith: return 11
        case .ashWyvern: return 13
        case .moltenColossus: return 24
        case .ignisRex: return 40
        case .harpy: return 11
        case .brassSentinel: return 13
        case .tempestElemental: return 12
        case .skyKnight: return 20
        case .valkor: return 38
        case .voidLeech: return 11
        case .shadowMirror: return 13
        case .voidSentinel: return 15
        case .echoMalakor: return 22
        case .malakor: return 40
        case .architect: return 40
        }
    }

    var style: EnemyStyle {
        switch self {
        case .slime, .voidLeech:
            return .hop
        case .bat, .glassWraith, .ashWyvern, .ignisRex, .harpy, .tempestElemental, .valkor, .malakor, .architect:
            return .flyer
        case .tunnelBeetle, .skeleton, .antlion, .shadowMirror:
            return .charger
        case .brambleStalker, .thornTreant, .barkolith, .moltenColossus, .skyKnight, .echoMalakor, .brassSentinel, .voidSentinel:
            return .bruiser
        }
    }

    var isFlying: Bool { style == .flyer }

    var isBoss: Bool {
        switch self {
        case .barkolith, .ignisRex, .valkor, .malakor, .architect: return true
        default: return false
        }
    }

    var isElite: Bool {
        switch self {
        case .thornTreant, .moltenColossus, .skyKnight, .echoMalakor: return true
        default: return false
        }
    }

    var visualSize: CGFloat {
        if isBoss { return 44 }
        if isElite { return 32 }
        switch self {
        case .slime: return 24
        case .brambleStalker: return 26
        case .tunnelBeetle: return 26
        case .bat: return 22
        case .skeleton: return 28
        default: return 28
        }
    }

    var symbolName: String {
        switch self {
        case .slime, .voidLeech: return "drop.fill"
        case .brambleStalker: return "leaf.fill"
        case .tunnelBeetle: return "ant.fill"
        case .bat, .harpy: return "bird.fill"
        case .skeleton, .shadowMirror, .skyKnight: return "figure.walk"
        case .thornTreant, .barkolith: return "tree.fill"
        case .antlion: return "ant.fill"
        case .glassWraith, .architect: return "diamond.fill"
        case .ashWyvern: return "hurricane"
        case .moltenColossus, .ignisRex: return "flame.fill"
        case .brassSentinel: return "gearshape.fill"
        case .tempestElemental, .valkor: return "cloud.bolt.fill"
        case .voidSentinel: return "shield.fill"
        case .echoMalakor, .malakor: return "eye.fill"
        }
    }

    var tint: UIColor {
        switch self {
        case .slime: return UIColor(red: 0.353, green: 0.769, blue: 0.416, alpha: 1)
        case .brambleStalker: return UIColor(red: 0.40, green: 0.54, blue: 0.22, alpha: 1)
        case .tunnelBeetle: return UIColor(red: 0.25, green: 0.50, blue: 0.66, alpha: 1)
        case .bat: return UIColor(red: 0.561, green: 0.435, blue: 0.729, alpha: 1)
        case .skeleton: return UIColor(red: 0.886, green: 0.855, blue: 0.780, alpha: 1)
        case .thornTreant: return UIColor(red: 0.471, green: 0.62, blue: 0.31, alpha: 1)
        case .barkolith: return UIColor(red: 0.78, green: 0.6, blue: 0.32, alpha: 1)
        case .antlion: return UIColor(red: 0.85, green: 0.62, blue: 0.34, alpha: 1)
        case .glassWraith: return UIColor(red: 0.74, green: 0.92, blue: 0.96, alpha: 1)
        case .ashWyvern: return UIColor(red: 0.62, green: 0.55, blue: 0.52, alpha: 1)
        case .moltenColossus: return UIColor(red: 0.95, green: 0.5, blue: 0.25, alpha: 1)
        case .ignisRex: return UIColor(red: 1.0, green: 0.38, blue: 0.2, alpha: 1)
        case .harpy: return UIColor(red: 0.66, green: 0.85, blue: 0.95, alpha: 1)
        case .brassSentinel: return UIColor(red: 0.87, green: 0.72, blue: 0.42, alpha: 1)
        case .tempestElemental: return UIColor(red: 0.62, green: 0.78, blue: 1.0, alpha: 1)
        case .skyKnight: return UIColor(red: 0.72, green: 0.8, blue: 0.92, alpha: 1)
        case .valkor: return UIColor(red: 0.95, green: 0.86, blue: 0.48, alpha: 1)
        case .voidLeech: return UIColor(red: 0.64, green: 0.34, blue: 0.88, alpha: 1)
        case .shadowMirror: return UIColor(red: 0.44, green: 0.34, blue: 0.66, alpha: 1)
        case .voidSentinel: return UIColor(red: 0.55, green: 0.46, blue: 0.86, alpha: 1)
        case .echoMalakor: return UIColor(red: 0.5, green: 0.26, blue: 0.74, alpha: 1)
        case .malakor: return UIColor(red: 0.86, green: 0.28, blue: 0.62, alpha: 1)
        case .architect: return UIColor(red: 1.0, green: 0.84, blue: 0.42, alpha: 1)
        }
    }

    var drops: [(item: ItemID, count: Int)] {
        switch self {
        case .slime: return [(.slimeGel, 1)]
        case .brambleStalker: return [(.timber, 1), (.amberSap, 1)]
        case .tunnelBeetle: return [(.ironOre, 1), (.stone, 1)]
        case .bat: return [(.batWing, 1)]
        case .skeleton: return [(.bone, 1), (.ironOre, 1)]
        case .thornTreant: return [(.amberSap, 2), (.timber, 2)]
        case .barkolith: return [(.bossCore, 1), (.amberSap, 3), (.crystal, 2)]
        case .antlion: return [(.sunstone, 1)]
        case .glassWraith: return [(.sunstone, 1), (.crystal, 1)]
        case .ashWyvern: return [(.obsidian, 1), (.sunstone, 1)]
        case .moltenColossus: return [(.obsidian, 2), (.magmaCore, 1)]
        case .ignisRex: return [(.bossCore, 1), (.magmaCore, 2), (.obsidian, 2)]
        case .harpy: return [(.mythril, 1)]
        case .brassSentinel: return [(.aetherGear, 1), (.mythril, 1)]
        case .tempestElemental: return [(.starlightDust, 1), (.stormShard, 1)]
        case .skyKnight: return [(.aetherGear, 2), (.starlightDust, 1)]
        case .valkor: return [(.bossCore, 1), (.stormShard, 2), (.starlightDust, 2)]
        case .voidLeech: return [(.voidite, 1)]
        case .shadowMirror: return [(.voidite, 1), (.shadowEssence, 1)]
        case .voidSentinel: return [(.voidite, 2)]
        case .echoMalakor: return [(.shadowEssence, 2), (.voidite, 2)]
        case .malakor: return [(.bossCore, 1), (.shadowEssence, 3), (.voidite, 3)]
        case .architect: return [(.bossCore, 2), (.starlightDust, 3), (.crystal, 3)]
        }
    }
}

// MARK: - Enemy entity

final class EnemyEntity: SKSpriteNode {
    let kind: EnemyKind
    private(set) var maxHealth: Int
    private(set) var health: Int
    private(set) var damageValue: Int
    private(set) var isAlive = true
    private(set) var enraged = false
    var lastHitSwing: Int = -1

    private var speedMultiplier: CGFloat = 1
    private var attackCooldown: TimeInterval = 0
    private var phaseTime: Double
    private var knockback = CGVector.zero
    private var visualContainer = SKNode()
    private var rig: CreatureRig?
    private var hitFlash: SKShapeNode?
    private var baseScale: CGFloat = 1
    private var animTime: CGFloat = 0
    private var hurtTimer: TimeInterval = 0
    private var deathStarted = false

    private enum AttackState {
        case none, windup, strike, recover
    }
    private var attackState: AttackState = .none
    private var stateTimer: TimeInterval = 0

    /// Screenshot harness: keeps a creature at its pose mark while its
    /// animations keep running.
    var captureHome: CGPoint?
    var captureFreezeMotion = false
    var capturePoseOverride: CreaturePhase?

    var isBoss: Bool { kind.isBoss }
    var isElite: Bool { kind.isElite }
    var damage: Int { damageValue }

    var healthFraction: Double {
        maxHealth > 0 ? Double(health) / Double(maxHealth) : 0
    }

    init(kind: EnemyKind, healthScale: Double = 1, damageBonus: Int = 0) {
        self.kind = kind
        let scaledHealth = max(1, Int((Double(kind.maxHealth) * healthScale).rounded()))
        self.maxHealth = scaledHealth
        self.health = scaledHealth
        self.damageValue = kind.damage + damageBonus
        self.phaseTime = Double.random(in: 0..<2)

        super.init(texture: nil, color: .clear, size: CGSize(width: 64, height: 64))
        name = "enemy"
        zPosition = kind.isFlying ? 11 : 9
        baseScale = 1
        buildVisuals()
        buildPhysics()
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("EnemyEntity is created in code only.")
    }

    private func buildVisuals() {
        let shadowWidth: CGFloat = kind.isBoss ? kind.radius * 2.4 : (kind.isElite ? kind.radius * 2.2 : kind.radius * 2.0)
        let shadowHeight: CGFloat = kind.isBoss ? kind.radius * 0.8 : (kind.isElite ? kind.radius * 0.75 : kind.radius * 0.85)
        let shadowY: CGFloat
        if kind.isBoss {
            shadowY = -kind.radius * 1.85
        } else if kind.isElite {
            shadowY = -kind.radius * 1.15
        } else if kind.isFlying {
            shadowY = -kind.radius * 2.4
        } else {
            shadowY = -kind.radius * 1.35
        }
        let shadow = SKShapeNode(ellipseOf: CGSize(width: shadowWidth, height: shadowHeight))
        shadow.fillColor = UIColor.black.withAlphaComponent(kind.isFlying ? 0.14 : 0.26)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: shadowY)
        shadow.zPosition = -2
        addChild(shadow)

        if kind.isBoss || kind.isElite {
            let aura = SKShapeNode(circleOfRadius: kind.isBoss ? 46 : 28)
            aura.fillColor = kind.tint.withAlphaComponent(0.10)
            aura.strokeColor = kind.tint.withAlphaComponent(0.55)
            aura.lineWidth = 1.5
            aura.position = CGPoint(x: 0, y: kind.isBoss ? 2 : 0)
            aura.zPosition = -1
            aura.name = "aura"
            addChild(aura)
            aura.run(.repeatForever(.sequence([
                .group([.scale(to: 1.18, duration: 0.9), .fadeAlpha(to: 0.45, duration: 0.9)]),
                .group([.scale(to: 0.92, duration: 0.9), .fadeAlpha(to: 1.0, duration: 0.9)])
            ])))
        }

        visualContainer = SKNode()
        visualContainer.zPosition = 1
        addChild(visualContainer)
        let creatureRig = CreatureArt.makeRig(for: kind)
        rig = creatureRig
        visualContainer.addChild(creatureRig)

        // White impact flash circle used when the creature is hit.
        let flash = SKShapeNode(circleOfRadius: kind.isBoss ? kind.radius * 1.05 : (kind.isElite ? kind.radius * 0.85 : kind.radius * 0.72))
        flash.fillColor = .white
        flash.strokeColor = .clear
        flash.lineWidth = 0
        flash.blendMode = .add
        flash.alpha = 0
        flash.zPosition = 6
        visualContainer.addChild(flash)
        hitFlash = flash

        xScale = baseScale
        yScale = baseScale
    }

    private func buildPhysics() {
        let body = SKPhysicsBody(circleOfRadius: kind.radius)
        body.isDynamic = true
        body.affectedByGravity = false
        body.allowsRotation = false
        body.friction = 0
        body.restitution = 0
        body.linearDamping = 1
        body.categoryBitMask = PhysicsCategory.enemy
        body.collisionBitMask = 0
        body.contactTestBitMask = PhysicsCategory.player | PhysicsCategory.playerAttack
        physicsBody = body
    }

    /// Boss Phase II: faster and angrier once half the health bar is gone.
    func enrage() {
        guard !enraged else { return }
        enraged = true
        speedMultiplier = 1.25
        run(.repeatForever(.sequence([
            .scale(to: baseScale * 1.05, duration: 0.18),
            .scale(to: baseScale, duration: 0.18)
        ])), withKey: "enragePulse")
    }

    /// Screenshot harness: jump straight to a health fraction / phase.
    func debugSetHealthFraction(_ fraction: Double) {
        health = max(1, Int((Double(maxHealth) * fraction).rounded()))
        updatePhaseAppearance()
    }

    /// Applies the visual phase for the current health. The creature art rigs
    /// change their look here (bark plates, glowing cores, void layers...).
    private func updatePhaseAppearance() {
        let fraction = healthFraction
        if kind.isBoss && fraction <= 0.5 && !enraged { enrage() }
        var phase = 1
        if kind.isBoss {
            if kind == .malakor {
                phase = fraction <= 0.25 ? 3 : (fraction <= 0.5 ? 2 : 1)
            } else {
                phase = fraction <= 0.5 ? 2 : 1
            }
        }
        rig?.applyPhase(phase, fraction: fraction)
    }

    // MARK: AI

    func update(dt: TimeInterval, player: PlayerEntity, world: WorldGenerator, now: TimeInterval) {
        guard isAlive else { return }
        if captureFreezeMotion, let home = captureHome {
            position = home
        }
        attackCooldown = max(0, attackCooldown - dt)
        phaseTime += dt
        animTime += CGFloat(dt)
        hurtTimer = max(0, hurtTimer - dt)

        let toPlayer = player.position - position
        let distance = toPlayer.length
        let direction = toPlayer.normalized

        // Attack cycle: wind-up (clear warning), strike, recover.
        switch attackState {
        case .none:
            if attackCooldown <= 0 && distance < kind.radius + 46 && !captureFreezeMotion {
                attackState = .windup
                stateTimer = kind.isBoss ? 0.55 : 0.36
            }
        case .windup:
            stateTimer -= dt
            if stateTimer <= 0 {
                attackState = .strike
                stateTimer = 0.2
            }
        case .strike:
            stateTimer -= dt
            if stateTimer <= 0 {
                attackState = .recover
                stateTimer = 0.24
            }
        case .recover:
            stateTimer -= dt
            if stateTimer <= 0 {
                attackState = .none
                attackCooldown = enraged ? 0.85 : 1.25
            }
        }

        var speed = kind.speed * speedMultiplier
        var movement = CGVector.zero

        switch kind.style {
        case .hop:
            let hop = phaseTime.truncatingRemainder(dividingBy: enraged ? 1.25 : 1.5)
            if hop < 0.42 {
                movement = direction
                speed *= 2.3
            }
        case .flyer:
            if distance < 420 || isBoss {
                let wobble = CGVector(dx: -direction.dy, dy: direction.dx) * (CGFloat(sin(phaseTime * 4.2)) * 34 / max(speed, 1))
                movement = CGVector(dx: direction.dx + wobble.dx, dy: direction.dy + wobble.dy)
            }
        case .charger:
            let cycle = phaseTime.truncatingRemainder(dividingBy: enraged ? 2.2 : 2.9)
            if cycle < 0.22 {
                speed *= 2.7
            }
            movement = distance > 20 ? direction : .zero
        case .bruiser:
            movement = distance > (isBoss ? 40 : 30) ? direction : .zero
        }

        // The wind-up holds ground; the strike lunges forward.
        if attackState == .windup && !isBoss {
            movement = .zero
        } else if attackState == .strike {
            movement = direction
            speed = kind.speed * 2.2
        }

        if movement.length > 0 || knockback.length > 0 {
            let delta = CGVector(dx: (movement.dx * speed + knockback.dx) * CGFloat(dt),
                                 dy: (movement.dy * speed + knockback.dy) * CGFloat(dt))
            position = world.resolveMove(from: position, delta: delta, radius: kind.radius)
            if kind.isFlying && !isBoss {
                clampToWorld(world)
            }
        }

        let decay = CGFloat(exp(-7.0 * dt))
        knockback.dx *= decay
        knockback.dy *= decay
        if captureFreezeMotion, let home = captureHome {
            position = home
            knockback = .zero
        }
        physicsBody?.velocity = .zero

        // Pick the rig pose for this frame.
        var phase: CreaturePhase = .idle
        if hurtTimer > 0 {
            phase = .hurt
        } else if attackState == .windup {
            phase = .windup
        } else if attackState == .strike {
            phase = .attack
        } else if movement.length > 0.05 {
            phase = .move
        }
        if let override = capturePoseOverride {
            phase = override
        }
        rig?.animate(phase, time: animTime, dt: dt)
    }

    private func clampToWorld(_ world: WorldGenerator) {
        let size = world.worldSize
        position.x = min(size.width - 40, max(40, position.x))
        position.y = min(size.height - 40, max(40, position.y))
    }

    func applyKnockback(_ impulse: CGVector) {
        knockback = knockback + impulse
    }

    func canTouchPlayer() -> Bool {
        attackCooldown <= 0
    }

    func markTouchedPlayer() {
        attackCooldown = 1.15
    }

    // MARK: Damage

    /// Returns true when this hit kills the enemy.
    @discardableResult
    func applyDamage(_ amount: Int, knockback impulse: CGVector) -> Bool {
        guard isAlive else { return false }
        health -= max(1, amount)
        knockback = knockback + impulse
        hurtTimer = 0.24
        if health <= 0 {
            health = 0
            isAlive = false
            return true
        }
        updatePhaseAppearance()
        flashDamage()
        return false
    }

    private func flashDamage() {
        if let flash = hitFlash {
            flash.removeAllActions()
            flash.alpha = 0.85
            flash.setScale(0.8)
            flash.run(.sequence([
                .group([.fadeAlpha(to: 0, duration: 0.16), .scale(to: 1.3, duration: 0.16)]),
                .run { flash.alpha = 0; flash.setScale(1.0) }
            ]))
        }
        visualContainer.removeAction(forKey: "hitBump")
        visualContainer.run(.sequence([
            .scale(to: 1.08, duration: 0.05),
            .scale(to: 1.0, duration: 0.1)
        ]), withKey: "hitBump")
    }

    /// Squash-and-fade death pose; the node removes itself when it finishes.
    func playDeathAnimation() {
        guard !deathStarted else { return }
        deathStarted = true
        attackState = .none
        physicsBody = nil
        if let flash = hitFlash {
            flash.removeAllActions()
            flash.alpha = 0
        }
        let duration: TimeInterval = kind.isBoss ? 0.85 : 0.5
        if let creatureRig = rig {
            creatureRig.animator = nil
            creatureRig.removeAllActions()
            creatureRig.removeAction(forKey: "hitBump")
            creatureRig.run(.sequence([
                .group([.scaleX(to: 1.22, duration: 0.08), .scaleY(to: 0.84, duration: 0.08)]),
                .group([
                    .scaleX(to: 1.38, duration: duration * 0.6),
                    .scaleY(to: 0.12, duration: duration * 0.6),
                    .fadeAlpha(to: 0, duration: duration * 0.62),
                    .rotate(byAngle: 0.24, duration: duration * 0.6)
                ])
            ]), withKey: "death")
        }
        run(.sequence([.wait(forDuration: duration + 0.06), .run { [weak self] in self?.removeFromParent() }]), withKey: "deathCleanup")
    }
}

// MARK: - Boss projectile

final class BossOrb: SKShapeNode {
    var velocity = CGVector.zero
    var life: TimeInterval = 4.2
    let damage: Int

    init(radius: CGFloat, color: UIColor, damage: Int, speed: CGFloat, direction: CGVector) {
        self.damage = damage
        super.init()
        path = CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
        fillColor = color
        strokeColor = UIColor.white.withAlphaComponent(0.7)
        lineWidth = 1.4
        glowWidth = 3
        zPosition = 16
        velocity = direction * speed
        let core = SKShapeNode(circleOfRadius: radius * 0.4)
        core.fillColor = UIColor.white.withAlphaComponent(0.8)
        core.strokeColor = .clear
        addChild(core)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("BossOrb is created in code only.")
    }

    func advance(dt: TimeInterval) {
        position.x += velocity.dx * CGFloat(dt)
        position.y += velocity.dy * CGFloat(dt)
        life -= dt
    }
}

// MARK: - Manager

final class EnemyManager {
    weak var scene: ZelrariaScene?

    var level: LevelDefinition = GameContent.level(1)
    private(set) var enemies: [EnemyEntity] = []
    private(set) var activeBoss: EnemyEntity?
    private(set) var guardian: EnemyEntity?
    private(set) var guardianDefeated = true
    private var orbs: [BossOrb] = []

    private var spawnTimer: TimeInterval = 3.0
    private var summonTimer: TimeInterval = 7.0
    private var slamTimer: TimeInterval = 2.4
    private var orbTimer: TimeInterval = 2.6

    /// Screenshot harness: stop wild spawns and guardian placement.
    var captureFreezeSpawns = false

    var bossActive: Bool { activeBoss != nil }

    private var maxWild: Int { level.isBossLevel ? 6 : 9 }

    // MARK: Guardian

    func spawnGuardian(at point: CGPoint) {
        guardian = nil
        guard let kind = level.guardian else {
            guardianDefeated = true
            return
        }
        var spawnPoint = CGPoint(x: point.x + (kind.isFlying ? 84 : 92),
                                 y: point.y + (kind.isFlying ? 54 : 0))
        if !kind.isFlying {
            spawnPoint = scene?.world.findOpenPoint(near: spawnPoint, radius: kind.radius + 2) ?? spawnPoint
        }
        let enemy = EnemyEntity(kind: kind, healthScale: level.power, damageBonus: level.bonusDamage)
        enemy.position = spawnPoint
        scene?.addChild(enemy)
        enemies.append(enemy)
        guardian = enemy
        guardianDefeated = false
        spawnTimer = 3.5
        if enemy.isBoss {
            activeBoss = enemy
            summonTimer = 6
            slamTimer = 2.4
            orbTimer = 2.8
            scene?.onBossSpawned(name: kind.displayName)
        } else {
            scene?.onGuardianSpawned(name: kind.displayName)
        }
    }

    func noteDefeated(_ enemy: EnemyEntity) {
        if enemy === guardian {
            guardian = nil
            guardianDefeated = true
        }
        if enemy === activeBoss {
            activeBoss = nil
            scene?.onBossDefeated()
        }
    }

    // MARK: Update

    func update(dt: TimeInterval, now: TimeInterval, player: PlayerEntity, world: WorldGenerator) {
        for enemy in enemies where enemy.isAlive {
            enemy.update(dt: dt, player: player, world: world, now: now)

            if enemy.isAlive, enemy.canTouchPlayer(),
               abs(enemy.position.x - player.position.x) < 26 + enemy.kind.radius,
               abs(enemy.position.y - player.position.y) < 26 + enemy.kind.radius {
                enemy.markTouchedPlayer()
                scene?.hurtPlayer(amount: enemy.damage, from: enemy.position)
            }
        }

        updateBoss(dt: dt, player: player, world: world)
        updateOrbs(dt: dt, player: player)

        // Cull distant creatures so the old A11 stays comfortable.
        for enemy in enemies where enemy.isAlive {
            guard enemy !== guardian, enemy !== activeBoss else { continue }
            if enemy.position.distance(to: player.position) > 900 {
                despawn(enemy)
            }
        }

        guard !captureFreezeSpawns else { return }
        spawnTimer -= dt
        if spawnTimer <= 0 {
            spawnTimer = max(1.3, 1.9 + Double(level.id) * 0.06)
            let bossFight = level.isBossLevel && activeBoss != nil
            let population = enemies.filter { $0.isAlive && !$0.isBoss && !$0.isElite }.count
            if !bossFight && population < maxWild {
                spawnWildEnemy(near: player, world: world)
            }
        }
    }

    private func updateBoss(dt: TimeInterval, player: PlayerEntity, world: WorldGenerator) {
        guard let boss = activeBoss, boss.isAlive else { return }

        if !boss.enraged && boss.healthFraction <= 0.5 {
            boss.enrage()
            scene?.onBossEnraged(name: boss.kind.displayName)
        }

        if !boss.kind.isFlying {
            slamTimer -= dt
            if slamTimer <= 0 {
                slamTimer = boss.enraged ? 2.6 : 4.2
                if boss.position.distance(to: player.position) < 170 {
                    scene?.performBossSlam(at: boss.position, amount: max(1, boss.damage - 1))
                }
            }
        }

        orbTimer -= dt
        if orbTimer <= 0 {
            orbTimer = boss.enraged ? 1.5 : 2.6
            fireOrb(from: boss, toward: player.position)
        }

        summonTimer -= dt
        if summonTimer <= 0 {
            summonTimer = boss.enraged ? 6.0 : 9.0
            summonMinions(around: boss, world: world)
        }
    }

    private func updateOrbs(dt: TimeInterval, player: PlayerEntity) {
        guard !orbs.isEmpty else { return }
        var index = 0
        while index < orbs.count {
            let orb = orbs[index]
            orb.advance(dt: dt)
            var keep = true
            if orb.life <= 0 {
                orb.removeFromParent()
                keep = false
            } else if orb.position.distance(to: player.position) < 19 {
                orb.removeFromParent()
                scene?.hurtPlayer(amount: orb.damage, from: orb.position)
                keep = false
            }
            if keep {
                index += 1
            } else {
                orbs.remove(at: index)
            }
        }
    }

    private func fireOrb(from boss: EnemyEntity, toward target: CGPoint) {
        let direction = (target - boss.position).normalized
        guard direction.length > 0.1 else { return }
        let orb = BossOrb(radius: boss.enraged ? 11 : 9,
                          color: boss.kind.tint,
                          damage: max(1, boss.damage - 1),
                          speed: boss.enraged ? 190 : 150,
                          direction: direction)
        orb.position = boss.position
        scene?.addChild(orb)
        orbs.append(orb)
    }

    // MARK: Spawning

    private func spawnWildEnemy(near player: PlayerEntity, world: WorldGenerator) {
        guard let kind = level.enemyPool.randomElement() else { return }

        for _ in 0..<7 {
            let angle = Double.random(in: 0..<(Double.pi * 2))
            let distance = CGFloat.random(in: 310...440)
            let raw = CGPoint(x: player.position.x + cos(angle) * distance,
                              y: player.position.y + sin(angle) * distance)
            guard world.contains(point: raw) else { continue }
            let point: CGPoint

            if kind.isFlying {
                point = raw
            } else {
                guard let open = world.findOpenPoint(near: raw, radius: kind.radius + 2) else { continue }
                // Never drop a walker into open sky: require floor within a few tiles.
                let coordinate = world.tileCoordinate(for: open)
                let hasFloor = (1...4).contains { offset in
                    world.tile(col: coordinate.col, row: coordinate.row - offset).isSolid
                }
                guard hasFloor else { continue }
                point = open
            }
            guard point.distance(to: player.position) > 260 else { continue }

            spawn(kind: kind, at: point)
            return
        }
    }

    @discardableResult
    func spawn(kind: EnemyKind, at point: CGPoint, healthScale: Double? = nil, damageBonus: Int? = nil) -> EnemyEntity {
        let enemy = EnemyEntity(kind: kind,
                                healthScale: healthScale ?? level.power,
                                damageBonus: damageBonus ?? level.bonusDamage)
        enemy.position = point
        scene?.addChild(enemy)
        enemies.append(enemy)
        enemy.run(.sequence([
            .scale(to: 0.2, duration: 0),
            .group([.scale(to: 1.0, duration: 0.22)])
        ]))
        return enemy
    }

    private func summonMinions(around boss: EnemyEntity, world: WorldGenerator) {
        let population = enemies.filter { $0.isAlive && !$0.isBoss && !$0.isElite }.count
        guard population < maxWild, let kind = level.enemyPool.randomElement() else { return }
        for _ in 0..<2 {
            let angle = Double.random(in: 0..<(2 * Double.pi))
            let raw = CGPoint(x: boss.position.x + cos(angle) * 84,
                              y: boss.position.y + sin(angle) * 64)
            let point: CGPoint
            if kind.isFlying {
                point = raw
            } else {
                guard let open = world.findOpenPoint(near: raw, radius: kind.radius + 2) else { continue }
                point = open
            }
            spawn(kind: kind, at: point, healthScale: level.power * 0.8, damageBonus: level.bonusDamage)
        }
    }

    // MARK: Cleanup

    func resetAllForRespawn() {
        for enemy in enemies {
            enemy.removeFromParent()
        }
        enemies.removeAll()
        for orb in orbs {
            orb.removeFromParent()
        }
        orbs.removeAll()
        guardian = nil
        activeBoss = nil
        guardianDefeated = true
        spawnTimer = 3.2
    }

    func despawn(_ enemy: EnemyEntity) {
        enemy.removeFromParent()
        enemies.removeAll { $0 === enemy }
    }

    func remove(_ enemy: EnemyEntity) {
        enemies.removeAll { $0 === enemy }
        enemy.playDeathAnimation()
    }
}
