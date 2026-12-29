//
//  GameContent.swift
//  Zelraria
//
//  The Master Game Design Bible as data: four Acts, 21 expeditions (20 story
//  levels plus the secret Blueprint Grid), the five villagers and their quests,
//  20 trophies, the Resonance skill tree, relics, cutscene script and the bow
//  DPS reference table.
//

import Foundation
import UIKit

// MARK: - Acts

enum ActID: Int, CaseIterable, Identifiable {
    case overgrown = 1
    case scorched = 2
    case skies = 3
    case voidrift = 4

    var id: Int { rawValue }

    var numeral: String {
        switch self {
        case .overgrown: return "I"
        case .scorched: return "II"
        case .skies: return "III"
        case .voidrift: return "IV"
        }
    }

    var title: String {
        switch self {
        case .overgrown: return "The Overgrown Surface"
        case .scorched: return "The Scorched Depths"
        case .skies: return "The Shattered Skies"
        case .voidrift: return "The Void Rift"
        }
    }

    var blurb: String {
        switch self {
        case .overgrown: return "Lush turf, old ruins, copper and iron."
        case .scorched: return "Amber sand, fused glass and rivers of lava."
        case .skies: return "Cloudstone spires, brass automatons and storm-light."
        case .voidrift: return "Purple blight, mirror glass and the Abyssal Core."
        }
    }

    /// Blend colour applied over the shared tile atlas to give each Act its own look.
    var tileTint: UIColor {
        switch self {
        case .overgrown: return UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1)
        case .scorched: return UIColor(red: 1.0, green: 0.72, blue: 0.46, alpha: 1)
        case .skies: return UIColor(red: 0.66, green: 0.86, blue: 1.0, alpha: 1)
        case .voidrift: return UIColor(red: 0.62, green: 0.44, blue: 0.95, alpha: 1)
        }
    }

    var tileBlend: CGFloat {
        switch self {
        case .overgrown: return 0
        case .scorched: return 0.42
        case .skies: return 0.34
        case .voidrift: return 0.5
        }
    }

    var skyColor: UIColor {
        switch self {
        case .overgrown: return UIColor(red: 0.035, green: 0.039, blue: 0.058, alpha: 1)
        case .scorched: return UIColor(red: 0.085, green: 0.035, blue: 0.028, alpha: 1)
        case .skies: return UIColor(red: 0.045, green: 0.07, blue: 0.12, alpha: 1)
        case .voidrift: return UIColor(red: 0.055, green: 0.02, blue: 0.085, alpha: 1)
        }
    }

    var backdropTint: UIColor {
        switch self {
        case .overgrown: return UIColor(red: 0.42, green: 0.58, blue: 0.42, alpha: 1)
        case .scorched: return UIColor(red: 0.95, green: 0.48, blue: 0.24, alpha: 1)
        case .skies: return UIColor(red: 0.55, green: 0.78, blue: 1.0, alpha: 1)
        case .voidrift: return UIColor(red: 0.52, green: 0.3, blue: 0.8, alpha: 1)
        }
    }

    var backdropBlend: CGFloat {
        switch self {
        case .overgrown: return 0
        case .scorched: return 0.42
        case .skies: return 0.4
        case .voidrift: return 0.55
        }
    }

    var accent: UIColor {
        switch self {
        case .overgrown: return UIColor(red: 0.42, green: 0.68, blue: 0.42, alpha: 1)
        case .scorched: return UIColor(red: 0.96, green: 0.55, blue: 0.26, alpha: 1)
        case .skies: return UIColor(red: 0.55, green: 0.8, blue: 0.96, alpha: 1)
        case .voidrift: return UIColor(red: 0.66, green: 0.44, blue: 0.92, alpha: 1)
        }
    }
}

// MARK: - Levels

struct LevelDefinition: Identifiable {
    let id: Int
    let act: ActID
    let name: String
    let guardian: EnemyKind?
    let isBossLevel: Bool
    let enemyPool: [EnemyKind]
    let power: Double
    let bonusDamage: Int
    let lore: String

    var title: String { "Level \(id): \(name)" }
    var isSecret: Bool { id == 21 }
}

enum GameContent {

    static let maxLevel = 20
    static let secretLevel = 21

    static let levels: [LevelDefinition] = [
        LevelDefinition(id: 1, act: .overgrown, name: "The Whispering Meadow", guardian: nil, isBossLevel: false,
                        enemyPool: [.slime, .bat], power: 1.0, bonusDamage: 0,
                        lore: "Starting surface biome. Build your camp, meet Orin, and take the first waygate."),
        LevelDefinition(id: 2, act: .overgrown, name: "The Sunken Briars", guardian: .skeleton, isBossLevel: false,
                        enemyPool: [.slime, .brambleStalker, .bat, .skeleton], power: 1.2, bonusDamage: 0,
                        lore: "Overgrown forest floor with slime pits and thorn mazes. The Grapple Vine waits beyond."),
        LevelDefinition(id: 3, act: .overgrown, name: "The Sunlit Burrows", guardian: .skeleton, isBossLevel: false,
                        enemyPool: [.slime, .tunnelBeetle, .bat, .skeleton], power: 1.45, bonusDamage: 0,
                        lore: "Shallow limestone caves filled with copper veins and tunnelling beetles."),
        LevelDefinition(id: 4, act: .overgrown, name: "The Mossy Aqueducts", guardian: .thornTreant, isBossLevel: false,
                        enemyPool: [.slime, .bat, .skeleton], power: 1.7, bonusDamage: 0,
                        lore: "A subterranean canal system guarded by the Thorn-Back Treant."),
        LevelDefinition(id: 5, act: .overgrown, name: "The Root-Bound Sanctuary", guardian: .barkolith, isBossLevel: true,
                        enemyPool: [.slime, .skeleton], power: 2.0, bonusDamage: 1,
                        lore: "A colossal stone temple swallowed by a sentient forest. Barkolith guards the seal."),

        LevelDefinition(id: 6, act: .scorched, name: "The Amber Wastes", guardian: .antlion, isBossLevel: false,
                        enemyPool: [.antlion, .bat], power: 2.2, bonusDamage: 1,
                        lore: "A sprawling desert above the caldera. Sandstorms hide the waygate."),
        LevelDefinition(id: 7, act: .scorched, name: "The Glassed Dunes", guardian: .glassWraith, isBossLevel: false,
                        enemyPool: [.antlion, .glassWraith], power: 2.5, bonusDamage: 1,
                        lore: "Caverns of fused glass and buried pyramids."),
        LevelDefinition(id: 8, act: .scorched, name: "The Smoldering Forges", guardian: .moltenColossus, isBossLevel: false,
                        enemyPool: [.antlion, .glassWraith, .ashWyvern], power: 2.8, bonusDamage: 1,
                        lore: "Abandoned dwarven factories flooded with lava. The Molten Colossus still works the bellows."),
        LevelDefinition(id: 9, act: .scorched, name: "The Ashfall Chasm", guardian: .ashWyvern, isBossLevel: false,
                        enemyPool: [.glassWraith, .ashWyvern], power: 3.1, bonusDamage: 2,
                        lore: "A vertical descent through crumbling magma pillars and ash-winged wyverns."),
        LevelDefinition(id: 10, act: .scorched, name: "The Obsidian Crucible", guardian: .ignisRex, isBossLevel: true,
                        enemyPool: [.antlion, .ashWyvern], power: 3.4, bonusDamage: 2,
                        lore: "A floating steel anvil over a lake of fire. Ignis-Rex, the Molten Drake, coils below."),

        LevelDefinition(id: 11, act: .skies, name: "The Cloudspire Archipelago", guardian: .harpy, isBossLevel: false,
                        enemyPool: [.harpy, .brassSentinel], power: 3.7, bonusDamage: 2,
                        lore: "Floating islands above the cloudline. Harpies guard the Mythril seams."),
        LevelDefinition(id: 12, act: .skies, name: "The Clockwork Bastion", guardian: .brassSentinel, isBossLevel: false,
                        enemyPool: [.harpy, .brassSentinel, .tempestElemental], power: 4.0, bonusDamage: 2,
                        lore: "A ruined sky-fortress of brass automatons and gear puzzles. Tink's missing gears lie here."),
        LevelDefinition(id: 13, act: .skies, name: "The Storm-Wept Crags", guardian: .tempestElemental, isBossLevel: false,
                        enemyPool: [.brassSentinel, .tempestElemental], power: 4.3, bonusDamage: 3,
                        lore: "Perpetual lightning strikes the highest peaks."),
        LevelDefinition(id: 14, act: .skies, name: "The Starlight Observatory", guardian: .skyKnight, isBossLevel: false,
                        enemyPool: [.harpy, .brassSentinel, .tempestElemental], power: 4.6, bonusDamage: 3,
                        lore: "A crystal tower in the upper atmosphere. The Sky-Knight Captain commands its prism mirrors."),
        LevelDefinition(id: 15, act: .skies, name: "The Astral Citadel", guardian: .valkor, isBossLevel: true,
                        enemyPool: [.harpy, .tempestElemental], power: 5.0, bonusDamage: 3,
                        lore: "A shimmering stratosphere arena. Valkor, the Storm Warden, waits on the gale."),

        LevelDefinition(id: 16, act: .voidrift, name: "The Blighted Frontier", guardian: .voidSentinel, isBossLevel: false,
                        enemyPool: [.voidLeech, .shadowMirror], power: 5.4, bonusDamage: 3,
                        lore: "Void corruption turns grass purple and stone into shifting flesh."),
        LevelDefinition(id: 17, act: .voidrift, name: "The Mirror Labyrinth", guardian: .shadowMirror, isBossLevel: false,
                        enemyPool: [.voidLeech, .shadowMirror, .voidSentinel], power: 5.8, bonusDamage: 4,
                        lore: "A gravity-shifting dimension where shadow clones wear your armour."),
        LevelDefinition(id: 18, act: .voidrift, name: "The Shattered Memory", guardian: .voidSentinel, isBossLevel: false,
                        enemyPool: [.shadowMirror, .voidSentinel], power: 6.2, bonusDamage: 4,
                        lore: "Floating fragments of Levels 1 to 15 mashed together."),
        LevelDefinition(id: 19, act: .voidrift, name: "The Horizon's Edge", guardian: .echoMalakor, isBossLevel: false,
                        enemyPool: [.voidLeech, .shadowMirror, .voidSentinel], power: 6.6, bonusDamage: 4,
                        lore: "A crumbling obsidian staircase in pure cosmic void. The Echo of Malakor bars the gate."),
        LevelDefinition(id: 20, act: .voidrift, name: "The Abyssal Core", guardian: .malakor, isBossLevel: true,
                        enemyPool: [.voidSentinel, .shadowMirror], power: 7.0, bonusDamage: 5,
                        lore: "The shattered heart of Zelaria. Malakor, the Void Sovereign, has waited long enough."),

        LevelDefinition(id: 21, act: .voidrift, name: "The Blueprint Grid", guardian: .architect, isBossLevel: true,
                        enemyPool: [.voidSentinel, .tempestElemental, .brassSentinel], power: 8.0, bonusDamage: 5,
                        lore: "An infinite golden drafting grid in pure white light. The First Architect is drawing."),
    ]

    static func level(_ id: Int) -> LevelDefinition {
        levels.first(where: { $0.id == id }) ?? levels[0]
    }

    /// Relics that arrive automatically the first time a level is cleared.
    static let relicMilestones: [Int: String] = [
        2: "grappleVine",
        3: "boomerang",
        6: "goggles",
        8: "blastBombs",
        12: "aetherHook"
    ]

    // MARK: - Relics

    static let relics: [RelicDef] = [
        RelicDef(id: "grappleVine", name: "Grapple Vine", symbol: "arrow.up.right.circle.fill", tint: GameColors.moss,
                 detail: "Unlocks the DASH action. Dash through danger with brief invulnerability. Costs Aether."),
        RelicDef(id: "boomerang", name: "Boomerang of Echoes", symbol: "arrow.uturn.backward.circle.fill", tint: GameColors.crystal,
                 detail: "Echo Strike: every fourth Pick-Blade swing echoes for 50% bonus damage."),
        RelicDef(id: "goggles", name: "Goggles of Sight", symbol: "eye.fill", tint: GameColors.gold,
                 detail: "Ore veins seen through the sand. +10% chance for a double drop when mining."),
        RelicDef(id: "blastBombs", name: "Blast Bombs", symbol: "burst.fill", tint: ItemID.magmaCore.tint,
                 detail: "Critical strikes deal extra damage. +5% critical chance."),
        RelicDef(id: "aetherHook", name: "Aether Hook", symbol: "wind", tint: GameColors.violet,
                 detail: "A lighter dash. Dash costs 4 less Aether.")
    ]

    static func relic(_ id: String) -> RelicDef? {
        relics.first(where: { $0.id == id })
    }

    // MARK: - NPCs and quests

    static let npcs: [NPCDefinition] = [
        NPCDefinition(
            id: .orin, name: "Orin", role: "The Blacksmith", symbol: "hammer.fill",
            tint: UIColor(red: 0.85, green: 0.62, blue: 0.36, alpha: 1), unlockLevel: 0,
            questTitle: "The Broken Anvil",
            needs: [(.timber, 10), (.ironOre, 6)],
            meetText: "Easy there, kid. Sky fell apart last night, half the islands dropped out of the clouds, and my favourite anvil cracked clean in two. Still, if you have hands and that Copper Pick-Blade, we can rebuild. Chop some timber, bring me iron, and I will keep your edges sharp.",
            questText: "Iron is fine for patches. Bring me 10 Timber and 6 Iron Ore and I will fire up the Reforge Station for you.",
            reminderText: "The anvil is still cold. I need 10 Timber and 6 Iron Ore. Swing, mine, come back.",
            doneText: "Now that is a proper haul! The anvil rings again. Take these elixirs and my thanks. Don't swing blind: hold MINE and let the Pick-Blade do the talking.",
            idleText: "Keep your blade oiled. A dull Pick-Blade is just a heavy stick.",
            rewardText: "120 gold, 1 Resonance Point, 2 Elixirs of Vigor",
            rewardGold: 120, rewardPoints: 1, rewardContainers: 0, rewardItems: [(.healthPotion, 2)]),
        NPCDefinition(
            id: .lyra, name: "Lyra", role: "The Cartographer", symbol: "map.fill",
            tint: UIColor(red: 0.42, green: 0.76, blue: 0.9, alpha: 1), unlockLevel: 2,
            questTitle: "Charting the Shatter",
            needs: [(.crystal, 4), (.batWing, 4)],
            meetText: "By the stars, you survived the Briars! The geography down there is not just shifting, it is folded. I am mapping the shatter-lines. Bring me crystal and bat wings and I will tune your map to every waygate.",
            questText: "I need four Aether Crystals and four Bat Wings to calibrate the map. Mind the slimes on the way.",
            reminderText: "Four Aether Crystals. Four Bat Wings. My map is still half dark.",
            doneText: "Beautiful! The shatter-lines are singing. And listen: if you ever find a wooden flute, play up, right, down, up, right, down in the meadow. Old folklore says it calls the rain.",
            idleText: "Every waygate you pass becomes a gold pin on my map. Keep walking, keep mapping.",
            rewardText: "150 gold, 1 Resonance Point, the Echo Boomerang joins your satchel",
            rewardGold: 150, rewardPoints: 1, rewardContainers: 0, rewardItems: []),
        NPCDefinition(
            id: .bram, name: "Bram", role: "The Botanist", symbol: "leaf.fill",
            tint: UIColor(red: 0.42, green: 0.72, blue: 0.36, alpha: 1), unlockLevel: 5,
            questTitle: "Roots of Renewal",
            needs: [(.amberSap, 4), (.slimeGel, 6), (.crystal, 2)],
            meetText: "That ancient golem was choking the meadow's root network. Now that it is down, the soil breathes again! I have a tonic that can make your heart beat past its limits. I only need the right reagents.",
            questText: "Four Amber Sap, six Slime Gel and two Aether Crystals. Bring them in a jar. Or a satchel. I am not fussy.",
            reminderText: "The roots are thirsty. Amber Sap from the treants, Slime Gel from the meadow, Aether Crystal from the deep.",
            doneText: "Four blooms, four tonics! Drink deep, hero. Your heart holds far more than it did yesterday.",
            idleText: "Water the roots before you dig. The forest remembers kindness.",
            rewardText: "+2 Heart Containers, 160 gold, 1 Resonance Point, 3 Elixirs",
            rewardGold: 160, rewardPoints: 1, rewardContainers: 2, rewardItems: [(.healthPotion, 3)]),
        NPCDefinition(
            id: .tink, name: "Tink", role: "The Automaton", symbol: "gearshape.fill",
            tint: UIColor(red: 0.86, green: 0.74, blue: 0.45, alpha: 1), unlockLevel: 12,
            questTitle: "A Heart of Brass",
            needs: [(.aetherGear, 8), (.mythril, 6)],
            meetText: "BZZT. Designation: TINK-04. Operational status: 72 percent rust, 28 percent enthusiasm. Thank you for jump-starting the Sky-Lift, organic unit. My chest cavity is missing eight Aether Gears and six Mythril bars.",
            questText: "Warning: brass automatons inside the Clockwork Bastion do not enjoy donating spare parts. Requested: 6 Aether Gears and 6 Mythril.",
            reminderText: "Recalculating. Aether Gears: still missing. Mythril: still missing. Enthusiasm: dropping to 24 percent.",
            doneText: "Chest cavity: full. Internal anvil projection: ONLINE. Take these crystals for your forge, and my Resonance data as thanks. BZZT.",
            idleText: "Query: why do organics dig down to go up? Query: why am I rusting in the rain?",
            rewardText: "220 gold, 2 Resonance Points, 8 Aether Crystals",
            rewardGold: 220, rewardPoints: 2, rewardContainers: 0, rewardItems: [(.crystal, 8)]),
        NPCDefinition(
            id: .vesper, name: "Vesper", role: "The Occultist", symbol: "eye.fill",
            tint: UIColor(red: 0.62, green: 0.46, blue: 0.86, alpha: 1), unlockLevel: 16,
            questTitle: "Cleansing the Echoes",
            needs: [(.voidite, 8), (.shadowEssence, 4)],
            meetText: "So the corruption finally reached the surface. Do not look directly into the purple stone. It remembers you. In the Mirror Labyrinth you will meet your own shadow. Defeat it without touching a healing potion, and I will gift you a greater heart.",
            questText: "Bring me eight Voidite and four Shadow Essence. I will brew a cleanser strong enough to push the Blight back from your camp.",
            reminderText: "Voidite and Shadow Essence. The Blight does not sleep, and neither should your Pick-Blade.",
            doneText: "It is done. The echoes are quiet. Your heart is stronger now. When you reach the Abyssal Core, remember: your Pick-Blade can bat the Void right back in his teeth.",
            idleText: "Malakor is not a monster. He is an un-maker. Do not blink.",
            rewardText: "+3 Heart Containers, 300 gold, 2 Resonance Points, 3 Elixirs",
            rewardGold: 300, rewardPoints: 2, rewardContainers: 3, rewardItems: [(.healthPotion, 3)])
    ]

    static func npc(_ id: NPCID) -> NPCDefinition {
        npcs.first(where: { $0.id == id }) ?? npcs[0]
    }

    // MARK: - Achievements (20 trophies)

    static let achievements: [AchievementDef] = [
        AchievementDef(id: "firstSwing", name: "First Swing", detail: "Mine your first block and craft your first tool.", secret: false),
        AchievementDef(id: "homeSweetMeadow", name: "Home Sweet Meadow", detail: "Welcome all five villagers to the Whispering Meadow.", secret: false),
        AchievementDef(id: "timberToppled", name: "Timber Toppled", detail: "Defeat Barkolith, the Elder Golem (Level 5).", secret: false),
        AchievementDef(id: "dragonCooler", name: "Dragon Cooler", detail: "Defeat Ignis-Rex, the Molten Drake (Level 10).", secret: false),
        AchievementDef(id: "grounded", name: "Grounded", detail: "Defeat Valkor, the Storm Warden (Level 15).", secret: false),
        AchievementDef(id: "coreRestored", name: "Core Restored", detail: "Defeat Malakor and re-forge the Aether Core (Level 20).", secret: false),
        AchievementDef(id: "masterBlueprint", name: "Master of the Blueprint", detail: "Defeat the First Architect in the secret Blueprint Grid.", secret: false),
        AchievementDef(id: "untouchableTimber", name: "Untouchable Timber", detail: "Clear Level 5 without taking damage.", secret: false),
        AchievementDef(id: "eyeOfTheStorm", name: "Eye of the Storm", detail: "Clear Level 15 without using an Elixir.", secret: false),
        AchievementDef(id: "tennisMatch", name: "Tennis Match", detail: "Clear Level 20 without using an Elixir.", secret: false),
        AchievementDef(id: "trueTinkerer", name: "True Tinkerer", detail: "Forge the True Master Pick-Blade.", secret: false),
        AchievementDef(id: "heartOfGold", name: "Heart of Gold", detail: "Reach the maximum of 20 Heart Containers.", secret: false),
        AchievementDef(id: "masterCartographer", name: "Master Cartographer", detail: "Complete Lyra's questline, Charting the Shatter.", secret: false),
        AchievementDef(id: "mirrorMirror", name: "Mirror, Mirror", detail: "Clear Level 17 without using an Elixir.", secret: false),
        AchievementDef(id: "deadeye", name: "Deadeye", detail: "Land 100 strikes with a Pick-Blade.", secret: false),
        AchievementDef(id: "cluckpocalypse", name: "Cluckpocalypse", detail: "Defeat 10 slimes inside Level 1.", secret: true),
        AchievementDef(id: "dangerousAlone", name: "Dangerous Alone", detail: "Clear Level 1 without taking damage.", secret: true),
        AchievementDef(id: "wrongRealm", name: "Wrong Realm!", detail: "Defeat the Echo of Malakor in Level 19.", secret: true),
        AchievementDef(id: "songOfShower", name: "Song of the Shower", detail: "Hear Lyra's secret rain melody.", secret: true),
        AchievementDef(id: "aetherArchitect", name: "Aether Architect", detail: "Learn all 12 Resonance skills and unite all five villagers.", secret: false)
    ]

    // MARK: - Resonance skills

    static let skills: [SkillNode] = [
        SkillNode(id: "delver1", branch: .delver, order: 1, name: "Hardened Knuckles",
                  detail: "Mining cooldown cut by 20%.", symbol: "hand.raised.fill", requires: nil),
        SkillNode(id: "delver2", branch: .delver, order: 2, name: "Stone-Skin Aura",
                  detail: "Defense +1. Incoming damage drops by 1 per hit.", symbol: "shield.fill", requires: "delver1"),
        SkillNode(id: "delver3", branch: .delver, order: 3, name: "Seismic Slam",
                  detail: "+8% chance for a double drop when mining.", symbol: "waveform.path.ecg", requires: "delver2"),
        SkillNode(id: "delver4", branch: .delver, order: 4, name: "Master Miner",
                  detail: "Capstone: +7% double drop and +5 Aether per block mined.", symbol: "hammer.circle.fill", requires: "delver3"),

        SkillNode(id: "hero1", branch: .hero, order: 1, name: "Sharp Edge",
                  detail: "Pick-Blade damage +15%.", symbol: "bolt.fill", requires: nil),
        SkillNode(id: "hero2", branch: .hero, order: 2, name: "Aether Blade-Beam",
                  detail: "Each Pick-Blade hit restores +2 Aether.", symbol: "sparkles", requires: "hero1"),
        SkillNode(id: "hero3", branch: .hero, order: 3, name: "Parry Master",
                  detail: "Defense +1. The Corruption hits softer.", symbol: "shield.lefthalf.filled", requires: "hero2"),
        SkillNode(id: "hero4", branch: .hero, order: 4, name: "Triforce Fury",
                  detail: "Capstone: +20% critical chance. Critical hits deal 175% damage.", symbol: "triangle.fill", requires: "hero3"),

        SkillNode(id: "wind1", branch: .wind, order: 1, name: "Feather Fall",
                  detail: "Move speed +10%.", symbol: "wind", requires: nil),
        SkillNode(id: "wind2", branch: .wind, order: 2, name: "Gale Dash",
                  detail: "Unlocks DASH even before the Grapple Vine, and cuts its Aether cost by 4.", symbol: "arrow.right.circle.fill", requires: "wind1"),
        SkillNode(id: "wind3", branch: .wind, order: 3, name: "Starlight Nova",
                  detail: "+4 Aether per block mined and +2 Aether per hit.", symbol: "sun.max.fill", requires: "wind2"),
        SkillNode(id: "wind4", branch: .wind, order: 4, name: "Astral Conduit",
                  detail: "Capstone: +10% critical chance and Dash costs 30% less.", symbol: "star.circle.fill", requires: "wind3")
    ]

    static func skill(_ id: String) -> SkillNode? {
        skills.first(where: { $0.id == id })
    }

    // MARK: - Cutscene and ending

    static let introSlides: [(symbol: String, text: String)] = [
        ("sparkles", "Before the first spade struck earth, before the first blade was tempered in fire, the First Architect bound the four elemental winds into a single heart of living crystal: the Aether Core."),
        ("globe", "For a thousand ages, the land of Zelaria held its shape. Floating islands drifted over crystal seas, dwarven forges hummed below, and the Core beat inside a subterranean cathedral."),
        ("bolt.fill", "Then the Void Sovereign, Malakor, tore through the veil between worlds and drove his Void Scythe through the Core. Twenty shards burst outward, and purple Corruption spilled across the land."),
        ("hammer.fill", "You wake in the Whispering Meadow beside a ruined stone camp, a dull Copper Pick-Blade in your hand. Across the clearing, Orin the blacksmith is hammering a cracked anvil.")
    ]

    static let endingSlides: [(symbol: String, text: String)] = [
        ("bolt.fill", "Malakor falls. The Void Scythe shatters into dust, and the purple tide pulls back from the Whispering Meadow."),
        ("sparkles", "You carry the shards of the Aether Core to the heart of the world and re-forge it. Light returns to Zelaria. The five villagers raise their lanterns as the first rain in an age falls."),
        ("ruler.fill", "Yet far below the meadow, behind a hidden shrine, a golden drafting grid hums. The First Architect is still drawing.")
    ]

    // MARK: - Bow reference table (Codex)

    static let bowRows: [BowRow] = [
        BowRow(id: 1, bow: "Hunting Shortbow", base: 12, draw: 0.65, arrows: 1, infusion: "Torch Arrows (+4, burn 2/s)", dps: 26.6),
        BowRow(id: 2, bow: "Root-Sinew Longbow", base: 19, draw: 0.75, arrows: 1, infusion: "Amber-Tipped (+6, pierce 2)", dps: 33.3),
        BowRow(id: 3, bow: "Dune Recurve", base: 28, draw: 0.70, arrows: 1, infusion: "Bomb Arrows (+15 blast)", dps: 61.4),
        BowRow(id: 4, bow: "Cinder-Drake Bow", base: 40, draw: 1.10, arrows: 1, infusion: "Obsidian Arrows (+12, 50% pen)", dps: 64.5),
        BowRow(id: 5, bow: "Gale-String Bow", base: 34, draw: 0.80, arrows: 3, infusion: "Lightning Arrows (+10, chain x3)", dps: 165.0),
        BowRow(id: 6, bow: "Starlight Bow", base: 58, draw: 0.60, arrows: 1, infusion: "Prism Arrows (+18, homing split)", dps: 186.7),
        BowRow(id: 7, bow: "Bow of the Abyss", base: 85, draw: 0.90, arrows: 1, infusion: "Aether-Light (+30, true damage)", dps: 192.0)
    ]
}

struct RelicDef: Identifiable {
    let id: String
    let name: String
    let symbol: String
    let tint: UIColor
    let detail: String
}

struct AchievementDef: Identifiable {
    let id: String
    let name: String
    let detail: String
    let secret: Bool
}

struct BowRow: Identifiable {
    let id: Int
    let bow: String
    let base: Int
    let draw: Double
    let arrows: Int
    let infusion: String
    let dps: Double
}
