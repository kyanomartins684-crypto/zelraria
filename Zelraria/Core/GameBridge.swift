//
//  GameBridge.swift
//  Zelraria
//
//  Thread-safe-enough (main thread only) plumbing between the SpriteKit engine
//  and the @MainActor GameStateManager. The engine reads a cached loadout and
//  pushes discrete events into the UI state through main-actor tasks.
//

import Foundation
import UIKit

/// The virtual controls write directly into this object; the scene polls it once
/// per frame. Keeping it outside of SwiftUI avoids a 60 Hz state republish storm.
final class InputState {
    var move: CGVector = .zero
    var attackHeld: Bool = false
    var mineHeld: Bool = false
    /// One-shot request from the JUMP button (touch or capture harness).
    var jumpRequested: Bool = false
    /// True while the jump control is held (touch, keyboard or pad).
    var jumpHeld: Bool = false
    /// Holds the Spin-Mine: breaks the 3x3 around the hero and batters foes.
    var spinMineHeld: Bool = false
    /// One-shot request from the DASH button, consumed by the scene.
    var dashRequested: Bool = false
    /// One-shot request to use the next owned relic (Y / Triangle).
    var relicRequested: Bool = false

    func reset() {
        move = .zero
        attackHeld = false
        mineHeld = false
        jumpRequested = false
        jumpHeld = false
        spinMineHeld = false
        dashRequested = false
        relicRequested = false
    }
}

final class GameBridge {
    weak var state: GameStateManager?
    var runID: Int = 0

    /// Cached snapshot of the player's equipment and vitals. Updated by the state
    /// manager whenever the inventory changes and read by the scene every frame.
    var loadout = PlayerLoadout()
    var relics: Set<String> = []
    var stamina: Double = 100
    var health: Int = 10
    var aether: Double = 0
    var minimapImage: UIImage?

    func attach(_ state: GameStateManager) {
        self.state = state
    }

    // MARK: Events from the engine

    func collect(_ item: ItemID, _ count: Int) {
        guard count > 0, let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.collectFromWorld(item, count: count)
        }
    }

    func spendStamina(_ amount: Double) {
        stamina = max(0, stamina - amount)
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID else { return }
            state.applyStaminaCost(amount)
        }
    }

    func damagePlayer(_ amount: Int) {
        health = max(0, health - amount)
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.applyDamage(amount, deferDeath: true)
        }
    }

    func cycleHotbar(_ step: Int) {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.cycleHotbar(by: step)
        }
    }

    func awardScore(_ amount: Int) {
        guard amount > 0, let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.addScore(amount)
        }
    }

    func registerKill(_ kind: EnemyKind) {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.registerKill(kind)
        }
    }

    /// Adds Aether immediately (so the scene can gate DASH on it) and mirrors it
    /// into the published UI value.
    func addAether(_ amount: Double) {
        guard amount > 0 else { return }
        aether = min(100, aether + amount)
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.applyAetherGain(amount)
        }
    }

    @discardableResult
    func spendAether(_ amount: Double) -> Bool {
        guard aether >= amount else { return false }
        aether -= amount
        guard let state = state else { return true }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.applyAetherCost(amount)
        }
        return true
    }

    func hitLanded() {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.hitLanded()
        }
    }

    func blockMined() {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.blockMined()
        }
    }

    func levelCompleted() {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.completeLevel()
        }
    }

    func npcTapped(_ rawID: String) {
        guard let npc = NPCID(rawValue: rawID), let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.presentDialogue(npc)
        }
    }

    func setDepth(_ meters: Int) {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.updateDepth(meters)
        }
    }

    func showToast(_ text: String) {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID else { return }
            state.showToast(text)
        }
    }

    func bossAppeared(name: String) {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.setBoss(BossStatus(id: UUID(), name: name, fraction: 1))
        }
    }

    func bossHealthChanged(_ fraction: Double) {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID, state.phase == .playing else { return }
            state.updateBoss(fraction: fraction)
        }
    }

    func bossDefeated() {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID else { return }
            state.clearBoss()
        }
    }

    func playerDied() {
        guard let state = state else { return }
        let runID = self.runID
        Task { @MainActor in
            guard state.runID == runID else { return }
            state.handlePlayerDeath()
        }
    }

    func noteDungeonEntered(_ name: String) {
        showToast("Entered \(name)")
    }

    func noteBossEnraged(_ name: String) {
        showToast("\(name) enters Phase II")
    }
}
