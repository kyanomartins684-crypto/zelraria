//
//  GameModels.swift
//  Zelraria
//
//  Shared value types for the world, items, inventory, crafting and combat.
//

import Foundation
import SwiftUI
import UIKit

// MARK: - Palette

enum GameColors {
    static let ink = UIColor(red: 0.043, green: 0.055, blue: 0.086, alpha: 1)
    static let panel = UIColor(red: 0.086, green: 0.106, blue: 0.149, alpha: 1)
    static let panelLight = UIColor(red: 0.137, green: 0.161, blue: 0.216, alpha: 1)
    static let gold = UIColor(red: 0.937, green: 0.769, blue: 0.353, alpha: 1)
    static let parchment = UIColor(red: 0.937, green: 0.898, blue: 0.800, alpha: 1)
    static let moss = UIColor(red: 0.408, green: 0.639, blue: 0.400, alpha: 1)
    static let blood = UIColor(red: 0.839, green: 0.259, blue: 0.298, alpha: 1)
    static let crystal = UIColor(red: 0.412, green: 0.851, blue: 0.914, alpha: 1)
    static let iron = UIColor(red: 0.706, green: 0.765, blue: 0.824, alpha: 1)
    static let steel = UIColor(red: 0.451, green: 0.584, blue: 0.706, alpha: 1)
    static let stone = UIColor(red: 0.372, green: 0.400, blue: 0.451, alpha: 1)
    static let dirt = UIColor(red: 0.451, green: 0.325, blue: 0.224, alpha: 1)
    static let bone = UIColor(red: 0.898, green: 0.867, blue: 0.784, alpha: 1)
    static let violet = UIColor(red: 0.545, green: 0.408, blue: 0.741, alpha: 1)

    static func color(_ uiColor: UIColor) -> Color { Color(uiColor: uiColor) }
}

// MARK: - Avatar look and difficulty

/// Hair, skin, clothes colour and face detail chosen in the avatar editor.
/// Saved separately from the run save so it survives a new game.
struct PlayerLook: Codable, Equatable {
    var skin: Int = 0
    var hair: Int = 0
    var clothes: Int = 0
    var face: Int = 0

    static let skins: [UIColor] = [
        UIColor(red: 0.949, green: 0.769, blue: 0.596, alpha: 1),
        UIColor(red: 0.886, green: 0.663, blue: 0.478, alpha: 1),
        UIColor(red: 0.788, green: 0.541, blue: 0.357, alpha: 1),
        UIColor(red: 0.604, green: 0.384, blue: 0.220, alpha: 1),
        UIColor(red: 0.420, green: 0.263, blue: 0.153, alpha: 1),
        UIColor(red: 0.922, green: 0.804, blue: 0.659, alpha: 1)
    ]
    static let hairs: [UIColor] = [
        UIColor(red: 0.420, green: 0.251, blue: 0.129, alpha: 1),
        UIColor(red: 0.627, green: 0.400, blue: 0.216, alpha: 1),
        UIColor(red: 0.180, green: 0.133, blue: 0.106, alpha: 1),
        UIColor(red: 0.851, green: 0.753, blue: 0.478, alpha: 1),
        UIColor(red: 0.545, green: 0.235, blue: 0.165, alpha: 1),
        UIColor(red: 0.749, green: 0.749, blue: 0.769, alpha: 1)
    ]
    static let clothes: [UIColor] = [
        UIColor(red: 0.357, green: 0.549, blue: 0.286, alpha: 1),
        UIColor(red: 0.247, green: 0.420, blue: 0.549, alpha: 1),
        UIColor(red: 0.549, green: 0.294, blue: 0.247, alpha: 1),
        UIColor(red: 0.420, green: 0.294, blue: 0.549, alpha: 1),
        UIColor(red: 0.549, green: 0.478, blue: 0.247, alpha: 1),
        UIColor(red: 0.294, green: 0.478, blue: 0.420, alpha: 1)
    ]
    static let faceNames = ["Calm", "Determined", "Smiling", "Scarred"]

    static func load() -> PlayerLook {
        guard let data = UserDefaults.standard.data(forKey: "zelraria.look"),
              let look = try? JSONDecoder().decode(PlayerLook.self, from: data) else { return PlayerLook() }
        return look
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: "zelraria.look")
        }
    }

    var skinColor: UIColor { Self.skins[skin % Self.skins.count] }
    var hairColor: UIColor { Self.hairs[hair % Self.hairs.count] }
    var clothColor: UIColor { Self.clothes[clothes % Self.clothes.count] }
}

enum GameDifficulty: Int, CaseIterable {
    case explorer = 0, knight = 1, voidtouched = 2

    var label: String {
        switch self {
        case .explorer: return "EXPLORER"
        case .knight: return "KNIGHT"
        case .voidtouched: return "VOID-TOUCHED"
        }
    }
    var detail: String {
        switch self {
        case .explorer: return "Lighter foes, more hearts"
        case .knight: return "The intended descent"
        case .voidtouched: return "Brutal foes, fewer hearts"
        }
    }
    var damageMultiplier: Double {
        switch self {
        case .explorer: return 0.75
        case .knight: return 1.0
        case .voidtouched: return 1.6
        }
    }
    var extraHearts: Int {
        switch self {
        case .explorer: return 2
        case .knight: return 0
        case .voidtouched: return -2
        }
    }
}

// MARK: - Tiles

enum TileKind: UInt8, CaseIterable {
    case air
    case grass
    case dirt
    case sand
    case stone
    case ironOre
    case goldOre
    case crystalOre
    case ancientBrick
    case mossyBrick
    case dungeonFloor
    case bedrock

    var isSolid: Bool {
        switch self {
        case .air, .dungeonFloor:
            return false
        default:
            return true
        }
    }

    /// Pickaxe tier required to break the tile. Tier 99 is reserved for bedrock.
    var requiredTier: Int {
        switch self {
        case .air, .dungeonFloor:
            return 0
        case .grass, .dirt, .sand, .stone, .ironOre:
            return 1
        case .goldOre, .crystalOre, .mossyBrick:
            return 2
        case .ancientBrick:
            return 3
        case .bedrock:
            return 99
        }
    }

    var displayName: String {
        switch self {
        case .air: return "Air"
        case .grass: return "Lush Turf"
        case .dirt: return "Dirt"
        case .sand: return "Scorched Sand"
        case .stone: return "Stone"
        case .ironOre: return "Iron Vein"
        case .goldOre: return "Gold Vein"
        case .crystalOre: return "Aether Crystal"
        case .ancientBrick: return "Ancient Brick"
        case .mossyBrick: return "Mossy Cobble"
        case .dungeonFloor: return "Temple Floor"
        case .bedrock: return "Bedrock"
        }
    }

    var drop: (item: ItemID, amount: Int)? {
        switch self {
        case .grass:
            return (.timber, 1)
        case .dirt, .sand:
            return (.dirt, 1)
        case .stone:
            return (.stone, 1)
        case .ironOre:
            return (.ironOre, 1)
        case .goldOre:
            return (.goldOre, 1)
        case .crystalOre:
            return (.crystal, 1)
        case .ancientBrick:
            return (.ancientBrick, 1)
        case .mossyBrick:
            return (.stone, 1)
        case .air, .dungeonFloor, .bedrock:
            return nil
        }
    }

    var minimapColor: UIColor {
        switch self {
        case .air: return UIColor(red: 0.055, green: 0.063, blue: 0.090, alpha: 1)
        case .grass: return UIColor(red: 0.298, green: 0.541, blue: 0.310, alpha: 1)
        case .dirt: return UIColor(red: 0.420, green: 0.294, blue: 0.200, alpha: 1)
        case .sand: return UIColor(red: 0.784, green: 0.690, blue: 0.478, alpha: 1)
        case .stone: return UIColor(red: 0.349, green: 0.376, blue: 0.420, alpha: 1)
        case .ironOre: return UIColor(red: 0.663, green: 0.714, blue: 0.769, alpha: 1)
        case .goldOre: return UIColor(red: 0.847, green: 0.706, blue: 0.290, alpha: 1)
        case .crystalOre: return UIColor(red: 0.357, green: 0.839, blue: 0.878, alpha: 1)
        case .ancientBrick: return UIColor(red: 0.486, green: 0.361, blue: 0.620, alpha: 1)
        case .mossyBrick: return UIColor(red: 0.341, green: 0.447, blue: 0.310, alpha: 1)
        case .dungeonFloor: return UIColor(red: 0.165, green: 0.137, blue: 0.200, alpha: 1)
        case .bedrock: return UIColor(red: 0.137, green: 0.149, blue: 0.169, alpha: 1)
        }
    }
}

// MARK: - Items

enum ItemCategory: String {
    case material = "Material"
    case pickBlade = "Pick-Blade"
    case consumable = "Elixir"
}

enum ItemID: String, CaseIterable, Identifiable {
    // Materials
    case dirt
    case stone
    case timber
    case ironOre
    case goldOre
    case crystal
    case ancientBrick
    case slimeGel
    case batWing
    case bone
    case amberSap
    case sunstone
    case obsidian
    case magmaCore
    case mythril
    case aetherGear
    case starlightDust
    case stormShard
    case voidite
    case shadowEssence
    case bossCore

    // Pick-Blade evolution
    case copperPickBlade
    case ironPickBlade
    case sunstonePickBlade
    case obsidianPickBlade
    case mythrilPickBlade
    case astralPickBlade
    case trueMasterPickBlade

    // Elixirs
    case healthPotion

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dirt: return "Dirt"
        case .stone: return "Stone"
        case .timber: return "Timber"
        case .ironOre: return "Iron Ore"
        case .goldOre: return "Gold Ore"
        case .crystal: return "Aether Crystal"
        case .ancientBrick: return "Ancient Brick"
        case .slimeGel: return "Slime Gel"
        case .batWing: return "Bat Wing"
        case .bone: return "Ancient Bone"
        case .amberSap: return "Amber Sap"
        case .sunstone: return "Sunstone"
        case .obsidian: return "Obsidian"
        case .magmaCore: return "Magma Core"
        case .mythril: return "Mythril"
        case .aetherGear: return "Aether Gear"
        case .starlightDust: return "Starlight Dust"
        case .stormShard: return "Storm Shard"
        case .voidite: return "Voidite"
        case .shadowEssence: return "Shadow Essence"
        case .bossCore: return "Guardian Core"
        case .copperPickBlade: return "Copper Pick-Blade"
        case .ironPickBlade: return "Iron-Bound Pick-Blade"
        case .sunstonePickBlade: return "Sunstone Pick-Blade"
        case .obsidianPickBlade: return "Obsidian Pick-Blade"
        case .mythrilPickBlade: return "Mythril Pick-Blade"
        case .astralPickBlade: return "Astral Pick-Blade"
        case .trueMasterPickBlade: return "True Master Pick-Blade"
        case .healthPotion: return "Elixir of Vigor"
        }
    }

    var category: ItemCategory {
        switch self {
        case .copperPickBlade, .ironPickBlade, .sunstonePickBlade, .obsidianPickBlade,
             .mythrilPickBlade, .astralPickBlade, .trueMasterPickBlade:
            return .pickBlade
        case .healthPotion:
            return .consumable
        default:
            return .material
        }
    }

    var maxStack: Int {
        switch category {
        case .pickBlade, .consumable: return 1
        case .material: return 99
        }
    }

    var pickaxeTier: Int? {
        switch self {
        case .copperPickBlade: return 1
        case .ironPickBlade: return 2
        case .sunstonePickBlade: return 3
        case .obsidianPickBlade: return 4
        case .mythrilPickBlade: return 5
        case .astralPickBlade: return 6
        case .trueMasterPickBlade: return 7
        default: return nil
        }
    }

    var tier: Int { pickaxeTier ?? 0 }

    /// Pick-Blade melee damage per tier.
    var bladeDamage: Int? {
        switch self {
        case .copperPickBlade: return 2
        case .ironPickBlade: return 4
        case .sunstonePickBlade: return 7
        case .obsidianPickBlade: return 11
        case .mythrilPickBlade: return 16
        case .astralPickBlade: return 22
        case .trueMasterPickBlade: return 30
        default: return nil
        }
    }

    var tint: UIColor {
        switch self {
        case .dirt: return GameColors.dirt
        case .stone: return GameColors.stone
        case .timber: return UIColor(red: 0.58, green: 0.42, blue: 0.26, alpha: 1)
        case .ironOre: return GameColors.iron
        case .goldOre: return GameColors.gold
        case .crystal: return GameColors.crystal
        case .ancientBrick: return GameColors.violet
        case .slimeGel: return UIColor(red: 0.416, green: 0.812, blue: 0.478, alpha: 1)
        case .batWing: return UIColor(red: 0.518, green: 0.447, blue: 0.733, alpha: 1)
        case .bone: return GameColors.bone
        case .amberSap: return UIColor(red: 0.95, green: 0.68, blue: 0.2, alpha: 1)
        case .sunstone: return UIColor(red: 1.0, green: 0.74, blue: 0.3, alpha: 1)
        case .obsidian: return UIColor(red: 0.38, green: 0.3, blue: 0.52, alpha: 1)
        case .magmaCore: return UIColor(red: 1.0, green: 0.45, blue: 0.2, alpha: 1)
        case .mythril: return UIColor(red: 0.4, green: 0.85, blue: 0.8, alpha: 1)
        case .aetherGear: return UIColor(red: 0.86, green: 0.74, blue: 0.45, alpha: 1)
        case .starlightDust: return UIColor(red: 0.8, green: 0.85, blue: 1.0, alpha: 1)
        case .stormShard: return UIColor(red: 0.55, green: 0.75, blue: 1.0, alpha: 1)
        case .voidite: return UIColor(red: 0.65, green: 0.35, blue: 0.9, alpha: 1)
        case .shadowEssence: return UIColor(red: 0.3, green: 0.2, blue: 0.45, alpha: 1)
        case .bossCore: return UIColor(red: 0.949, green: 0.494, blue: 0.329, alpha: 1)
        case .copperPickBlade: return UIColor(red: 0.8, green: 0.5, blue: 0.3, alpha: 1)
        case .ironPickBlade: return UIColor(red: 0.82, green: 0.86, blue: 0.92, alpha: 1)
        case .sunstonePickBlade: return UIColor(red: 1.0, green: 0.74, blue: 0.3, alpha: 1)
        case .obsidianPickBlade: return UIColor(red: 0.48, green: 0.37, blue: 0.64, alpha: 1)
        case .mythrilPickBlade: return UIColor(red: 0.4, green: 0.85, blue: 0.8, alpha: 1)
        case .astralPickBlade: return UIColor(red: 0.72, green: 0.83, blue: 1.0, alpha: 1)
        case .trueMasterPickBlade: return UIColor(red: 1.0, green: 0.84, blue: 0.42, alpha: 1)
        case .healthPotion: return GameColors.blood
        }
    }

    var symbolName: String {
        switch self {
        case .dirt: return "square.fill"
        case .stone: return "circle.hexagongrid.fill"
        case .timber: return "tree.fill"
        case .ironOre: return "diamond.fill"
        case .goldOre: return "circle.fill"
        case .crystal: return "sparkles"
        case .ancientBrick: return "square.split.2x2.fill"
        case .slimeGel: return "drop.fill"
        case .batWing: return "triangle.fill"
        case .bone: return "fossil.shell.fill"
        case .amberSap: return "drop.triangle.fill"
        case .sunstone: return "sun.max.fill"
        case .obsidian: return "diamond.bottomhalf.filled"
        case .magmaCore: return "flame.fill"
        case .mythril: return "hexagon.fill"
        case .aetherGear: return "gearshape.fill"
        case .starlightDust: return "sparkles"
        case .stormShard: return "bolt.fill"
        case .voidite: return "circle.hexagongrid.fill"
        case .shadowEssence: return "moon.fill"
        case .bossCore: return "flame.fill"
        case .copperPickBlade, .ironPickBlade, .sunstonePickBlade, .obsidianPickBlade,
             .mythrilPickBlade, .astralPickBlade, .trueMasterPickBlade, .healthPotion:
            return "hammer.fill"
        }
    }

    var detail: String {
        switch self {
        case .dirt: return "Soft earth. The topsoil of the shattered kingdom."
        case .stone: return "Common rubble, useful for blades and tools."
        case .timber: return "Good timber from the lush turf. Orin needs plenty."
        case .ironOre: return "Iron for a proper Pick-Blade and a stronger shield."
        case .goldOre: return "Corruption-resistant gold. Temples were gilded with it."
        case .crystal: return "Aether crystal, humming with the old temple wards."
        case .ancientBrick: return "A shard of the temples the Corruption buried."
        case .slimeGel: return "Sticky residue. Alchemists pay well for it."
        case .batWing: return "Leathery wing, still twitching with corruption."
        case .bone: return "A relic of a knight who delved too deep."
        case .amberSap: return "Thick sap from the Root-Bound Sanctuary."
        case .sunstone: return "Warm stone that glows even in the Scorched Depths."
        case .obsidian: return "Volcanic glass, sharper than steel when worked."
        case .magmaCore: return "The still-beating heart of a molten Construct."
        case .mythril: return "Sky-forged metal, light as a feather and twice as strong."
        case .aetherGear: return "A brass gear that turns on captured Aether."
        case .starlightDust: return "Powdered moonlight from the Starlight Observatory."
        case .stormShard: return "A splinter of frozen lightning from the Astral Citadel."
        case .voidite: return "Purple stone that remembers you. Handle with care."
        case .shadowEssence: return "Condensed shadow from the Void Rift."
        case .bossCore: return "The burning heart of a temple guardian."
        case .copperPickBlade: return "Tier 1. Standard mining and a 3-hit combo. Deals 2 damage."
        case .ironPickBlade: return "Tier 2. Breaks gold and crystal veins. Deals 4 damage."
        case .sunstonePickBlade: return "Tier 3. Shimmers like a sunbeam. Deals 7 damage."
        case .obsidianPickBlade: return "Tier 4. Volcanic edges, very fast on rock. Deals 11 damage."
        case .mythrilPickBlade: return "Tier 5. Wind-shear strikes. Deals 16 damage."
        case .astralPickBlade: return "Tier 6. Prism-sharp starlight. Deals 22 damage."
        case .trueMasterPickBlade: return "Tier 7. Rift-Breaker. The Corruption cannot dull it. Deals 30 damage."
        case .healthPotion: return "Restores 2 hearts. Use it from your satchel or hotbar."
        }
    }
}

struct ItemStack: Identifiable, Equatable {
    let item: ItemID
    var count: Int
    var id: String { item.rawValue }
}

// MARK: - Inventory

struct InventorySlot: Identifiable, Equatable {
    let id: Int
    var item: ItemID?
    var count: Int

    var isEmpty: Bool { item == nil || count <= 0 }
}

struct InventoryGrid: Equatable {
    let columns: Int
    let rows: Int
    private(set) var slots: [InventorySlot]

    init(columns: Int = 9, rows: Int = 4) {
        self.columns = columns
        self.rows = rows
        self.slots = (0..<(columns * rows)).map { InventorySlot(id: $0, item: nil, count: 0) }
    }

    subscript(index: Int) -> InventorySlot {
        slots[index]
    }

    subscript(row: Int, column: Int) -> InventorySlot {
        slots[row * columns + column]
    }

    var hotbar: [InventorySlot] {
        Array(slots.prefix(columns))
    }

    var isEmpty: Bool {
        slots.allSatisfy { $0.isEmpty }
    }

    func count(of item: ItemID) -> Int {
        slots.reduce(0) { partial, slot in
            partial + (slot.item == item ? slot.count : 0)
        }
    }

    func canFit(_ item: ItemID, count: Int) -> Bool {
        guard count > 0 else { return true }
        var remaining = count
        let maxStack = item.maxStack
        for slot in slots where slot.item == item && slot.count < maxStack {
            remaining -= (maxStack - slot.count)
            if remaining <= 0 { return true }
        }
        let emptySlots = slots.filter { $0.isEmpty }.count
        return remaining <= emptySlots * maxStack
    }

    @discardableResult
    mutating func add(_ item: ItemID, count: Int) -> Int {
        guard count > 0 else { return 0 }
        var remaining = count
        let maxStack = item.maxStack

        for index in slots.indices where slots[index].item == item && slots[index].count < maxStack {
            let space = maxStack - slots[index].count
            let moved = min(space, remaining)
            slots[index].count += moved
            remaining -= moved
            if remaining == 0 { return 0 }
        }

        for index in slots.indices where slots[index].isEmpty {
            let moved = min(maxStack, remaining)
            slots[index].item = item
            slots[index].count = moved
            remaining -= moved
            if remaining == 0 { return 0 }
        }

        return remaining
    }

    @discardableResult
    mutating func remove(_ item: ItemID, count: Int) -> Bool {
        guard count > 0, self.count(of: item) >= count else { return false }
        var remaining = count
        for index in slots.indices where slots[index].item == item {
            let taken = min(slots[index].count, remaining)
            slots[index].count -= taken
            remaining -= taken
            if slots[index].count <= 0 {
                slots[index].item = nil
                slots[index].count = 0
            }
            if remaining == 0 { break }
        }
        return true
    }
}

// MARK: - Crafting

struct RecipeIngredient: Identifiable, Equatable {
    let item: ItemID
    let count: Int
    var id: String { item.rawValue }
}

struct CraftingRecipe: Identifiable, Equatable {
    let id: String
    let output: ItemID
    let outputCount: Int
    let ingredients: [RecipeIngredient]
    let note: String

    var title: String { output.displayName }
}

enum RecipeBook {
    static let all: [CraftingRecipe] = [
        CraftingRecipe(
            id: "ironPickBlade",
            output: .ironPickBlade,
            outputCount: 1,
            ingredients: [RecipeIngredient(item: .ironOre, count: 6),
                          RecipeIngredient(item: .timber, count: 4),
                          RecipeIngredient(item: .amberSap, count: 2)],
            note: "Tier 2. Breaks gold and crystal veins."
        ),
        CraftingRecipe(
            id: "sunstonePickBlade",
            output: .sunstonePickBlade,
            outputCount: 1,
            ingredients: [RecipeIngredient(item: .sunstone, count: 8),
                          RecipeIngredient(item: .ironOre, count: 4),
                          RecipeIngredient(item: .amberSap, count: 2)],
            note: "Tier 3. Solar edge, 7 damage."
        ),
        CraftingRecipe(
            id: "obsidianPickBlade",
            output: .obsidianPickBlade,
            outputCount: 1,
            ingredients: [RecipeIngredient(item: .obsidian, count: 6),
                          RecipeIngredient(item: .magmaCore, count: 2),
                          RecipeIngredient(item: .sunstone, count: 4)],
            note: "Tier 4. Volcanic glass, 11 damage."
        ),
        CraftingRecipe(
            id: "mythrilPickBlade",
            output: .mythrilPickBlade,
            outputCount: 1,
            ingredients: [RecipeIngredient(item: .mythril, count: 8),
                          RecipeIngredient(item: .aetherGear, count: 2),
                          RecipeIngredient(item: .obsidian, count: 3)],
            note: "Tier 5. Wind Shear, 16 damage."
        ),
        CraftingRecipe(
            id: "astralPickBlade",
            output: .astralPickBlade,
            outputCount: 1,
            ingredients: [RecipeIngredient(item: .starlightDust, count: 8),
                          RecipeIngredient(item: .stormShard, count: 2),
                          RecipeIngredient(item: .mythril, count: 4)],
            note: "Tier 6. Prism Strike, 22 damage."
        ),
        CraftingRecipe(
            id: "trueMasterPickBlade",
            output: .trueMasterPickBlade,
            outputCount: 1,
            ingredients: [RecipeIngredient(item: .astralPickBlade, count: 1),
                          RecipeIngredient(item: .voidite, count: 8),
                          RecipeIngredient(item: .stormShard, count: 2),
                          RecipeIngredient(item: .shadowEssence, count: 2)],
            note: "Tier 7. Rift-Breaker, 30 damage."
        ),
        CraftingRecipe(
            id: "healthPotion",
            output: .healthPotion,
            outputCount: 1,
            ingredients: [RecipeIngredient(item: .slimeGel, count: 2),
                          RecipeIngredient(item: .crystal, count: 1)],
            note: "Restores two hearts when drunk."
        ),
        CraftingRecipe(
            id: "copperPickBlade",
            output: .copperPickBlade,
            outputCount: 1,
            ingredients: [RecipeIngredient(item: .timber, count: 4),
                          RecipeIngredient(item: .ironOre, count: 2)],
            note: "Tier 1. A spare starter Pick-Blade."
        ),
        CraftingRecipe(
            id: "ancientBrickMasonry",
            output: .ancientBrick,
            outputCount: 1,
            ingredients: [RecipeIngredient(item: .stone, count: 4),
                          RecipeIngredient(item: .ironOre, count: 1)],
            note: "Cut stone into a temple brick. Pure masonry."
        )
    ]
}

// MARK: - Loadout and engine-facing values

struct PlayerLoadout {
    var toolTier: Int = 1
    var toolName: String = "Copper Pick-Blade"
    var weaponDamage: Int = 2
    var weaponName: String = "Copper Pick-Blade"
    var mineCooldown: Double = 0.26
    var moveSpeedBonus: CGFloat = 0
    var defense: Int = 0
    var doubleDropChance: Double = 0
    var critChance: Double = 0
    var aetherOnMine: Double = 4
    var aetherOnHit: Double = 3
    var aetherMax: Double = 100
    var dashUnlocked: Bool = false
    var dashCost: Double = 18
    var echoStrike: Bool = false
    var elixirHeal: Int = 4
}

enum GamePhase: Equatable {
    case title
    case playing
    case dead
}

struct BossStatus: Identifiable, Equatable {
    let id: UUID
    let name: String
    var fraction: Double
}

struct ToastMessage: Identifiable, Equatable {
    let id: Int
    let text: String
    let expiresAt: Date
}

// MARK: - Villagers, skills, story overlays

enum NPCID: String, CaseIterable, Identifiable {
    case orin
    case lyra
    case bram
    case tink
    case vesper

    var id: String { rawValue }
}

struct NPCDefinition {
    let id: NPCID
    let name: String
    let role: String
    let symbol: String
    let tint: UIColor
    let unlockLevel: Int
    let questTitle: String
    let needs: [(item: ItemID, count: Int)]
    let meetText: String
    let questText: String
    let reminderText: String
    let doneText: String
    let idleText: String
    let rewardText: String
    let rewardGold: Int
    let rewardPoints: Int
    let rewardContainers: Int
    let rewardItems: [(item: ItemID, count: Int)]
}

enum SkillBranch: String, CaseIterable, Identifiable {
    case delver
    case hero
    case wind

    var id: String { rawValue }

    var title: String {
        switch self {
        case .delver: return "Way of the Delver"
        case .hero: return "Way of the Hero"
        case .wind: return "Way of the Wind"
        }
    }

    var shortTitle: String {
        switch self {
        case .delver: return "DELVER"
        case .hero: return "HERO"
        case .wind: return "WIND"
        }
    }

    var symbol: String {
        switch self {
        case .delver: return "hammer.fill"
        case .hero: return "shield.fill"
        case .wind: return "wind"
        }
    }

    var blurb: String {
        switch self {
        case .delver: return "Earth and defense. Dig faster, take less."
        case .hero: return "Steel and combat. Hit harder, crit often."
        case .wind: return "Sky and magic. Move fast, dash often."
        }
    }

    var tint: UIColor {
        switch self {
        case .delver: return UIColor(red: 0.78, green: 0.58, blue: 0.36, alpha: 1)
        case .hero: return GameColors.blood
        case .wind: return GameColors.crystal
        }
    }
}

struct SkillNode: Identifiable {
    let id: String
    let branch: SkillBranch
    let order: Int
    let name: String
    let detail: String
    let symbol: String
    let requires: String?
}

struct LevelSummary: Equatable {
    let levelID: Int
    let levelName: String
    let actNumeral: String
    let firstClear: Bool
    let goldGained: Int
    let containersGained: Int
    let pointsGained: Int
    let newRelicID: String?
    let nextLevelID: Int?
    let unlockedSecret: Bool
    let kills: Int
}

enum StoryOverlay {
    case intro
    case dialogue(NPCID)
    case levelComplete(LevelSummary)
    case ending(LevelSummary)
}

enum MenuTab: String, CaseIterable, Identifiable {
    case forge
    case town
    case skills
    case codex

    var id: String { rawValue }

    var title: String {
        switch self {
        case .forge: return "FORGE"
        case .town: return "TOWN"
        case .skills: return "SKILLS"
        case .codex: return "CODEX"
        }
    }

    var subtitle: String {
        switch self {
        case .forge: return "Shape what you mine into something that can cut the dark."
        case .town: return "Villagers, quests and the waygates you have opened."
        case .skills: return "Spend Resonance Points on the three ways."
        case .codex: return "Trophies, relics and the bow damage reference."
        }
    }
}

// MARK: - Geometry helpers

extension CGVector {
    var length: CGFloat {
        (dx * dx + dy * dy).squareRoot()
    }

    var normalized: CGVector {
        let l = length
        guard l > 0.0001 else { return .zero }
        return CGVector(dx: dx / l, dy: dy / l)
    }

    static func + (lhs: CGVector, rhs: CGVector) -> CGVector {
        CGVector(dx: lhs.dx + rhs.dx, dy: lhs.dy + rhs.dy)
    }

    static func - (lhs: CGVector, rhs: CGVector) -> CGVector {
        CGVector(dx: lhs.dx - rhs.dx, dy: lhs.dy - rhs.dy)
    }

    static func * (lhs: CGVector, rhs: CGFloat) -> CGVector {
        CGVector(dx: lhs.dx * rhs, dy: lhs.dy * rhs)
    }

    static func * (lhs: CGFloat, rhs: CGVector) -> CGVector {
        CGVector(dx: rhs.dx * lhs, dy: rhs.dy * lhs)
    }

    var point: CGPoint { CGPoint(x: dx, y: dy) }
}

extension CGPoint {
    static func - (lhs: CGPoint, rhs: CGPoint) -> CGVector {
        CGVector(dx: lhs.x - rhs.x, dy: lhs.y - rhs.y)
    }

    static func + (lhs: CGPoint, rhs: CGVector) -> CGPoint {
        CGPoint(x: lhs.x + rhs.dx, y: lhs.y + rhs.dy)
    }

    func distance(to other: CGPoint) -> CGFloat {
        (self - other).length
    }
}

// MARK: - Haptics

enum Haptics {
    static var vibrationEnabled: Bool = true

    static func tap() {
        guard vibrationEnabled else { return }
        impact(.light)
        ControllerService.shared.rumble(intensity: 0.18, sharpness: 0.3)
    }

    static func hit() {
        guard vibrationEnabled else { return }
        impact(.medium)
        ControllerService.shared.rumble(intensity: 0.38, sharpness: 0.5, duration: 0.09)
    }

    static func heavy() {
        guard vibrationEnabled else { return }
        impact(.heavy)
        ControllerService.shared.rumble(intensity: 0.72, sharpness: 0.6, duration: 0.14)
    }

    static func success() {
        guard vibrationEnabled else { return }
        Task { @MainActor in
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }
    }

    static func failure() {
        Task { @MainActor in
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.warning)
        }
    }

    private static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        Task { @MainActor in
            let generator = UIImpactFeedbackGenerator(style: style)
            generator.impactOccurred()
        }
    }
}
