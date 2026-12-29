//
//  CaptureDirector.swift
//  Zelraria
//
//  Screenshot harness. When the app is launched with "-zelShot <id>" it
//  prepares a real run, places the hero, mobs or boss in the live scene and
//  drives the normal input paths (move, jump, attack, Spin-Mine, relics) so
//  real gameplay frames can be captured from the simulator. Normal launches
//  never touch this code and the save file is left untouched.
//

import Foundation
import UIKit

enum CaptureScenario: Equatable {
    case heroRun
    case heroJump
    case heroAttack
    case heroSpinMine
    case heroRelic
    case mob(EnemyKind)
    case boss(EnemyKind, Int)
    case controller(ControllerVendor)
    /// A UI overlay shown on top of a prepared run (title, guide, settings,
    /// satchel tabs, death screen).
    case ui(String)
}

final class CaptureDirector {
    static let shared = CaptureDirector()

    private(set) var scenario: CaptureScenario?
    private(set) var levelID: Int = 1
    private(set) var tier: Int = 1
    private(set) var relics: Set<String> = []

    private var started = false
    private var elapsed: TimeInterval = 0
    private var timer: TimeInterval = 0
    private var jumpClock: TimeInterval = 0

    private init() {}

    var isActive: Bool { scenario != nil }

    /// Name of the UI overlay to open for a "ui-*" capture, if any.
    var uiOverlay: String? {
        if case .ui(let name) = scenario { return name }
        return nil
    }

    // MARK: - Launch arguments

    @discardableResult
    func parseArguments() -> Bool {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-zelShot"), index + 1 < args.count else { return false }
        configure(id: args[index + 1])
        return scenario != nil
    }

    private func configure(id: String) {
        switch id {
        case "hero-run":
            scenario = .heroRun; levelID = 1; tier = 2; relics = ["grappleVine"]
        case "hero-jump":
            scenario = .heroJump; levelID = 1; tier = 2; relics = ["grappleVine"]
        case "hero-attack":
            scenario = .heroAttack; levelID = 1; tier = 3; relics = ["grappleVine"]
        case "hero-spinmine":
            scenario = .heroSpinMine; levelID = 1; tier = 2; relics = ["grappleVine"]
        case "hero-relic":
            scenario = .heroRelic; levelID = 1; tier = 2
            relics = ["grappleVine", "boomerang", "blastBombs", "goggles"]
        case "controller-xbox":
            scenario = .controller(.xbox); levelID = 1; tier = 2; relics = ["grappleVine"]
        case "controller-playstation":
            scenario = .controller(.playstation); levelID = 1; tier = 2; relics = ["grappleVine"]
        case "ui-title":
            scenario = .ui("title")
        case "ui-guide", "ui-settings", "ui-death",
             "ui-satchel-forge", "ui-satchel-town", "ui-satchel-skills", "ui-satchel-codex":
            scenario = .ui(String(id.dropFirst(3)))
            levelID = 4; tier = 3
            relics = ["grappleVine", "boomerang", "blastBombs", "goggles"]
        default:
            if id.hasPrefix("mob-"), let kind = EnemyKind(rawValue: String(id.dropFirst(4))) {
                scenario = .mob(kind)
                levelID = Self.level(for: kind)
                tier = 4
            } else if id.hasPrefix("boss-") {
                let rest = String(id.dropFirst(5))
                let parts = rest.components(separatedBy: "-p")
                guard parts.count == 2, let kind = EnemyKind(rawValue: parts[0]),
                      let phase = Int(parts[1]) else { return }
                scenario = .boss(kind, phase)
                levelID = Self.level(for: kind)
                tier = 7
                relics = ["grappleVine", "boomerang", "blastBombs", "goggles", "aetherHook"]
            }
        }
    }

    static func level(for kind: EnemyKind) -> Int {
        switch kind {
        case .barkolith: return 5
        case .ignisRex: return 10
        case .valkor: return 15
        case .malakor: return 20
        case .architect: return 21
        case .antlion, .glassWraith, .ashWyvern, .moltenColossus: return 7
        case .harpy, .brassSentinel, .tempestElemental, .skyKnight: return 12
        case .voidLeech, .shadowMirror, .voidSentinel, .echoMalakor: return 17
        default: return 1
        }
    }

    // MARK: - Run setup

    @MainActor
    func start(state: GameStateManager) {
        guard let scenario, !started else { return }
        started = true
        if case .ui(let name) = scenario {
            // The title capture stays on the real title screen.
            if name != "title" {
                state.prepareCaptureRun(levelID: levelID, tier: tier, relics: relics)
            }
            return
        }
        if case .controller(let vendor) = scenario {
            ControllerService.shared.enterCaptureMode(vendor: vendor)
        }
        state.prepareCaptureRun(levelID: levelID, tier: tier, relics: relics)
    }

    // MARK: - Scene setup

    func configure(scene: ZelrariaScene) {
        elapsed = 0
        timer = 0
        jumpClock = 0

        scene.captureFreezeSpawns()
        guard let scenario else { return }
        let gate = scene.world.waygatePoint
        let right = CGVector(dx: 1, dy: 0)

        switch scenario {
        case .ui:
            break

        case .heroRun, .controller:
            scene.capturePlacePlayer(at: CGPoint(x: gate.x - 180, y: gate.y), facing: right)

        case .heroJump:
            scene.capturePlacePlayer(at: CGPoint(x: gate.x - 40, y: gate.y), facing: right)

        case .heroAttack:
            scene.capturePlacePlayer(at: CGPoint(x: gate.x - 78, y: gate.y), facing: right)
            spawnDummy(.slime, in: scene, at: CGPoint(x: gate.x - 26, y: gate.y + 6), healthScale: 400)
            spawnDummy(.slime, in: scene, at: CGPoint(x: gate.x + 12, y: gate.y - 4), healthScale: 400)

        case .heroSpinMine:
            scene.capturePlacePlayer(at: CGPoint(x: gate.x - 70, y: gate.y), facing: right)
            spawnDummy(.slime, in: scene, at: CGPoint(x: gate.x - 24, y: gate.y + 10), healthScale: 900)
            spawnDummy(.slime, in: scene, at: CGPoint(x: gate.x - 30, y: gate.y - 16), healthScale: 900)
            spawnDummy(.slime, in: scene, at: CGPoint(x: gate.x - 100, y: gate.y + 12), healthScale: 900)

        case .heroRelic:
            scene.capturePlacePlayer(at: CGPoint(x: gate.x - 120, y: gate.y), facing: right)
            spawnDummy(.slime, in: scene, at: CGPoint(x: gate.x - 52, y: gate.y + 8), healthScale: 900)
            spawnDummy(.slime, in: scene, at: CGPoint(x: gate.x - 8, y: gate.y - 6), healthScale: 900)

        case .mob(let kind):
            scene.capturePlacePlayer(at: CGPoint(x: gate.x - 138, y: gate.y), facing: right)
            if kind.isFlying {
                let baseY = gate.y + 46
                for (index, offset) in [CGFloat(-34), 18, 66].enumerated() {
                    let point = CGPoint(x: gate.x - 60 + offset, y: baseY + CGFloat(index % 2) * 16)
                    spawnDummy(kind, in: scene, at: point, healthScale: 9999, flying: true)
                }
            } else {
                let xs: [CGFloat] = [-86, -34, 24]
                for (index, x) in xs.enumerated() {
                    let raw = CGPoint(x: gate.x + x, y: gate.y + CGFloat(index % 2 == 0 ? 4 : -6))
                    let point = scene.world.findOpenPoint(near: raw, radius: kind.radius + 2) ?? raw
                    spawnDummy(kind, in: scene, at: point, healthScale: 9999)
                }
            }

        case .boss(let kind, let phase):
            scene.captureSetVisibleHeight(440)
            scene.capturePlacePlayer(at: CGPoint(x: gate.x - 118, y: gate.y), facing: right)
            let followOffset: CGFloat = kind == .architect ? 30 : 54
            let raw = CGPoint(x: gate.x + followOffset, y: gate.y + (kind.isFlying ? 24 : 12))
            let point = kind.isFlying ? raw : (scene.world.findOpenPoint(near: raw, radius: kind.radius + 4) ?? raw)
            let boss = scene.enemyManager.spawn(kind: kind, at: point, healthScale: 1, damageBonus: 0)
            boss.captureHome = point
            boss.captureFreezeMotion = true
            let fraction = Self.bossFraction(kind: kind, phase: phase)
            boss.debugSetHealthFraction(fraction)
            scene.bridge.bossAppeared(name: kind.displayName)
            scene.bridge.bossHealthChanged(fraction)
            scene.bridge.showToast(bossPhaseTitle(kind: kind, phase: phase))
            scene.shakeCamera(strength: 4, duration: 0.2)
        }
    }

    private func spawnDummy(_ kind: EnemyKind, in scene: ZelrariaScene, at point: CGPoint,
                            healthScale: Double, flying: Bool = false) {
        let enemy = scene.enemyManager.spawn(kind: kind, at: point, healthScale: healthScale, damageBonus: 0)
        enemy.captureHome = point
        enemy.captureFreezeMotion = true
    }

    private func bossPhaseTitle(kind: EnemyKind, phase: Int) -> String {
        let total = Self.bossPhases(kind: kind)
        if total <= 1 { return kind.displayName }
        return "\(kind.displayName) — Phase \(phase) of \(total)"
    }

    static func bossPhases(kind: EnemyKind) -> Int {
        switch kind {
        case .barkolith, .ignisRex, .valkor, .architect: return 2
        case .malakor: return 3
        default: return 1
        }
    }

    static func bossFraction(kind: EnemyKind, phase: Int) -> Double {
        switch kind {
        case .barkolith: return phase == 1 ? 0.96 : 0.40
        case .ignisRex: return phase == 1 ? 0.98 : 0.42
        case .valkor: return phase == 1 ? 0.98 : 0.40
        case .malakor: return phase == 1 ? 0.95 : (phase == 2 ? 0.52 : 0.20)
        case .architect: return phase == 1 ? 0.98 : 0.40
        default: return 1.0
        }
    }

    // MARK: - Per-frame input script

    func tick(scene: ZelrariaScene, dt: TimeInterval, now: TimeInterval) {
        elapsed += dt
        guard let scenario else { return }

        switch scenario {
        case .heroRun, .controller:
            timer += dt
            let cycle = timer.truncatingRemainder(dividingBy: 4.4)
            scene.input.move = cycle < 2.2 ? CGVector(dx: 1, dy: 0) : CGVector(dx: -1, dy: 0)

        case .heroJump:
            scene.input.move = .zero
            jumpClock += dt
            if jumpClock >= 1.0 {
                jumpClock = 0
                scene.input.jumpRequested = true
            }

        case .heroAttack:
            scene.input.move = .zero
            scene.input.attackHeld = true

        case .heroSpinMine:
            scene.input.move = .zero
            scene.input.spinMineHeld = true
            if elapsed < 0.5 {
                scene.input.attackHeld = false
            }

        case .heroRelic:
            scene.input.move = .zero
            timer += dt
            if timer >= 0.8 {
                timer = 0
                scene.input.relicRequested = true
            }

        case .mob, .boss, .ui:
            scene.input.move = .zero
        }
    }
}
