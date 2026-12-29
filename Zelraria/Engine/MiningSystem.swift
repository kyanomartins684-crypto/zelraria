//
//  MiningSystem.swift
//  Zelraria
//
//  Resolves which adjacent tile the knight is facing, enforces Pick-Blade
//  tiers, removes the block from the tile map, and queues its drop. Relic and
//  skill bonuses (double drops, Aether) come from the cached loadout.
//

import SpriteKit
import UIKit

final class MiningSystem {
    enum Outcome {
        case broke(tile: TileKind, item: ItemID, count: Int)
        case tooHard(requiredTier: Int)
        case nothingHere
    }

    weak var scene: ZelrariaScene?
    private let bridge: GameBridge

    /// Base cooldown. The scene scales it by the loadout's Hardened Knuckles bonus.
    let cooldown: TimeInterval = 0.26

    init(bridge: GameBridge) {
        self.bridge = bridge
    }

    func targetTile(for player: PlayerEntity, world: WorldGenerator) -> (col: Int, row: Int)? {
        let facing = player.facing.length > 0.01 ? player.facing.normalized : CGVector(dx: 0, dy: -1)

        for distanceTiles in [0.85, 1.3, 1.7] {
            let probe = CGPoint(x: player.position.x + facing.dx * WorldGenerator.tileSize * CGFloat(distanceTiles),
                                y: player.position.y + facing.dy * WorldGenerator.tileSize * CGFloat(distanceTiles))
            let coordinate = world.tileCoordinate(for: probe)
            if world.tile(col: coordinate.col, row: coordinate.row).isSolid {
                return coordinate
            }
        }
        return nil
    }

    func mine(player: PlayerEntity, world: WorldGenerator) -> Outcome {
        guard let target = targetTile(for: player, world: world) else {
            return .nothingHere
        }
        let kind = world.tile(col: target.col, row: target.row)
        guard kind.isSolid else { return .nothingHere }

        let tier = bridge.loadout.toolTier
        guard tier >= kind.requiredTier else {
            Haptics.failure()
            return .tooHard(requiredTier: kind.requiredTier)
        }

        guard let drop = kind.drop else {
            return .nothingHere
        }

        let point = world.worldPoint(col: target.col, row: target.row)
        guard world.setTile(.air, col: target.col, row: target.row) else {
            return .nothingHere
        }

        // Double-drop roll from the Goggles relic and Delver skills.
        var total = drop.amount
        if Double.random(in: 0..<1) < bridge.loadout.doubleDropChance {
            total += drop.amount
        }

        let blockColor = kind.minimapColor
        scene?.spawnMiningBurst(at: point, color: blockColor)
        for _ in 0..<total {
            scene?.dropItem(drop.item, count: 1, at: point)
        }
        bridge.awardScore(1)
        bridge.blockMined()
        Haptics.tap()
        return .broke(tile: kind, item: drop.item, count: total)
    }

    static func toolName(forTier tier: Int) -> String {
        switch tier {
        case 2: return "an Iron-Bound Pick-Blade"
        case 3: return "a Sunstone Pick-Blade"
        case 4: return "an Obsidian Pick-Blade"
        case 5: return "a Mythril Pick-Blade"
        case 6: return "an Astral Pick-Blade"
        case 7: return "the True Master Pick-Blade"
        case 99: return "the unbreakable deep"
        default: return "a stronger Pick-Blade"
        }
    }
}
