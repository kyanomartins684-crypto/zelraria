//
//  ZelrariaScene.swift
//  Zelraria
//
//  The heart of the game: world rendering, player control, combat resolution,
//  camera tracking, the level guardian and waygate, village NPCs, relic dash,
//  dungeon discovery and the minimap feed.
//

import SpriteKit
import UIKit

final class ZelrariaScene: SKScene, SKPhysicsContactDelegate {

    // MARK: Dependencies

    let bridge: GameBridge
    let input: InputState
    let world: WorldGenerator
    let level: LevelDefinition
    let player = PlayerEntity()
    let enemyManager = EnemyManager()
    private var ambientEffects: AmbientEffects?
    private let miningSystem: MiningSystem
    private let unlockedNPCs: [NPCID]

    // MARK: Nodes

    private let cameraNode = SKCameraNode()
    private var miningHighlight: SKShapeNode?
    private var caveOverlay: SKShapeNode?
    private var damageFlash: SKShapeNode?
    private let waygateNode = SKNode()
    private var waygateRing: SKShapeNode?
    private var waygateCore: SKShapeNode?
    private var waygateLabel: SKLabelNode?

    // MARK: Timing

    private var hasSetUp = false
    private var lastUpdate: TimeInterval = 0
    private var lastAttack: TimeInterval = 0
    private var lastMine: TimeInterval = 0
    private var lastDash: TimeInterval = -10
    private var lastMinimap: TimeInterval = 0
    private var lastDepthPush: TimeInterval = 0
    private var cachedVisibleSize: CGSize = .zero
    private var swingCounter = 0

    // MARK: Dash (Grapple Vine / Gale Dash)

    private var dashRemaining: TimeInterval = 0
    private var dashDirection = CGVector.zero

    // MARK: Level flow

    private var completedThisLevel = false

    // MARK: Camera

    private var cameraTarget = CGPoint.zero
    private var cameraOffset = CGPoint.zero
    private var shakeRemaining: CGFloat = 0
    private var shakeStrength: CGFloat = 0

    // MARK: Dungeon bookkeeping

    private var announcedDungeons: Set<String> = []
    private var currentDungeonName: String?

    private static let attackStamina: Double = 7
    private static let mineStamina: Double = 5
    private static let spinMineStamina: Double = 10
    private static let spinMineCooldown: TimeInterval = 0.62
    private static let spinHoldThreshold: TimeInterval = 0.32

    // MARK: Controller combat state (attack combo, Spin-Mine, relics)

    private var attackHoldTime: TimeInterval = 0
    private var controllerSpinLatched = false
    private var lastSpinMine: TimeInterval = -10
    private var spinCounter = 0
    private var comboIndex = 0
    private var relicCycle = 0
    private var footstepAccumulator: TimeInterval = 0
    private var lastRelicUse: TimeInterval = -10
    private var lastGogglesPulse: TimeInterval = -10
    private var boomerangCounter = 0
    private var bombCounter = 0
    private var lastBombId = 0
    private var boomerangs: [BoomerangShot] = []
    private var bombs: [BlastBombShot] = []
    private var pendingDeath = false
    private var deathSequenceTimer: TimeInterval = 0

    // MARK: Screenshot harness hooks

    var captureMode = false
    var captureScenario: CaptureScenario?

    // MARK: - Init

    init(size: CGSize, state: GameStateManager, seed: UInt64, levelID: Int, npcs: [NPCID]) {
        self.bridge = state.bridge
        self.input = state.input
        self.level = GameContent.level(levelID)
        self.unlockedNPCs = npcs
        let generator = WorldGenerator(seed: seed &+ UInt64(levelID) &* 7919)
        self.world = generator
        self.miningSystem = MiningSystem(bridge: state.bridge)
        super.init(size: size)
        self.scaleMode = .resizeFill
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("ZelrariaScene is created in code only.")
    }

    // MARK: - Scene lifecycle

    override func didMove(to view: SKView) {
        guard !hasSetUp else { return }
        hasSetUp = true

        scaleMode = .resizeFill
        backgroundColor = level.act.skyColor
        physicsWorld.gravity = .zero
        physicsWorld.contactDelegate = self

        enemyManager.scene = self
        enemyManager.level = level
        miningSystem.scene = self

        setupBackdrop()
        world.tileMap.color = level.act.tileTint
        world.tileMap.colorBlendFactor = level.act.tileBlend
        addChild(world.tileMap)
        addChild(player)
        player.position = world.playerSpawn
        syncWeaponVisual()

        setupWaygate()
        addVillageNPCs()
        setupCamera()
        setupOverlays()

        let effects = AmbientEffects(scene: self, world: world, level: level)
        effects.install()
        ambientEffects = effects

        player.onLand = { [weak self] point in
            guard let self else { return }
            self.spawnBurst(at: point, color: UIColor(red: 0.84, green: 0.77, blue: 0.62, alpha: 0.75),
                            count: 7, speed: 8...34, size: 4)
        }

        _ = ControllerService.shared.consumeHotbarStep()
        _ = ControllerService.shared.consumeJump()
        _ = ControllerService.shared.consumeRelic()

        lastUpdate = 0
        if captureMode {
            CaptureDirector.shared.configure(scene: self)
        } else {
            enemyManager.spawnGuardian(at: world.waygatePoint)
            announceLevelStart()
        }
        setWaygate(open: enemyManager.guardianDefeated)
        rebuildMinimap()
    }

    // MARK: - Screenshot harness hooks

    func captureFreezeSpawns() {
        captureMode = true
        enemyManager.captureFreezeSpawns = true
        enemyManager.resetAllForRespawn()
        completedThisLevel = false
        pendingDeath = false
        deathSequenceTimer = 0
        setWaygate(open: true)
    }

    func capturePlacePlayer(at point: CGPoint, facing: CGVector) {
        player.position = point
        player.resetForRespawn()
        player.face(facing)
        cameraTarget = point
        cameraNode.position = point
        input.reset()
    }

    private func announceLevelStart() {
        bridge.showToast("Act \(level.act.numeral) · \(level.name)")
        if let guardian = level.guardian, guardian.isBoss {
            bridge.showToast("\(guardian.displayName) holds the waygate")
        } else if let guardian = level.guardian {
            bridge.showToast("\(guardian.displayName) guards the waygate")
        } else {
            bridge.showToast("Find the waygate east of camp")
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard hasSetUp else { return }
        applyCameraScale()
        clampCameraTarget()
    }

    private func setupBackdrop() {
        let backdrop = SKSpriteNode(texture: TextureFactory.skyTexture())
        backdrop.size = world.worldSize
        backdrop.anchorPoint = .zero
        backdrop.position = .zero
        backdrop.zPosition = -20
        backdrop.color = level.act.backdropTint
        backdrop.colorBlendFactor = level.act.backdropBlend
        addChild(backdrop)

        let haze = SKSpriteNode(color: level.act.accent.withAlphaComponent(0.14),
                                size: CGSize(width: world.worldSize.width, height: 40))
        haze.anchorPoint = .zero
        haze.position = CGPoint(x: 0, y: CGFloat(world.rows) * WorldGenerator.tileSize * 0.58)
        haze.zPosition = -19
        addChild(haze)
    }

    private func setupCamera() {
        cameraNode.zPosition = 1000
        addChild(cameraNode)
        camera = cameraNode
        applyCameraScale()
        cameraTarget = player.position
        cameraNode.position = cameraTarget
    }

    private func applyCameraScale() {
        let desiredVisibleHeight: CGFloat = 316
        let scale = max(0.75, min(1.8, desiredVisibleHeight / max(size.height, 1)))
        cameraNode.setScale(scale)
    }

    /// Screenshot harness: temporary zoom so big bosses fit in frame.
    func captureSetVisibleHeight(_ height: CGFloat) {
        let scale = max(0.75, min(1.8, height / max(size.height, 1)))
        cameraNode.setScale(scale)
    }

    private func setupOverlays() {
        let highlight = SKShapeNode(rectOf: CGSize(width: 30, height: 30), cornerRadius: 4)
        highlight.fillColor = GameColors.gold.withAlphaComponent(0.10)
        highlight.strokeColor = GameColors.gold
        highlight.lineWidth = 2
        highlight.zPosition = 6
        highlight.isHidden = true
        addChild(highlight)
        miningHighlight = highlight

        let darkness = SKShapeNode(rectOf: CGSize(width: 4000, height: 4000))
        darkness.fillColor = UIColor.black
        darkness.strokeColor = .clear
        darkness.alpha = 0
        darkness.zPosition = 40
        cameraNode.addChild(darkness)
        caveOverlay = darkness

        let flash = SKShapeNode(rectOf: CGSize(width: 4000, height: 4000))
        flash.fillColor = GameColors.blood
        flash.strokeColor = .clear
        flash.alpha = 0
        flash.zPosition = 50
        cameraNode.addChild(flash)
        damageFlash = flash
    }

    // MARK: - Waygate

    private func setupWaygate() {
        waygateNode.position = world.waygatePoint
        waygateNode.zPosition = 5

        let ring = SKShapeNode(circleOfRadius: 17)
        ring.fillColor = GameColors.crystal.withAlphaComponent(0.10)
        ring.strokeColor = GameColors.crystal
        ring.lineWidth = 2.4
        ring.glowWidth = 2
        waygateNode.addChild(ring)
        waygateRing = ring

        let core = SKShapeNode()
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 10))
        path.addLine(to: CGPoint(x: 8, y: 0))
        path.addLine(to: CGPoint(x: 0, y: -10))
        path.addLine(to: CGPoint(x: -8, y: 0))
        path.closeSubpath()
        core.path = path
        core.fillColor = GameColors.crystal
        core.strokeColor = UIColor.white.withAlphaComponent(0.8)
        core.lineWidth = 1
        waygateNode.addChild(core)
        waygateCore = core

        let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
        label.fontSize = 7.5
        label.fontColor = GameColors.parchment
        label.verticalAlignmentMode = .bottom
        label.position = CGPoint(x: 0, y: 24)
        waygateNode.addChild(label)
        waygateLabel = label

        addChild(waygateNode)
    }

    private func setWaygate(open: Bool) {
        let tint = open ? GameColors.gold : GameColors.blood
        waygateRing?.strokeColor = tint
        waygateRing?.fillColor = tint.withAlphaComponent(0.14)
        waygateCore?.fillColor = tint
        waygateLabel?.text = open ? "WAYGATE OPEN" : "SEALED"
        waygateLabel?.fontColor = tint
        waygateNode.removeAction(forKey: "waygatePulse")
        waygateCore?.run(.repeatForever(.sequence([
            .scale(to: open ? 1.22 : 0.86, duration: 0.7),
            .scale(to: 1.0, duration: 0.7)
        ])), withKey: "waygatePulse")
        waygateRing?.run(.repeatForever(.rotate(byAngle: open ? 1.2 : -0.5, duration: open ? 1.4 : 3.0)), withKey: "waygateSpin")
    }

    // MARK: - Village NPCs

    private func addVillageNPCs() {
        guard level.id == 1 else { return }
        let offsets: [NPCID: CGFloat] = [.orin: 66, .lyra: 102, .bram: -62, .tink: -98, .vesper: -134]

        for npcID in unlockedNPCs {
            guard let offset = offsets[npcID] else { continue }
            let def = GameContent.npc(npcID)
            let node = SKNode()
            node.name = "npc-\(npcID.rawValue)"
            node.position = CGPoint(x: world.playerSpawn.x + offset, y: world.playerSpawn.y)
            node.zPosition = 8

            let shadow = SKShapeNode(ellipseOf: CGSize(width: 26, height: 8))
            shadow.fillColor = UIColor.black.withAlphaComponent(0.25)
            shadow.strokeColor = .clear
            shadow.position = CGPoint(x: 0, y: -12)
            node.addChild(shadow)

            let ring = SKShapeNode(circleOfRadius: 13)
            ring.fillColor = def.tint.withAlphaComponent(0.2)
            ring.strokeColor = def.tint
            ring.lineWidth = 1.6
            node.addChild(ring)

            if let texture = TextureFactory.symbolTexture(def.symbol, pointSize: 22, color: def.tint) {
                let icon = SKSpriteNode(texture: texture)
                icon.size = CGSize(width: 19, height: 19)
                icon.position = CGPoint(x: 0, y: 1)
                node.addChild(icon)
            }

            let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
            label.text = def.name
            label.fontSize = 8
            label.fontColor = GameColors.parchment
            label.verticalAlignmentMode = .bottom
            label.position = CGPoint(x: 0, y: 16)
            node.addChild(label)

            addChild(node)
            // A gentle idle bob so villagers read as alive.
            node.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 1.6, duration: 0.9),
                .moveBy(x: 0, y: -1.6, duration: 0.9)
            ])))
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard hasSetUp, let touch = touches.first else { return }
        let location = touch.location(in: self)
        for node in nodes(at: location) {
            var candidate: SKNode? = node
            while let current = candidate {
                if let name = current.name, name.hasPrefix("npc-") {
                    bridge.npcTapped(String(name.dropFirst(4)))
                    return
                }
                candidate = current.parent
            }
        }
    }

    // MARK: - Frame update

    override func update(_ currentTime: TimeInterval) {
        guard hasSetUp else { return }
        if lastUpdate == 0 {
            lastUpdate = currentTime
            return
        }
        let dt = min(0.05, max(0, currentTime - lastUpdate))
        lastUpdate = currentTime
        guard dt > 0 else { return }

        if captureMode {
            CaptureDirector.shared.tick(scene: self, dt: dt, now: currentTime)
        }

        syncWeaponVisual()
        let controller = ControllerService.shared
        let padMove = controller.moveVector
        let moveInput: CGVector = padMove.length > input.move.length ? padMove : input.move
        let aimInput = controller.rightStick

        // LB / RB switch the hotbar.
        let hotbarStep = controller.consumeHotbarStep()
        if hotbarStep != 0, !completedThisLevel, !pendingDeath {
            bridge.cycleHotbar(hotbarStep)
        }

        // A / Cross, the JUMP button and the keyboard. Queue into the player's
        // buffer/coyote logic and track whether the button is still held.
        let padJump = controller.consumeJump()
        player.jumpHeld = controller.showsControllerUI ? controller.jumpHeld : input.jumpHeld
        if padJump || input.jumpRequested {
            input.jumpRequested = false
            if !completedThisLevel, !pendingDeath {
                if !padJump { player.jumpHeld = input.jumpHeld }
                if player.isGrounded { AudioService.shared.play(.jump) }
                player.requestJump()
            }
        }

        // Y / Triangle uses the next owned relic.
        if input.relicRequested || controller.consumeRelic() {
            input.relicRequested = false
            performRelicUse(now: currentTime, direction: moveInput)
        }

        if input.dashRequested || controller.consumeDash() {
            input.dashRequested = false
            if !pendingDeath { tryStartDash(now: currentTime) }
        }

        if pendingDeath {
            deathSequenceTimer -= dt
            player.update(dt: dt, input: .zero, world: world, speedMultiplier: 1, aim: .zero)
            if deathSequenceTimer <= 0 {
                pendingDeath = false
                input.reset()
                bridge.playerDied()
            }
        } else if dashRemaining > 0 {
            dashRemaining = max(0, dashRemaining - dt)
            if completedThisLevel { dashRemaining = 0 }
            player.update(dt: dt, input: dashDirection, world: world, speedMultiplier: 3.1, aim: aimInput)
        } else {
            player.update(dt: dt, input: moveInput, world: world,
                          speedMultiplier: 1 + bridge.loadout.moveSpeedBonus, aim: aimInput)
        }

        updateRelicShots(dt: dt)

        if !completedThisLevel && !pendingDeath {
            handleActions(dt: dt, now: currentTime, moveInput: moveInput)
            enemyManager.update(dt: dt, now: currentTime, player: player, world: world)
            checkWaygate()
        }
        updateCamera(dt: dt)
        updateMiningHighlight()
        updateDungeonDiscovery()
        updateAtmosphere(dt: dt)
        ambientEffects?.update(dt: dt,
                               camera: cameraNode.position,
                               player: player.position,
                               grounded: player.isGrounded,
                               depth: world.depthMeters(at: player.position),
                               time: currentTime,
                               visibleSize: currentVisibleSize())
        pushDepth(now: currentTime)
        rebuildMinimapIfNeeded(now: currentTime)
    }

    private func checkWaygate() {
        guard !captureMode, !completedThisLevel, enemyManager.guardianDefeated else { return }
        guard player.position.distance(to: world.waygatePoint) < 30 else { return }
        completedThisLevel = true
        dashRemaining = 0
        input.reset()
        spawnBurst(at: world.waygatePoint, color: GameColors.gold, count: 26, speed: 30...150, size: 5)
        shakeCamera(strength: 8, duration: 0.4)
        Haptics.success()
        bridge.levelCompleted()
    }

    private func handleActions(dt: TimeInterval, now: TimeInterval, moveInput: CGVector) {
        guard !player.isDead else { return }
        // X / Square, touch STRIKE or keyboard J: tap swings the Pick-Blade,
        // holding it starts a Spin-Mine.
        // Soft footsteps while walking on the ground.
        if player.isGrounded && dashRemaining <= 0 && abs(moveInput.dx) > 0.25 {
            footstepAccumulator += dt
            if footstepAccumulator >= 0.27 {
                footstepAccumulator = 0
                AudioService.shared.play(.footstep)
            }
        } else {
            footstepAccumulator = 0
        }

        let controller = ControllerService.shared
        let padAttack = controller.attackHeld || input.attackHeld
        if padAttack {
            attackHoldTime += dt
            if attackHoldTime >= Self.spinHoldThreshold && !controllerSpinLatched {
                controllerSpinLatched = true
                tryStartSpinMine(now: now)
            }
        } else {
            attackHoldTime = 0
            controllerSpinLatched = false
        }

        let wantsSwing = (padAttack && !controllerSpinLatched) || (player.attackBufferTimer > 0)
        if wantsSwing, now - lastAttack >= Self.attackCooldown, bridge.stamina >= Self.attackStamina {
            if player.attackBufferTimer > 0 { player.attackBufferTimer = 0 }
            performAttack(now: now)
        } else if wantsSwing {
            player.requestAttack()
        }

        let spinning = controllerSpinLatched || input.spinMineHeld
        if spinning, now - lastSpinMine >= Self.spinMineCooldown, bridge.stamina >= Self.spinMineStamina {
            tryStartSpinMine(now: now)
        }

        let cooldown = max(0.08, bridge.loadout.mineCooldown)
        if (input.mineHeld || controller.mineHeld), now - lastMine >= cooldown, bridge.stamina >= Self.mineStamina {
            performMine(now: now)
        }
    }

    // MARK: - Spin-Mine

    @discardableResult
    private func tryStartSpinMine(now: TimeInterval) -> Bool {
        guard !pendingDeath, !player.isDead else { return false }
        guard now - lastSpinMine >= Self.spinMineCooldown else { return false }
        guard bridge.stamina >= Self.spinMineStamina else { return false }
        lastSpinMine = now
        AudioService.shared.play(.spin)
        player.startSpinMine(duration: 0.52)
        bridge.spendStamina(Self.spinMineStamina)
        spinCounter += 1
        let spinID = -spinCounter
        let center = player.position

        // Clear a 3x3 chunk of breakable tiles around the tile the hero faces.
        let facing = player.facing.length > 0.01 ? player.facing.normalized : CGVector(dx: 1, dy: 0)
        let anchor = CGPoint(x: center.x + facing.dx * WorldGenerator.tileSize * 0.9,
                             y: center.y + facing.dy * WorldGenerator.tileSize * 0.9)
        let anchorTile = world.tileCoordinate(for: anchor)
        var broken = 0
        for dc in -1...1 {
            for dr in -1...1 {
                let col = anchorTile.col + dc
                let row = anchorTile.row + dr
                let kind = world.tile(col: col, row: row)
                guard kind.isSolid, kind != .bedrock,
                      bridge.loadout.toolTier >= kind.requiredTier,
                      let drop = kind.drop else { continue }
                guard world.setTile(.air, col: col, row: row) else { continue }
                broken += 1
                let point = world.worldPoint(col: col, row: row)
                spawnMiningBurst(at: point, color: kind.minimapColor)
                for _ in 0..<drop.amount {
                    dropItem(drop.item, count: 1, at: point)
                }
                bridge.blockMined()
                bridge.awardScore(1)
            }
        }
        if broken > 0 {
            bridge.addAether(bridge.loadout.aetherOnMine)
        }

        // Batter every foe caught in the whirl.
        for enemy in enemyManager.enemies where enemy.isAlive {
            let reach = 46 + enemy.kind.radius * 0.6
            guard enemy.position.distance(to: center) < reach else { continue }
            hit(enemy: enemy, swingID: spinID)
        }

        // Crystal whirl ring, sparks and shake.
        let ring = SKShapeNode(circleOfRadius: 18)
        ring.strokeColor = GameColors.crystal
        ring.lineWidth = 4.5
        ring.glowWidth = 2.5
        ring.fillColor = GameColors.crystal.withAlphaComponent(0.10)
        ring.position = center
        ring.zPosition = 15
        addChild(ring)
        ring.run(.sequence([
            .group([.scale(to: 2.1, duration: 0.42), .fadeOut(withDuration: 0.42),
                    .rotate(byAngle: 2.2, duration: 0.42)]),
            .removeFromParent()
        ]))
        spawnBurst(at: center, color: GameColors.crystal, count: 12, speed: 40...110, size: 4)
        shakeCamera(strength: 3, duration: 0.14)
        Haptics.hit()
        return true
    }

    // MARK: - Relics (Y / Triangle)

    private func performRelicUse(now: TimeInterval, direction: CGVector) {
        guard !pendingDeath, !player.isDead, !completedThisLevel else { return }
        guard now - lastRelicUse >= 0.5 else { return }
        lastRelicUse = now
        AudioService.shared.play(.relic)

        var options: [String] = []
        if bridge.relics.contains("boomerang") { options.append("boomerang") }
        if bridge.relics.contains("blastBombs") { options.append("blastBombs") }
        if bridge.loadout.dashUnlocked { options.append("dash") }
        if bridge.relics.contains("goggles") { options.append("goggles") }
        guard !options.isEmpty else {
            bridge.showToast("No relic yet — clear Level 2 for the Grapple Vine")
            return
        }
        let choice = options[relicCycle % options.count]
        relicCycle += 1
        let facing = player.facing.length > 0.01 ? player.facing.normalized : CGVector(dx: 1, dy: 0)
        switch choice {
        case "boomerang":
            throwBoomerang(direction: direction.length > 0.2 ? direction.normalized : facing)
            bridge.showToast("Boomerang of Echoes")
        case "blastBombs":
            lobBomb(direction: direction.length > 0.2 ? direction.normalized : facing)
            bridge.showToast("Blast Bomb")
        case "dash":
            tryStartDash(now: now)
        default:
            pulseGoggles(now: now)
            bridge.showToast("Goggles of Sight")
        }
    }

    private func throwBoomerang(direction: CGVector) {
        boomerangCounter += 1
        let node = SKNode()
        node.zPosition = 14

        let path = CGMutablePath()
        path.addArc(center: .zero, radius: 11, startAngle: -1.05, endAngle: 1.05, clockwise: false)
        path.addArc(center: CGPoint(x: 5.6, y: 0), radius: 9.4, startAngle: 0.92, endAngle: -0.92, clockwise: true)
        path.closeSubpath()
        let body = SKShapeNode(path: path)
        body.fillColor = GameColors.crystal
        body.strokeColor = GameColors.ink
        body.lineWidth = 1.4
        body.glowWidth = 1.5
        node.addChild(body)

        let shine = SKShapeNode(path: CGPath(ellipseIn: CGRect(x: -9, y: 4, width: 4, height: 2), transform: nil))
        shine.fillColor = UIColor.white.withAlphaComponent(0.8)
        shine.strokeColor = .clear
        node.addChild(shine)

        node.position = CGPoint(x: player.position.x + direction.dx * 18,
                                y: player.position.y + direction.dy * 18 + 4)
        addChild(node)
        boomerangs.append(BoomerangShot(node: node, id: boomerangCounter, velocity: direction * 300))
        spawnBurst(at: node.position, color: GameColors.crystal, count: 5, speed: 15...40, size: 3)
    }

    private func lobBomb(direction: CGVector) {
        bombCounter += 1
        let node = SKNode()
        node.zPosition = 14

        let ball = SKShapeNode(circleOfRadius: 6.2)
        ball.fillColor = UIColor(red: 0.16, green: 0.17, blue: 0.22, alpha: 1)
        ball.strokeColor = GameColors.ink
        ball.lineWidth = 1.5
        node.addChild(ball)
        let shine = SKShapeNode(circleOfRadius: 2.0)
        shine.fillColor = UIColor.white.withAlphaComponent(0.35)
        shine.strokeColor = .clear
        shine.position = CGPoint(x: -2, y: 2.4)
        node.addChild(shine)
        let band = SKShapeNode(path: CGPath(rect: CGRect(x: -6.2, y: -1.2, width: 12.4, height: 2.2), transform: nil))
        band.fillColor = GameColors.gold
        band.strokeColor = .clear
        node.addChild(band)
        let fuse = SKShapeNode(path: CGPath(rect: CGRect(x: -0.8, y: 5.4, width: 1.6, height: 4), transform: nil))
        fuse.fillColor = Palette_woodLight
        fuse.strokeColor = .clear
        node.addChild(fuse)
        let ember = SKShapeNode(circleOfRadius: 2.2)
        ember.fillColor = ItemID.magmaCore.tint
        ember.strokeColor = .clear
        ember.glowWidth = 2
        ember.position = CGPoint(x: 0, y: 9)
        ember.name = "ember"
        node.addChild(ember)
        ember.run(.repeatForever(.sequence([.scale(to: 1.35, duration: 0.12), .scale(to: 0.85, duration: 0.12)])))

        node.position = CGPoint(x: player.position.x + direction.dx * 16,
                                y: player.position.y + direction.dy * 16 + 4)
        addChild(node)
        bombs.append(BlastBombShot(node: node, velocity: direction * 170,
                                   damage: max(5, bridge.loadout.weaponDamage + 3),
                                   swingID: -(100000 + bombCounter)))
        spawnBurst(at: node.position, color: ItemID.magmaCore.tint, count: 4, speed: 10...26, size: 3)
    }

    private let Palette_woodLight = UIColor(red: 0.70, green: 0.52, blue: 0.32, alpha: 1)

    private func pulseGoggles(now: TimeInterval) {
        guard now - lastGogglesPulse >= 2.2 else { return }
        lastGogglesPulse = now
        let center = world.tileCoordinate(for: player.position)
        let radius = 7
        for dc in -radius...radius {
            for dr in -radius...radius {
                let col = center.col + dc
                let row = center.row + dr
                let kind = world.tile(col: col, row: row)
                guard kind == .ironOre || kind == .goldOre || kind == .crystalOre else { continue }
                let marker = SKShapeNode(rectOf: CGSize(width: 27, height: 27), cornerRadius: 4)
                marker.strokeColor = GameColors.gold
                marker.fillColor = GameColors.gold.withAlphaComponent(0.10)
                marker.lineWidth = 1.4
                marker.glowWidth = 0.8
                marker.position = world.worldPoint(col: col, row: row)
                marker.zPosition = 6
                addChild(marker)
                marker.run(.sequence([
                    .repeat(.sequence([.fadeAlpha(to: 0.35, duration: 0.25),
                                       .fadeAlpha(to: 1.0, duration: 0.25)]), count: 3),
                    .fadeOut(withDuration: 0.3),
                    .removeFromParent()
                ]))
            }
        }
        let ring = SKShapeNode(circleOfRadius: 20)
        ring.strokeColor = GameColors.gold
        ring.lineWidth = 2.5
        ring.fillColor = .clear
        ring.position = player.position
        ring.zPosition = 7
        addChild(ring)
        ring.run(.sequence([
            .group([.scale(to: 6.5, duration: 0.55), .fadeOut(withDuration: 0.55)]),
            .removeFromParent()
        ]))
    }

    private func currentVisibleSize() -> CGSize {
        let width = size.width * cameraNode.xScale
        let height = size.height * cameraNode.yScale
        if cachedVisibleSize.width != width || cachedVisibleSize.height != height {
            cachedVisibleSize = CGSize(width: width, height: height)
        }
        return cachedVisibleSize
    }

    private func updateRelicShots(dt: TimeInterval) {
        // Boomerangs fly out, turn around, then home back to the hero.
        if !boomerangs.isEmpty {
            var index = 0
            while index < boomerangs.count {
                let shot = boomerangs[index]
                shot.life -= dt
                var keep = true

                if shot.returning {
                    let toPlayer = player.position - shot.node.position
                    if toPlayer.length < 20 || shot.life <= 0 {
                        shot.node.removeFromParent()
                        keep = false
                    } else {
                        shot.velocity = toPlayer.normalized * 360
                    }
                } else {
                    shot.velocity = shot.velocity * CGFloat(exp(-0.55 * dt))
                    if shot.life < 1.05 || shot.velocity.length < 60 {
                        shot.returning = true
                    }
                }

                if keep {
                    let next = shot.node.position + shot.velocity * CGFloat(dt)
                    if world.collides(center: next, radius: 6) {
                        shot.returning = true
                    } else {
                        shot.node.position = next
                    }
                    shot.node.zRotation += CGFloat(dt) * 20

                    for enemy in enemyManager.enemies where enemy.isAlive {
                        let key = ObjectIdentifier(enemy)
                        if !shot.hit.contains(key),
                           enemy.position.distance(to: shot.node.position) < enemy.kind.radius + 12 {
                            shot.hit.insert(key)
                            hit(enemy: enemy, swingID: -shot.id)
                        }
                    }
                    if shot.life <= 0 {
                        shot.node.removeFromParent()
                        keep = false
                    }
                }

                if keep {
                    index += 1
                } else {
                    boomerangs.remove(at: index)
                }
            }
        }

        // Blast Bombs arc out and detonate.
        if !bombs.isEmpty {
            var index = 0
            while index < bombs.count {
                let bomb = bombs[index]
                bomb.fuse -= dt
                bomb.node.position = bomb.node.position + bomb.velocity * CGFloat(dt)
                bomb.velocity = bomb.velocity * CGFloat(exp(-3.2 * dt))
                bomb.node.zRotation += CGFloat(dt) * 5
                if bomb.fuse <= 0 {
                    detonate(bomb)
                    bomb.node.removeFromParent()
                    bombs.remove(at: index)
                    continue
                }
                index += 1
            }
        }
    }

    private func detonate(_ bomb: BlastBombShot) {
        let center = bomb.node.position
        let radius: CGFloat = 72

        let ring = SKShapeNode(circleOfRadius: 16)
        ring.strokeColor = ItemID.magmaCore.tint
        ring.lineWidth = 5
        ring.glowWidth = 3
        ring.fillColor = ItemID.magmaCore.tint.withAlphaComponent(0.22)
        ring.position = center
        ring.zPosition = 15
        addChild(ring)
        ring.run(.sequence([
            .group([.scale(to: 4.4, duration: 0.30), .fadeOut(withDuration: 0.30)]),
            .removeFromParent()
        ]))
        spawnBurst(at: center, color: ItemID.magmaCore.tint, count: 22, speed: 40...140, size: 5)
        spawnBurst(at: center, color: GameColors.gold, count: 10, speed: 30...100, size: 4)
        shakeCamera(strength: 7, duration: 0.28)
        Haptics.heavy()

        for enemy in enemyManager.enemies where enemy.isAlive {
            guard enemy.position.distance(to: center) < radius + enemy.kind.radius * 0.5 else { continue }
            hit(enemy: enemy, swingID: bomb.swingID)
            let away = (enemy.position - center).normalized
            enemy.applyKnockback(away * 220)
        }

        // Crack a small pocket of weak tiles around the blast.
        let tileCenter = world.tileCoordinate(for: center)
        for dc in -1...1 {
            for dr in -1...1 {
                let col = tileCenter.col + dc
                let row = tileCenter.row + dr
                let kind = world.tile(col: col, row: row)
                guard kind.isSolid, kind != .bedrock, bridge.loadout.toolTier >= kind.requiredTier,
                      let drop = kind.drop else { continue }
                guard world.setTile(.air, col: col, row: row) else { continue }
                let point = world.worldPoint(col: col, row: row)
                spawnMiningBurst(at: point, color: kind.minimapColor)
                for _ in 0..<drop.amount { dropItem(drop.item, count: 1, at: point) }
                bridge.blockMined()
            }
        }
    }

    private func syncWeaponVisual() {
        let tier = max(1, min(7, bridge.loadout.toolTier))
        if player.weaponTier != tier {
            player.setWeaponTier(tier)
        }
    }

    // MARK: - Dash

    private func tryStartDash(now: TimeInterval) {
        guard bridge.loadout.dashUnlocked else {
            bridge.showToast("Clear the Sunken Briars to earn the Grapple Vine")
            return
        }
        guard now - lastDash >= 0.55 else { return }
        let cost = bridge.loadout.dashCost
        guard bridge.spendAether(cost) else {
            bridge.showToast("Not enough Aether")
            return
        }
        lastDash = now
        let padMove = ControllerService.shared.moveVector
        let move = padMove.length > input.move.length ? padMove : input.move
        var direction = move.length > 0.2 ? move.normalized : player.facing.normalized
        if direction.length < 0.1 {
            direction = CGVector(dx: 1, dy: 0)
        }
        dashDirection = direction
        dashRemaining = 0.16
        AudioService.shared.play(.dash)
        player.beginInvulnerability(duration: 0.32)
        spawnBurst(at: player.position, color: GameColors.crystal, count: 9, speed: 20...60, size: 4)
        Haptics.tap()
    }

    // MARK: - Combat

    private static let attackCooldown: TimeInterval = 0.34

    private func performAttack(now: TimeInterval) {
        // Light aim assist: snap toward the nearest enemy when no right-stick aim.
        let controller = ControllerService.shared
        if controller.rightStick.length < 0.15 {
            let nearest = enemyManager.enemies.min { a, b in
                a.position.distance(to: player.position) < b.position.distance(to: player.position)
            }
            if let e = nearest, e.position.distance(to: player.position) < 260 {
                let dir = (e.position - player.position)
                let angle = atan2(dir.dy, dir.dx)
                let facingAngle = atan2(player.facing.dy, player.facing.dx)
                var diff = angle - facingAngle
                while diff > .pi { diff -= 2 * .pi }
                while diff < -.pi { diff += 2 * .pi }
                if abs(diff) < 0.35 {
                    player.face(dir)
                }
            }
        }
        // Three-hit combo: every quick follow-up changes the swing.
        let combo = now - lastAttack < 0.78 ? (comboIndex % 3) : 0
        guard player.startSwordSwing(combo: combo) else { return }
        AudioService.shared.play(.swing)
        lastAttack = now
        comboIndex = combo + 1
        bridge.spendStamina(Self.attackStamina)
        swingCounter += 1
        let swingID = swingCounter

        let facing = player.facing.length > 0.01 ? player.facing.normalized : CGVector(dx: 0, dy: -1)
        let hitbox = SKNode()
        hitbox.name = "swordHitbox"
        hitbox.position = CGPoint(x: player.position.x + facing.dx * 26,
                                  y: player.position.y + facing.dy * 26)
        hitbox.zRotation = atan2(facing.dy, facing.dx)

        let body = SKPhysicsBody(rectangleOf: combo == 2 ? CGSize(width: 58, height: 44) : CGSize(width: 50, height: 36))
        body.isDynamic = false
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.playerAttack
        body.collisionBitMask = 0
        body.contactTestBitMask = PhysicsCategory.enemy
        hitbox.physicsBody = body
        hitbox.userData = NSMutableDictionary()
        hitbox.userData?["swing"] = NSNumber(value: swingID)
        addChild(hitbox)

        let arc = SKShapeNode()
        arc.path = swingArcPath(combo: combo)
        arc.position = player.position
        arc.zRotation = player.facingAngle
        arc.xScale = combo == 1 ? -1 : 1
        arc.fillColor = .clear
        arc.strokeColor = combo == 2
            ? GameColors.gold.withAlphaComponent(0.92)
            : UIColor.white.withAlphaComponent(0.85)
        arc.lineWidth = combo == 2 ? 6 : 5
        arc.glowWidth = combo == 2 ? 3 : 2
        arc.alpha = 0.9
        arc.zPosition = 15
        addChild(arc)
        arc.run(.sequence([
            .group([.fadeOut(withDuration: 0.16), .scale(to: 1.22, duration: 0.16)]),
            .removeFromParent()
        ]))

        hitbox.run(.sequence([.wait(forDuration: 0.13), .removeFromParent()]))
        Haptics.tap()
    }

    private func swingArcPath(combo: Int) -> CGPath {
        let path = CGMutablePath()
        switch ((combo % 3) + 3) % 3 {
        case 1:
            path.addArc(center: .zero, radius: 35, startAngle: -1.05, endAngle: 1.05, clockwise: false)
        case 2:
            path.addArc(center: .zero, radius: 40, startAngle: -1.15, endAngle: 1.15, clockwise: false)
        default:
            path.addArc(center: .zero, radius: 36, startAngle: -0.95, endAngle: 0.95, clockwise: false)
        }
        return path
    }

    func didBegin(_ contact: SKPhysicsContact) {
        let categoryA = contact.bodyA.categoryBitMask
        let categoryB = contact.bodyB.categoryBitMask

        if (categoryA == PhysicsCategory.playerAttack && categoryB == PhysicsCategory.enemy) ||
            (categoryB == PhysicsCategory.playerAttack && categoryA == PhysicsCategory.enemy) {
            let enemyNode = categoryA == PhysicsCategory.enemy ? contact.bodyA.node : contact.bodyB.node
            let hitNode = categoryA == PhysicsCategory.playerAttack ? contact.bodyA.node : contact.bodyB.node
            if let enemy = enemyNode as? EnemyEntity, let hitbox = hitNode,
               let swingNumber = hitbox.userData?["swing"] as? NSNumber {
                hit(enemy: enemy, swingID: swingNumber.intValue)
            }
            return
        }

        if (categoryA == PhysicsCategory.player && categoryB == PhysicsCategory.enemy) ||
            (categoryB == PhysicsCategory.player && categoryA == PhysicsCategory.enemy) {
            let enemyNode = categoryA == PhysicsCategory.enemy ? contact.bodyA.node : contact.bodyB.node
            if let enemy = enemyNode as? EnemyEntity, enemy.isAlive {
                if enemy.canTouchPlayer() {
                    enemy.markTouchedPlayer()
                }
                hurtPlayer(amount: enemy.damage, from: enemy.position)
            }
        }
    }

    private func hit(enemy: EnemyEntity, swingID: Int) {
        guard enemy.isAlive, enemy.lastHitSwing != swingID else { return }
        enemy.lastHitSwing = swingID

        var damage = max(1, bridge.loadout.weaponDamage)
        // Boomerang of Echoes: every fourth swing echoes for 50% bonus damage.
        if bridge.loadout.echoStrike && swingCounter % 4 == 0 {
            damage += max(1, damage / 2)
        }
        let critical = Double.random(in: 0..<1) < bridge.loadout.critChance
        if critical {
            damage = Int((Double(damage) * 1.75).rounded())
        }

        let impulse = player.facing.normalized * (enemy.isBoss ? 90 : 240)
        let died = enemy.applyDamage(damage, knockback: impulse)
        spawnBurst(at: enemy.position, color: critical ? GameColors.gold : GameColors.parchment,
                   count: critical ? 10 : 6, speed: 40...90, size: critical ? 5 : 4)
        ambientEffects?.spawnSparks(at: enemy.position, color: critical ? GameColors.gold : GameColors.parchment)
        if critical {
            spawnFloatingText("CRIT \(damage)", at: CGPoint(x: enemy.position.x, y: enemy.position.y + 26), color: GameColors.gold)
        }
        shakeCamera(strength: critical ? 5 : 3, duration: 0.14)
        AudioService.shared.play(.hit)
        Haptics.hit()
        bridge.hitLanded()
        bridge.addAether(bridge.loadout.aetherOnHit)

        if enemy.isBoss {
            bridge.bossHealthChanged(enemy.healthFraction)
        }
        if died {
            defeat(enemy: enemy)
        }
    }

    private func defeat(enemy: EnemyEntity) {
        let position = enemy.position
        let kind = enemy.kind
        let wasGuardian = enemy === enemyManager.guardian
        spawnBurst(at: position, color: kind.tint, count: kind.isBoss ? 30 : 12, speed: 30...130, size: kind.isBoss ? 7 : 5)
        for drop in kind.drops {
            dropItem(drop.item, count: drop.count, at: position)
        }
        bridge.registerKill(kind)
        enemyManager.remove(enemy)
        enemyManager.noteDefeated(enemy)

        if kind.isBoss {
            shakeCamera(strength: 12, duration: 0.55)
            if enemyManager.guardianDefeated {
                setWaygate(open: true)
            }
        } else if wasGuardian {
            shakeCamera(strength: 8, duration: 0.4)
            setWaygate(open: true)
            bridge.showToast("The waygate opens. Step through it.")
        }
    }

    func hurtPlayer(amount: Int, from source: CGPoint) {
        guard hasSetUp, !captureMode, !completedThisLevel, !pendingDeath, !player.isInvulnerable, !player.isDead,
              bridge.health > 0 else { return }
        player.beginInvulnerability()
        player.flashHurt()
        let reduced = max(1, amount - bridge.loadout.defense)
        bridge.damagePlayer(reduced)
        let direction = (player.position - source).normalized
        player.applyKnockback(direction * 240)
        shakeCamera(strength: 7, duration: 0.26)
        flashDamageOverlay()
        Haptics.heavy()

        if bridge.health <= 0 {
            // Play the full death animation before the overlay appears.
            input.reset()
            dashRemaining = 0
            pendingDeath = true
            deathSequenceTimer = 0.85
            player.playDeath()
        }
    }

    private func flashDamageOverlay() {
        guard let flash = damageFlash else { return }
        flash.removeAllActions()
        flash.alpha = 0.26
        flash.run(.fadeAlpha(to: 0, duration: 0.35))
    }

    private func spawnFloatingText(_ text: String, at point: CGPoint, color: UIColor) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = 9
        label.fontColor = color
        label.position = point
        label.zPosition = 22
        addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 18, duration: 0.5), .fadeOut(withDuration: 0.5)]),
            .removeFromParent()
        ]))
    }

    // MARK: - Mining

    private func performMine(now: TimeInterval) {
        lastMine = now
        let cooldown = max(0.08, bridge.loadout.mineCooldown)
        let outcome = miningSystem.mine(player: player, world: world)
        switch outcome {
        case .broke:
            bridge.spendStamina(Self.mineStamina)
            bridge.addAether(bridge.loadout.aetherOnMine)
            shakeCamera(strength: 2, duration: 0.12)
            AudioService.shared.play(.mine)
        case .tooHard(let requiredTier):
            lastMine = now - cooldown + 0.35
            bridge.showToast("Requires \(MiningSystem.toolName(forTier: requiredTier))")
        case .nothingHere:
            lastMine = now - cooldown + 0.08
        }
    }

    private func updateMiningHighlight() {
        guard let highlight = miningHighlight else { return }
        guard let target = miningSystem.targetTile(for: player, world: world) else {
            highlight.isHidden = true
            return
        }
        let kind = world.tile(col: target.col, row: target.row)
        guard kind.isSolid else {
            highlight.isHidden = true
            return
        }
        highlight.isHidden = false
        highlight.position = world.worldPoint(col: target.col, row: target.row)
        let canBreak = bridge.loadout.toolTier >= kind.requiredTier
        highlight.strokeColor = canBreak ? GameColors.gold : GameColors.blood
        highlight.glowWidth = canBreak ? 0.6 : 1.4
        highlight.alpha = 0.55 + 0.25 * CGFloat(sin(lastUpdate * 6))
    }

    func spawnMiningBurst(at point: CGPoint, color: UIColor) {
        spawnBurst(at: point, color: color, count: 9, speed: 20...70, size: 4)
    }

    // MARK: - Currency drops

    func dropItem(_ item: ItemID, count: Int, at point: CGPoint) {
        let node = SKShapeNode(circleOfRadius: 6.5)
        node.fillColor = item.tint
        node.strokeColor = UIColor.white.withAlphaComponent(0.85)
        node.lineWidth = 1.2
        node.position = point
        node.zPosition = 14
        node.name = "drop"

        let core = SKShapeNode(circleOfRadius: 2.4)
        core.fillColor = UIColor.white.withAlphaComponent(0.75)
        core.strokeColor = .clear
        node.addChild(core)
        addChild(node)

        let bob = SKAction.repeatForever(.sequence([
            .moveBy(x: 0, y: 3, duration: 0.32),
            .moveBy(x: 0, y: -3, duration: 0.32)
        ]))
        node.run(bob, withKey: "bob")

        let wait = SKAction.wait(forDuration: 0.22)
        let stopBob = SKAction.run { node.removeAction(forKey: "bob") }
        let fly = SKAction.move(to: player.position, duration: 0.28)
        fly.timingMode = .easeIn
        let collect = SKAction.run { [weak self] in
            guard let self else { return }
            self.bridge.collect(item, count)
            Haptics.tap()
            node.removeFromParent()
        }
        node.run(.sequence([wait, stopBob, fly, collect]))
    }

    private func spawnBurst(at point: CGPoint, color: UIColor, count: Int, speed: ClosedRange<CGFloat>, size: CGFloat) {
        let texture = TextureFactory.dotTexture(diameter: size, color: color)
        for _ in 0..<max(1, count) {
            let particle = SKSpriteNode(texture: texture)
            particle.position = point
            particle.zPosition = 20
            addChild(particle)

            let angle = CGFloat.random(in: 0...(2 * .pi))
            let distance = CGFloat.random(in: speed)
            let move = SKAction.moveBy(x: cos(angle) * distance, y: sin(angle) * distance, duration: 0.36)
            move.timingMode = .easeOut
            particle.run(.sequence([
                .group([move, .fadeOut(withDuration: 0.36), .scale(to: 0.15, duration: 0.36)]),
                .removeFromParent()
            ]))
        }
    }

    // MARK: - Boss and guardian callbacks

    func onGuardianSpawned(name: String) {
        shakeCamera(strength: 4, duration: 0.2)
        Haptics.medium()
    }

    func onBossSpawned(name: String) {
        bridge.bossAppeared(name: name)
        bridge.showToast("\(name) awakens")
        shakeCamera(strength: 8, duration: 0.5)
    }

    func onBossEnraged(name: String) {
        bridge.noteBossEnraged(name)
        shakeCamera(strength: 9, duration: 0.45)
        if let boss = enemyManager.activeBoss {
            spawnBurst(at: boss.position, color: GameColors.blood, count: 18, speed: 30...110, size: 5)
        }
        Haptics.heavy()
    }

    func onBossDefeated() {
        bridge.bossDefeated()
        Haptics.success()
    }

    func performBossSlam(at point: CGPoint, amount: Int) {
        let ring = SKShapeNode(circleOfRadius: 18)
        ring.strokeColor = UIColor(red: 0.949, green: 0.494, blue: 0.329, alpha: 1)
        ring.lineWidth = 5
        ring.glowWidth = 4
        ring.fillColor = .clear
        ring.position = point
        ring.zPosition = 18
        addChild(ring)
        ring.run(.sequence([
            .group([.scale(to: 4.4, duration: 0.32), .fadeOut(withDuration: 0.32)]),
            .removeFromParent()
        ]))
        shakeCamera(strength: 6, duration: 0.25)

        // The shockwave lands after a short wind-up so the player can dash out.
        run(.sequence([
            .wait(forDuration: 0.32),
            .run { [weak self] in
                guard let self, !self.completedThisLevel else { return }
                if self.player.position.distance(to: point) < 80 {
                    self.hurtPlayer(amount: amount, from: point)
                }
            }
        ]))
    }

    private func updateDungeonDiscovery() {
        let dungeonName = world.dungeon(containing: player.position)?.name
        if dungeonName != currentDungeonName {
            currentDungeonName = dungeonName
            if let name = dungeonName, !announcedDungeons.contains(name) {
                announcedDungeons.insert(name)
                bridge.noteDungeonEntered(name)
            }
        }
    }

    // MARK: - Camera & atmosphere

    private func updateCamera(dt: TimeInterval) {
        let follow = min(1, CGFloat(dt) * 7.5)
        cameraTarget.x += (player.position.x - cameraTarget.x) * follow
        cameraTarget.y += (player.position.y - cameraTarget.y) * follow
        clampCameraTarget()

        if shakeRemaining > 0 {
            shakeRemaining = max(0, shakeRemaining - CGFloat(dt))
            let amount = shakeStrength * (shakeRemaining > 0 ? 1 : 0)
            cameraOffset.x = CGFloat.random(in: -amount...amount)
            cameraOffset.y = CGFloat.random(in: -amount...amount)
        } else {
            cameraOffset.x = 0
            cameraOffset.y = 0
        }

        if cameraOffset.x == 0 && cameraOffset.y == 0 {
            cameraNode.position = cameraTarget
        } else {
            var position = cameraTarget
            position.x += cameraOffset.x
            position.y += cameraOffset.y
            cameraNode.position = position
        }
    }

    private func clampCameraTarget() {
        let halfWidth = size.width * cameraNode.xScale / 2
        let halfHeight = size.height * cameraNode.yScale / 2
        let worldWidth = world.worldSize.width
        let worldHeight = world.worldSize.height

        if worldWidth > halfWidth * 2 {
            cameraTarget.x = min(max(cameraTarget.x, halfWidth), worldWidth - halfWidth)
        } else {
            cameraTarget.x = worldWidth / 2
        }
        if worldHeight > halfHeight * 2 {
            cameraTarget.y = min(max(cameraTarget.y, halfHeight), worldHeight - halfHeight)
        } else {
            cameraTarget.y = worldHeight / 2
        }
    }

    func shakeCamera(strength: CGFloat, duration: CGFloat) {
        guard bridge.state?.screenShakeEnabled ?? true else { return }
        shakeStrength = max(shakeStrength, strength)
        shakeRemaining = max(shakeRemaining, duration)
    }

    private func updateAtmosphere(dt: TimeInterval) {
        guard let overlay = caveOverlay else { return }
        let depth = world.depthMeters(at: player.position)
        let targetAlpha: CGFloat
        if depth <= 0 {
            targetAlpha = 0
        } else if depth < 18 {
            targetAlpha = 0.06 + CGFloat(depth) / 18 * 0.10
        } else {
            targetAlpha = min(0.42, 0.16 + CGFloat(depth - 18) / 90 * 0.26)
        }
        let blend = min(1, CGFloat(dt) * 2.5)
        overlay.alpha += (targetAlpha - overlay.alpha) * blend
    }

    // MARK: - UI feeds

    private func pushDepth(now: TimeInterval) {
        guard now - lastDepthPush > 0.45 else { return }
        lastDepthPush = now
        bridge.setDepth(world.depthMeters(at: player.position))
    }

    private func rebuildMinimapIfNeeded(now: TimeInterval) {
        guard now - lastMinimap > 0.35 else { return }
        lastMinimap = now
        rebuildMinimap()
    }

    private func rebuildMinimap() {
        let radius = 24
        let pixelSize = 64
        let center = world.tileCoordinate(for: player.position)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = true
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: pixelSize, height: pixelSize), format: format)

        let image = renderer.image { context in
            let cg = context.cgContext
            cg.setFillColor(UIColor(red: 0.043, green: 0.051, blue: 0.075, alpha: 1).cgColor)
            cg.fill(CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))

            let cell = CGFloat(pixelSize) / CGFloat(radius * 2)
            for offsetX in -radius..<radius {
                for offsetY in -radius..<radius {
                    let kind = world.tile(col: center.col + offsetX, row: center.row + offsetY)
                    guard kind != .air else { continue }
                    cg.setFillColor(kind.minimapColor.cgColor)
                    let x = CGFloat(offsetX + radius) * cell
                    let y = CGFloat(radius - offsetY - 1) * cell
                    cg.fill(CGRect(x: x, y: y, width: cell + 0.6, height: cell + 0.6))
                }
            }

            // Waygate beacon: gold when open, blood red while sealed.
            let gate = world.tileCoordinate(for: world.waygatePoint)
            let gateX = gate.col - center.col
            let gateY = gate.row - center.row
            if abs(gateX) < radius, abs(gateY) < radius {
                cg.setFillColor((enemyManager.guardianDefeated ? GameColors.gold : GameColors.blood).cgColor)
                cg.fill(CGRect(x: CGFloat(gateX + radius) * cell + cell / 2 - cell,
                               y: CGFloat(radius - gateY - 1) * cell + cell / 2 - cell,
                               width: cell * 2, height: cell * 2))
            }

            // Enemies.
            for enemy in enemyManager.enemies where enemy.isAlive {
                let coordinate = world.tileCoordinate(for: enemy.position)
                let offsetX = coordinate.col - center.col
                let offsetY = coordinate.row - center.row
                guard abs(offsetX) < radius, abs(offsetY) < radius else { continue }
                cg.setFillColor((enemy.isBoss ? GameColors.gold : GameColors.blood).cgColor)
                let dot = max(2, cell * 1.4)
                cg.fill(CGRect(x: CGFloat(offsetX + radius) * cell + cell / 2 - dot / 2,
                               y: CGFloat(radius - offsetY - 1) * cell + cell / 2 - dot / 2,
                               width: dot, height: dot))
            }

            // Buried temples.
            for site in world.dungeons {
                let offsetX = site.entranceCol - center.col
                let offsetY = site.centerRow - center.row
                if abs(offsetX) < radius, abs(offsetY) < radius {
                    cg.setFillColor(GameColors.crystal.cgColor)
                    cg.fill(CGRect(x: CGFloat(offsetX + radius) * cell,
                                   y: CGFloat(radius - offsetY - 1) * cell,
                                   width: cell * 2, height: cell * 2))
                }
            }

            // Village NPCs on the Level 1 hub.
            if level.id == 1 {
                for npcID in unlockedNPCs {
                    guard let npcNode = childNode(withName: "npc-\(npcID.rawValue)") else { continue }
                    let coordinate = world.tileCoordinate(for: npcNode.position)
                    let offsetX = coordinate.col - center.col
                    let offsetY = coordinate.row - center.row
                    guard abs(offsetX) < radius, abs(offsetY) < radius else { continue }
                    cg.setFillColor(GameContent.npc(npcID).tint.cgColor)
                    cg.fillEllipse(in: CGRect(x: CGFloat(offsetX + radius) * cell,
                                              y: CGFloat(radius - offsetY - 1) * cell,
                                              width: cell * 1.6, height: cell * 1.6))
                }
            }

            // The knight.
            let centerPx = CGFloat(pixelSize) / 2
            cg.setFillColor(UIColor.white.cgColor)
            cg.fillEllipse(in: CGRect(x: centerPx - 2.6, y: centerPx - 2.6, width: 5.2, height: 5.2))
            cg.setStrokeColor(GameColors.gold.cgColor)
            cg.setLineWidth(1.4)
            cg.move(to: CGPoint(x: centerPx, y: centerPx))
            cg.addLine(to: CGPoint(x: centerPx + player.facing.dx * 7,
                                   y: centerPx + player.facing.dy * 7))
            cg.strokePath()
        }
        bridge.minimapImage = image
    }

    // MARK: - Respawn

    func respawnPlayer() {
        completedThisLevel = false
        dashRemaining = 0
        pendingDeath = false
        deathSequenceTimer = 0
        attackHoldTime = 0
        controllerSpinLatched = false
        comboIndex = 0
        for shot in boomerangs { shot.node.removeFromParent() }
        boomerangs.removeAll()
        for bomb in bombs { bomb.node.removeFromParent() }
        bombs.removeAll()
        enemyManager.resetAllForRespawn()
        enemyManager.spawnGuardian(at: world.waygatePoint)
        setWaygate(open: enemyManager.guardianDefeated)
        player.position = world.playerSpawn
        player.resetForRespawn()
        cameraTarget = player.position
        cameraNode.position = cameraTarget
        lastUpdate = 0
        lastAttack = 0
        lastMine = 0
        lastDash = -10
        caveOverlay?.alpha = 0
        input.reset()
        rebuildMinimap()
        announceLevelStart()
    }
}

private extension Haptics {
    static func medium() {
        hit()
    }
}

// MARK: - Relic projectiles

private final class BoomerangShot {
    let node: SKNode
    let id: Int
    var velocity: CGVector
    var returning = false
    var life: TimeInterval = 1.9
    var hit: Set<ObjectIdentifier> = []

    init(node: SKNode, id: Int, velocity: CGVector) {
        self.node = node
        self.id = id
        self.velocity = velocity
    }
}

private final class BlastBombShot {
    let node: SKNode
    var velocity: CGVector
    var fuse: TimeInterval = 0.55
    let damage: Int
    let swingID: Int

    init(node: SKNode, velocity: CGVector, damage: Int, swingID: Int) {
        self.node = node
        self.velocity = velocity
        self.damage = damage
        self.swingID = swingID
    }
}
