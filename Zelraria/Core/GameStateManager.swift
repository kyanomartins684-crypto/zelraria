//
//  GameStateManager.swift
//  Zelraria
//
//  Authoritative, main-actor game state: save data, progression through the 21
//  expeditions, villager quests, the Resonance skill tree, relics, trophies,
//  inventory, crafting, vitals and story overlays. The SpriteKit scene only
//  reads a cached loadout and reports discrete events through GameBridge.
//

import Foundation
import SwiftUI
import UIKit

@MainActor
final class GameStateManager: ObservableObject {

    // MARK: Published state

    @Published private(set) var phase: GamePhase = .title
    @Published private(set) var health: Int = 10
    @Published private(set) var maxHealth: Int = 10
    @Published private(set) var stamina: Double = 100
    @Published private(set) var aether: Double = 0
    @Published private(set) var dashUnlocked: Bool = false
    @Published private(set) var score: Int = 0
    @Published private(set) var kills: Int = 0
    @Published private(set) var depth: Int = 0
    @Published private(set) var gold: Int = 0
    @Published private(set) var inventory = InventoryGrid()
    @Published var selectedSlot: Int = 0
    @Published private(set) var isMenuOpen: Bool = false
    @Published var menuTab: MenuTab = .forge
    @Published private(set) var toast: ToastMessage?
    @Published private(set) var boss: BossStatus?
    @Published private(set) var bestScore: Int = 0
    @Published private(set) var bestDepth: Int = 0
    @Published private(set) var runSeed: UInt64 = 0
    @Published private(set) var lastRunSummary: RunSummary?

    // Progression
    @Published private(set) var currentLevelID: Int = 1
    @Published private(set) var highestUnlockedLevel: Int = 1
    @Published private(set) var completedLevels: Set<Int> = []
    @Published private(set) var skillPoints: Int = 0
    @Published private(set) var unlockedSkills: Set<String> = []
    @Published private(set) var relics: Set<String> = []
    @Published private(set) var achievements: Set<String> = []
    @Published private(set) var metNPCs: Set<String> = []
    @Published private(set) var claimedQuests: Set<String> = []
    @Published private(set) var blueprints: Int = 0
    @Published private(set) var heartContainers: Int = 0
    @Published private(set) var started: Bool = false
    @Published private(set) var sceneToken: Int = 0

    // Accessibility / feel settings (persisted separately).
    @Published var screenShakeEnabled: Bool = true {
        didSet { UserDefaults.standard.set(screenShakeEnabled, forKey: DefaultsKey.screenShake) }
    }
    @Published var vibrationEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(vibrationEnabled, forKey: DefaultsKey.vibration)
            Haptics.vibrationEnabled = vibrationEnabled
        }
    }

    @Published var overlay: StoryOverlay?
    @Published var isPaused: Bool = false

    // MARK: Avatar, difficulty and playtime

    /// Hair, skin, clothes and face chosen in the avatar editor. Saved apart
    /// from the run so a new game keeps the player's look.
    @Published var look: PlayerLook = PlayerLook.load() {
        didSet {
            look.save()
            PlayerEntity.applyLook(look)
        }
    }

    @Published var difficulty: GameDifficulty =
        GameDifficulty(rawValue: UserDefaults.standard.integer(forKey: "zelraria.difficulty")) ?? .knight {
        didSet { UserDefaults.standard.set(difficulty.rawValue, forKey: "zelraria.difficulty") }
    }

    @Published private(set) var playtime: TimeInterval = UserDefaults.standard.double(forKey: "zelraria.playtime")
    private var playtimeSaved: TimeInterval = 0

    var playtimeLabel: String {
        let minutes = Int(playtime) / 60
        let h = minutes / 60
        let m = minutes % 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }

    // MARK: Constants

    let maxStamina: Double = 100
    let attackStaminaCost: Double = 7
    let mineStaminaCost: Double = 5
    let maxHeartContainers = 15

    // MARK: Engine plumbing

    nonisolated let bridge = GameBridge()
    nonisolated let input = InputState()

    private(set) var runID: Int = 0
    private var suppressSave = false
    private var timer: Timer?
    private var lastTick = Date()
    private var toastCounter = 0
    private var lastPickupToastAt = Date.distantPast
    private var dialogueShowsMeeting = false

    // Per-expedition tally, used by trophies.
    private var levelDamageTaken = 0
    private var levelElixirsUsed = 0
    private var levelKills: [EnemyKind: Int] = [:]
    private(set) var totalHits = 0
    private(set) var blocksMined = 0

    private enum DefaultsKey {
        static let save = "zelraria.save.v2"
        static let screenShake = "zelraria.settings.shake"
        static let vibration = "zelraria.settings.vibration"
    }

    struct RunSummary: Equatable {
        let score: Int
        let depth: Int
        let kills: Int
        let seed: UInt64
        let levelName: String
    }

    private struct SaveData: Codable {
        var started: Bool
        var currentLevelID: Int
        var highestUnlockedLevel: Int
        var completedLevels: [Int]
        var skillPoints: Int
        var unlockedSkills: [String]
        var relics: [String]
        var achievements: [String]
        var metNPCs: [String]
        var claimedQuests: [String]
        var blueprints: Int
        var heartContainers: Int
        var gold: Int
        var inventory: [[String: Int]]
        var bestScore: Int
        var bestDepth: Int
    }

    // MARK: Init

    init() {
        bridge.attach(self)
        // Load persisted feel settings (defaults to on).
        if UserDefaults.standard.object(forKey: DefaultsKey.screenShake) != nil {
            screenShakeEnabled = UserDefaults.standard.bool(forKey: DefaultsKey.screenShake)
        }
        if UserDefaults.standard.object(forKey: DefaultsKey.vibration) != nil {
            vibrationEnabled = UserDefaults.standard.bool(forKey: DefaultsKey.vibration)
        }
        Haptics.vibrationEnabled = vibrationEnabled
        if let data = UserDefaults.standard.data(forKey: DefaultsKey.save),
           let saved = try? JSONDecoder().decode(SaveData.self, from: data) {
            restore(saved)
        } else {
            inventory.add(.copperPickBlade, count: 1)
            inventory.add(.healthPotion, count: 2)
        }
        PlayerEntity.applyLook(look)
        rebuildLoadout()
        bridge.health = health
        bridge.stamina = stamina
        bridge.aether = aether
        startTimerIfNeeded()
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: Derived values

    var maxHearts: Int { maxHealth / 2 }
    var healthFraction: Double { Double(health) / Double(maxHealth) }
    var staminaFraction: Double { stamina / maxStamina }
    var aetherFraction: Double { min(1, aether / 100) }
    var equippedToolName: String { bridge.loadout.toolName }
    var equippedWeaponName: String { bridge.loadout.weaponName }
    var currentToolTier: Int { bridge.loadout.toolTier }
    var currentLevel: LevelDefinition { GameContent.level(currentLevelID) }
    var hasProgress: Bool { started }
    var currentLevelUnlocked: Bool { currentLevelID <= highestUnlockedLevel || completedLevels.contains(currentLevelID) }

    var depthLabel: String {
        depth <= 0 ? "SURFACE" : "\(depth) m"
    }

    /// Villagers currently living in the Whispering Meadow.
    var unlockedNPCs: [NPCID] {
        guard started else { return [] }
        return GameContent.npcs.filter { $0.unlockLevel == 0 || completedLevels.contains($0.unlockLevel) }.map { $0.id }
    }

    func isLevelUnlocked(_ id: Int) -> Bool {
        id <= highestUnlockedLevel || completedLevels.contains(id)
    }

    func isNPCUnlocked(_ id: NPCID) -> Bool {
        unlockedNPCs.contains(id)
    }

    // MARK: Title / run lifecycle

    /// Title screen primary button: start the cutscene on a fresh save, otherwise
    /// drop back into the last expedition the player chose.
    func beginFromTitle() {
        if hasProgress, isLevelUnlocked(currentLevelID) {
            enterLevel(currentLevelID)
        } else {
            overlay = .intro
        }
    }

    func startNewGame() {
        runID += 1
        runSeed = UInt64.random(in: 1...(UInt64.max >> 2))
        phase = .title
        started = false
        health = 10
        maxHealth = 10
        stamina = maxStamina
        aether = 0
        score = 0
        kills = 0
        depth = 0
        gold = 0
        inventory = InventoryGrid()
        inventory.add(.copperPickBlade, count: 1)
        inventory.add(.healthPotion, count: 2)
        selectedSlot = 0
        boss = nil
        isMenuOpen = false
        toast = nil
        overlay = .intro
        lastRunSummary = nil
        currentLevelID = 1
        highestUnlockedLevel = 1
        completedLevels = []
        skillPoints = 0
        unlockedSkills = []
        relics = []
        achievements = []
        metNPCs = []
        claimedQuests = []
        blueprints = 0
        heartContainers = 0
        levelDamageTaken = 0
        levelElixirsUsed = 0
        levelKills = [:]
        totalHits = 0
        blocksMined = 0
        dialogueShowsMeeting = false
        menuTab = .forge
        bridge.runID = runID
        bridge.health = health
        bridge.stamina = stamina
        bridge.aether = 0
        bridge.minimapImage = nil
        input.reset()
        rebuildLoadout()
        save()
    }

    func finishIntro() {
        overlay = nil
        enterLevel(1)
    }

    func enterLevel(_ id: Int) {
        let clamped = max(1, min(id, GameContent.secretLevel))
        guard clamped <= highestUnlockedLevel || completedLevels.contains(clamped) else { return }
        currentLevelID = clamped
        started = true
        health = maxHealth
        stamina = maxStamina
        aether = 50
        score = 0
        kills = 0
        depth = 0
        boss = nil
        isMenuOpen = false
        toast = nil
        overlay = nil
        dialogueShowsMeeting = false
        lastRunSummary = nil
        levelDamageTaken = 0
        levelElixirsUsed = 0
        levelKills = [:]
        phase = .playing
        runID += 1
        bridge.runID = runID
        bridge.health = health
        bridge.stamina = stamina
        bridge.aether = aether
        bridge.minimapImage = nil
        input.reset()
        rebuildLoadout()
        sceneToken += 1
        startTimerIfNeeded()
        save()
    }

    func travel(toLevel id: Int) {
        guard isLevelUnlocked(id) else { return }
        isMenuOpen = false
        enterLevel(id)
    }

    func respawn() {
        guard phase == .dead else { return }
        health = maxHealth
        stamina = maxStamina
        aether = max(aether, 50)
        boss = nil
        toast = nil
        overlay = nil
        levelDamageTaken = 0
        levelElixirsUsed = 0
        levelKills = [:]
        phase = .playing
        runID += 1
        bridge.runID = runID
        bridge.health = health
        bridge.stamina = stamina
        bridge.aether = aether
        input.reset()
        rebuildLoadout()
        startTimerIfNeeded()
        save()
    }

    func returnToTitle() {
        phase = .title
        isMenuOpen = false
        overlay = nil
        boss = nil
        toast = nil
        dialogueShowsMeeting = false
        input.reset()
        timer?.invalidate()
        timer = nil
        save()
        bridge.runID = runID
    }

    func handlePlayerDeath() {
        guard phase == .playing else { return }
        AudioService.shared.play(.death)
        health = 0
        bridge.health = 0
        phase = .dead
        isMenuOpen = false
        overlay = nil
        boss = nil
        input.reset()
        bestScore = max(bestScore, score)
        bestDepth = max(bestDepth, depth)
        lastRunSummary = RunSummary(score: score, depth: depth, kills: kills,
                                    seed: runSeed, levelName: currentLevel.name)
        save()
    }

    // MARK: Level completion

    func completeLevel() {
        guard phase == .playing, overlay == nil else { return }
        let id = currentLevelID
        let definition = GameContent.level(id)
        let firstClear = !completedLevels.contains(id)
        let npcsBefore = Set(unlockedNPCs)

        var goldGained = 0
        var containersGained = 0
        var pointsGained = 0
        var newRelic: String?
        var unlockedSecret = false

        if firstClear {
            completedLevels.insert(id)
            goldGained = 60 + id * 12 + (definition.isBossLevel ? 80 : 0)
            pointsGained = definition.isBossLevel ? 2 : 1
            if id % 2 == 0 && heartContainers < maxHeartContainers {
                containersGained = 1
            }
            if definition.isBossLevel && blueprints < 4 {
                blueprints += 1
            }
            if let relicID = GameContent.relicMilestones[id], !relics.contains(relicID) {
                relics.insert(relicID)
                newRelic = relicID
            }
            if id < GameContent.secretLevel {
                highestUnlockedLevel = max(highestUnlockedLevel, min(id + 1, GameContent.maxLevel))
                if id == GameContent.maxLevel && blueprints >= 4 {
                    highestUnlockedLevel = max(highestUnlockedLevel, GameContent.secretLevel)
                    unlockedSecret = true
                }
            }
        } else {
            goldGained = 25
        }

        gold += goldGained
        skillPoints += pointsGained
        if containersGained > 0 {
            addHeartContainers(containersGained, heal: false)
        }
        health = maxHealth
        bridge.health = health
        input.reset()
        rebuildLoadout()

        // Trophies tied to clearing a specific expedition.
        switch id {
        case 1:
            if levelDamageTaken == 0 { unlock("dangerousAlone") }
        case 5:
            unlock("timberToppled")
            if levelDamageTaken == 0 { unlock("untouchableTimber") }
        case 10:
            unlock("dragonCooler")
        case 15:
            unlock("grounded")
            if levelElixirsUsed == 0 { unlock("eyeOfTheStorm") }
        case 17:
            if levelElixirsUsed == 0 { unlock("mirrorMirror") }
        case 19:
            unlock("wrongRealm")
        case 20:
            unlock("coreRestored")
            if levelElixirsUsed == 0 { unlock("tennisMatch") }
        case 21:
            unlock("masterBlueprint")
        default:
            break
        }
        if unlockedNPCs.count == 5 && npcsBefore.count < 5 {
            unlock("homeSweetMeadow")
        }
        if unlockedSkills.count == 12 && unlockedNPCs.count == 5 {
            unlock("aetherArchitect")
        }
        if maxHealth >= 40 {
            unlock("heartOfGold")
        }

        let nextID: Int? = (id < GameContent.secretLevel && isLevelUnlocked(id + 1)) ? id + 1 : nil
        let summary = LevelSummary(levelID: id,
                                   levelName: definition.name,
                                   actNumeral: definition.act.numeral,
                                   firstClear: firstClear,
                                   goldGained: goldGained,
                                   containersGained: containersGained,
                                   pointsGained: pointsGained,
                                   newRelicID: newRelic,
                                   nextLevelID: nextID,
                                   unlockedSecret: unlockedSecret,
                                   kills: kills)
        boss = nil
        save()
        Haptics.success()
        AudioService.shared.play(.levelClear)
        if id == GameContent.maxLevel && firstClear {
            overlay = .ending(summary)
        } else {
            overlay = .levelComplete(summary)
        }
    }

    func nextLevel() {
        guard phase == .playing else { return }
        let target: Int?
        if let summary = activeLevelSummary {
            target = summary.nextLevelID
        } else {
            target = nil
        }
        guard let target else {
            openCamp(tab: .town)
            return
        }
        enterLevel(target)
    }

    private var activeLevelSummary: LevelSummary? {
        switch overlay {
        case .levelComplete(let summary): return summary
        case .ending(let summary): return summary
        default: return nil
        }
    }

    func openCamp(tab: MenuTab = .town) {
        guard phase == .playing else { return }
        overlay = nil
        dialogueShowsMeeting = false
        isMenuOpen = true
        menuTab = tab
        input.reset()
        Haptics.tap()
    }

    func dismissOverlay() {
        overlay = nil
        dialogueShowsMeeting = false
    }

    // MARK: Combat / economy

    func applyDamage(_ amount: Int, deferDeath: Bool = false) {
        guard phase == .playing, amount > 0 else { return }
        AudioService.shared.play(.hurt)
        let scaled = max(1, Int((Double(amount) * difficulty.damageMultiplier).rounded()))
        health = max(0, health - scaled)
        levelDamageTaken += scaled
        bridge.health = health
        if health == 0 && !deferDeath {
            handlePlayerDeath()
        }
    }

    func applyStaminaCost(_ amount: Double) {
        guard phase == .playing else { return }
        stamina = max(0, stamina - amount)
        bridge.stamina = stamina
    }

    func applyAetherGain(_ amount: Double) {
        guard phase == .playing, amount > 0 else { return }
        aether = min(100, aether + amount)
    }

    func applyAetherCost(_ amount: Double) {
        guard phase == .playing, amount > 0 else { return }
        aether = max(0, aether - amount)
    }

    func addScore(_ amount: Int) {
        guard phase == .playing, amount > 0 else { return }
        score += amount
    }

    func registerKill(_ kind: EnemyKind) {
        guard phase == .playing else { return }
        kills += 1
        score += kind.score
        levelKills[kind, default: 0] += 1
        if currentLevelID == 1, levelKills[.slime, default: 0] >= 10 {
            unlock("cluckpocalypse")
        }
    }

    func hitLanded() {
        totalHits += 1
        if totalHits >= 100 {
            unlock("deadeye")
        }
    }

    func blockMined() {
        blocksMined += 1
    }

    func updateDepth(_ meters: Int) {
        guard phase == .playing, meters != depth else { return }
        depth = meters
        if meters > bestDepth {
            bestDepth = meters
        }
    }

    func collectFromWorld(_ item: ItemID, count: Int) {
        guard phase == .playing, count > 0 else { return }
        AudioService.shared.play(.pickup)
        let leftover = inventory.add(item, count: count)
        if leftover > 0 {
            showToast("Satchel is full")
        } else {
            showPickupToast(for: item, count: count)
        }
        rebuildLoadout()
        save()
    }

    private func showPickupToast(for item: ItemID, count: Int) {
        let now = Date()
        let rare = item == .crystal || item == .goldOre || item.category != .material || item.tier >= 4
        guard rare || now.timeIntervalSince(lastPickupToastAt) > 1.4 else { return }
        lastPickupToastAt = now
        showToast("+\(count) \(item.displayName)")
    }

    // MARK: Inventory / crafting

    func canCraft(_ recipe: CraftingRecipe) -> Bool {
        recipe.ingredients.allSatisfy { inventory.count(of: $0.item) >= $0.count }
    }

    @discardableResult
    func craft(_ recipe: CraftingRecipe) -> Bool {
        guard canCraft(recipe) else {
            showToast("Missing materials for \(recipe.title)")
            Haptics.failure()
            return false
        }
        guard inventory.canFit(recipe.output, count: recipe.outputCount) else {
            showToast("Your satchel is full")
            Haptics.failure()
            return false
        }
        for ingredient in recipe.ingredients {
            _ = inventory.remove(ingredient.item, count: ingredient.count)
        }
        inventory.add(recipe.output, count: recipe.outputCount)
        AudioService.shared.play(.craft)
        rebuildLoadout()
        unlock("firstSwing")
        if recipe.output == .trueMasterPickBlade {
            unlock("trueTinkerer")
        }
        showToast("Forged \(recipe.output.displayName)")
        Haptics.success()
        save()
        return true
    }

    func ingredientCount(_ item: ItemID) -> Int {
        inventory.count(of: item)
    }

    func selectSlot(_ index: Int) {
        guard index >= 0, index < inventory.columns else { return }
        selectedSlot = index
        AudioService.shared.play(.click)
        Haptics.tap()
    }

    /// LB/RB on a controller: steps through the hotbar and wraps around.
    func cycleHotbar(by step: Int) {
        guard phase == .playing, step != 0 else { return }
        let columns = inventory.columns
        let next = ((selectedSlot + step) % columns + columns) % columns
        selectedSlot = next
        AudioService.shared.play(.click)
        Haptics.tap()
    }

    func ownsRelic(_ id: String) -> Bool {
        relics.contains(id)
    }

    @discardableResult
    func useSelectedConsumable() -> Bool {
        useHealthPotion()
    }

    @discardableResult
    func useHealthPotion() -> Bool {
        guard phase == .playing else { return false }
        guard inventory.count(of: .healthPotion) > 0 else {
            showToast("No elixir in your satchel")
            return false
        }
        guard health < maxHealth else {
            showToast("Already at full health")
            return false
        }
        _ = inventory.remove(.healthPotion, count: 1)
        health = min(maxHealth, health + bridge.loadout.elixirHeal)
        levelElixirsUsed += 1
        bridge.health = health
        rebuildLoadout()
        showToast("Elixir restores \(bridge.loadout.elixirHeal / 2) hearts")
        AudioService.shared.play(.pickup)
        Haptics.success()
        save()
        return true
    }

    // MARK: Menu

    func setMenu(open: Bool, tab: MenuTab? = nil) {
        guard phase == .playing else {
            isMenuOpen = false
            return
        }
        if let tab { menuTab = tab }
        isMenuOpen = open
        AudioService.shared.play(.click)
        input.reset()
        Haptics.tap()
    }

    func toggleMenu() {
        setMenu(open: !isMenuOpen)
    }

    func togglePause() {
        isPaused.toggle()
    }

    // MARK: Villagers and quests

    func presentDialogue(_ npc: NPCID) {
        guard isNPCUnlocked(npc) else { return }
        dialogueShowsMeeting = !metNPCs.contains(npc.rawValue)
        metNPCs.insert(npc.rawValue)
        AudioService.shared.play(.click)
        overlay = .dialogue(npc)
        save()
    }

    func dialogueText(for npc: NPCID) -> String {
        let def = GameContent.npc(npc)
        if dialogueShowsMeeting && !claimedQuests.contains(npc.rawValue) {
            return def.meetText
        }
        if claimedQuests.contains(npc.rawValue) {
            return def.doneText
        }
        if canTurnIn(npc) {
            return def.questText
        }
        return def.reminderText
    }

    func townText(for npc: NPCID) -> String {
        let def = GameContent.npc(npc)
        if claimedQuests.contains(npc.rawValue) {
            return def.doneText
        }
        if !metNPCs.contains(npc.rawValue) {
            return def.meetText
        }
        if canTurnIn(npc) {
            return def.questText
        }
        return def.reminderText
    }

    func canTurnIn(_ npc: NPCID) -> Bool {
        guard !claimedQuests.contains(npc.rawValue), isNPCUnlocked(npc) else { return false }
        let def = GameContent.npc(npc)
        return def.needs.allSatisfy { inventory.count(of: $0.item) >= $0.count }
    }

    func questActive(_ npc: NPCID) -> Bool {
        isNPCUnlocked(npc) && !claimedQuests.contains(npc.rawValue)
    }

    func turnIn(_ npc: NPCID) {
        guard canTurnIn(npc) else { return }
        let def = GameContent.npc(npc)
        for need in def.needs {
            _ = inventory.remove(need.item, count: need.count)
        }
        claimedQuests.insert(npc.rawValue)
        gold += def.rewardGold
        skillPoints += def.rewardPoints
        if def.rewardContainers > 0 {
            addHeartContainers(def.rewardContainers, heal: true)
        }
        for reward in def.rewardItems {
            _ = inventory.add(reward.item, count: reward.count)
        }
        if npc == .lyra {
            unlock("masterCartographer")
            unlock("songOfShower")
        }
        if npc == .vesper || npc == .bram {
            if maxHealth >= 40 { unlock("heartOfGold") }
        }
        rebuildLoadout()
        dialogueShowsMeeting = false
        showToast("Quest complete — \(def.questTitle)")
        Haptics.success()
        save()
    }

    // MARK: Resonance skills

    func canLearn(_ node: SkillNode) -> Bool {
        guard !unlockedSkills.contains(node.id), skillPoints > 0 else { return false }
        if let requires = node.requires {
            return unlockedSkills.contains(requires)
        }
        return true
    }

    func learnSkill(_ node: SkillNode) {
        guard canLearn(node) else {
            Haptics.failure()
            return
        }
        skillPoints -= 1
        unlockedSkills.insert(node.id)
        AudioService.shared.play(.relic)
        rebuildLoadout()
        if unlockedSkills.count == 12 && unlockedNPCs.count == 5 {
            unlock("aetherArchitect")
        }
        showToast("Learned \(node.name)")
        Haptics.success()
        save()
    }

    // MARK: Trophies

    func unlock(_ id: String) {
        guard !achievements.contains(id) else { return }
        guard GameContent.achievements.contains(where: { $0.id == id }) else { return }
        achievements.insert(id)
        if let def = GameContent.achievements.first(where: { $0.id == id }) {
            showToast("Trophy earned — \(def.name)")
        }
    }

    private func addHeartContainers(_ count: Int, heal: Bool) {
        heartContainers = min(maxHeartContainers, heartContainers + count)
        maxHealth = min(40, 10 + heartContainers * 2)
        if heal {
            health = maxHealth
            bridge.health = health
        }
    }

    // MARK: Boss

    func setBoss(_ status: BossStatus) {
        boss = status
    }

    func updateBoss(fraction: Double) {
        guard var current = boss else { return }
        current.fraction = max(0, min(1, fraction))
        boss = current
    }

    func clearBoss() {
        boss = nil
    }

    // MARK: Toasts

    func showToast(_ text: String) {
        toastCounter += 1
        let message = ToastMessage(id: toastCounter, text: text, expiresAt: Date().addingTimeInterval(2.4))
        toast = message
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard let self, let current = self.toast, current.id == message.id else { return }
            self.toast = nil
        }
    }

    // MARK: Tick

    private func startTimerIfNeeded() {
        guard timer == nil else { return }
        lastTick = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
    }

    private func tick() {
        let now = Date()
        let delta = min(0.25, now.timeIntervalSince(lastTick))
        lastTick = now

        if phase == .playing && !isMenuOpen && !isPaused {
            if stamina < maxStamina {
                stamina = min(maxStamina, stamina + 14 * delta)
            }
        }
        bridge.stamina = stamina
        bridge.health = health

        playtime += delta
        if playtime - playtimeSaved >= 10 {
            playtimeSaved = playtime
            UserDefaults.standard.set(playtime, forKey: "zelraria.playtime")
        }

        if let message = toast, now >= message.expiresAt {
            toast = nil
        }
    }

    // MARK: Loadout

    private func makeLoadout() -> PlayerLoadout {
        var loadout = PlayerLoadout()

        var best: ItemID?
        for slot in inventory.slots {
            guard let item = slot.item, slot.count > 0, let tier = item.pickaxeTier else { continue }
            if best == nil || tier > (best?.pickaxeTier ?? 0) {
                best = item
            }
        }
        let tier = best?.pickaxeTier ?? 1
        let baseDamage = best?.bladeDamage ?? 1
        loadout.toolTier = tier
        loadout.toolName = best?.displayName ?? "Bare Hands"
        loadout.weaponName = loadout.toolName

        var damage = Double(baseDamage)
        var mineCooldown = 0.26
        var defense = 0
        var doubleDrop = 0.0
        var crit = 0.0
        var aetherMine = 4.0
        var aetherHit = 3.0
        var dashUnlocked = relics.contains("grappleVine")
        var dashCost = 18.0
        var moveSpeed: CGFloat = 0
        let echo = relics.contains("boomerang")

        // Relic passives.
        if relics.contains("goggles") { doubleDrop += 0.10 }
        if relics.contains("blastBombs") { crit += 0.05 }
        if relics.contains("aetherHook") { dashCost -= 4 }

        // Resonance skills.
        if unlockedSkills.contains("delver1") { mineCooldown *= 0.8 }
        if unlockedSkills.contains("delver2") { defense += 1 }
        if unlockedSkills.contains("delver3") { doubleDrop += 0.08 }
        if unlockedSkills.contains("delver4") { doubleDrop += 0.07; aetherMine += 5 }
        if unlockedSkills.contains("hero1") { damage *= 1.15 }
        if unlockedSkills.contains("hero2") { aetherHit += 2 }
        if unlockedSkills.contains("hero3") { defense += 1 }
        if unlockedSkills.contains("hero4") { crit += 0.20 }
        if unlockedSkills.contains("wind1") { moveSpeed += 0.10 }
        if unlockedSkills.contains("wind2") { dashUnlocked = true; dashCost -= 4 }
        if unlockedSkills.contains("wind3") { aetherMine += 4; aetherHit += 2 }
        if unlockedSkills.contains("wind4") { crit += 0.10; dashCost *= 0.7 }

        loadout.weaponDamage = max(1, Int(damage.rounded(.up)))
        loadout.mineCooldown = mineCooldown
        loadout.defense = defense
        loadout.doubleDropChance = min(0.5, doubleDrop)
        loadout.critChance = min(0.6, crit)
        loadout.aetherOnMine = aetherMine
        loadout.aetherOnHit = aetherHit
        loadout.dashUnlocked = dashUnlocked
        loadout.dashCost = max(4, dashCost)
        loadout.echoStrike = echo
        loadout.moveSpeedBonus = moveSpeed
        return loadout
    }

    private func rebuildLoadout() {
        let loadout = makeLoadout()
        bridge.loadout = loadout
        bridge.relics = relics
        dashUnlocked = loadout.dashUnlocked
    }

    // MARK: Persistence

    // MARK: - Screenshot capture

    /// Sets up a disposable run for the screenshot harness. Never saves.
    func prepareCaptureRun(levelID: Int, tier: Int, relics: Set<String>) {
        suppressSave = true
        runID += 1
        runSeed = 20261222
        self.relics = relics
        highestUnlockedLevel = GameContent.secretLevel
        completedLevels = Set(1...20)
        achievements = []
        unlockedSkills = []
        skillPoints = 0
        heartContainers = 5
        maxHealth = 20
        health = maxHealth
        stamina = maxStamina
        aether = 60
        score = 0
        kills = 0
        depth = 0
        gold = 0
        blueprints = 0
        inventory = InventoryGrid()
        inventory.add(Self.pickBlade(forTier: tier), count: 1)
        inventory.add(.healthPotion, count: 2)
        inventory.add(.timber, count: 20)
        inventory.add(.ironOre, count: 12)
        inventory.add(.amberSap, count: 6)
        selectedSlot = 2
        started = true
        boss = nil
        isMenuOpen = false
        toast = nil
        overlay = nil
        lastRunSummary = nil
        levelDamageTaken = 0
        levelElixirsUsed = 0
        levelKills = [:]
        currentLevelID = max(1, min(levelID, GameContent.secretLevel))
        phase = .playing
        bridge.runID = runID
        bridge.health = health
        bridge.stamina = stamina
        bridge.aether = aether
        bridge.minimapImage = nil
        input.reset()
        rebuildLoadout()
        sceneToken += 1
    }

    private static func pickBlade(forTier tier: Int) -> ItemID {
        switch tier {
        case 2: return .ironPickBlade
        case 3: return .sunstonePickBlade
        case 4: return .obsidianPickBlade
        case 5: return .mythrilPickBlade
        case 6: return .astralPickBlade
        case 7: return .trueMasterPickBlade
        default: return .copperPickBlade
        }
    }

    private func save() {
        guard !suppressSave else { return }
        var snapshot: [[String: Int]] = []
        for slot in inventory.slots {
            if let item = slot.item, slot.count > 0 {
                snapshot.append([item.rawValue: slot.count])
            }
        }
        let data = SaveData(started: started,
                            currentLevelID: currentLevelID,
                            highestUnlockedLevel: highestUnlockedLevel,
                            completedLevels: Array(completedLevels).sorted(),
                            skillPoints: skillPoints,
                            unlockedSkills: Array(unlockedSkills),
                            relics: Array(relics),
                            achievements: Array(achievements),
                            metNPCs: Array(metNPCs),
                            claimedQuests: Array(claimedQuests),
                            blueprints: blueprints,
                            heartContainers: heartContainers,
                            gold: gold,
                            inventory: snapshot,
                            bestScore: bestScore,
                            bestDepth: bestDepth)
        if let encoded = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(encoded, forKey: DefaultsKey.save)
        }
    }

    private func restore(_ saved: SaveData) {
        started = saved.started
        currentLevelID = max(1, min(saved.currentLevelID, GameContent.secretLevel))
        highestUnlockedLevel = max(1, min(saved.highestUnlockedLevel, GameContent.secretLevel))
        completedLevels = Set(saved.completedLevels)
        skillPoints = saved.skillPoints
        unlockedSkills = Set(saved.unlockedSkills)
        relics = Set(saved.relics)
        achievements = Set(saved.achievements)
        metNPCs = Set(saved.metNPCs)
        claimedQuests = Set(saved.claimedQuests)
        blueprints = saved.blueprints
        heartContainers = min(maxHeartContainers, saved.heartContainers)
        maxHealth = min(40, 10 + heartContainers * 2)
        health = maxHealth
        gold = saved.gold
        bestScore = saved.bestScore
        bestDepth = saved.bestDepth
        inventory = InventoryGrid()
        for entry in saved.inventory {
            for (raw, count) in entry {
                if let item = ItemID(rawValue: raw) {
                    _ = inventory.add(item, count: count)
                }
            }
        }
        if inventory.isEmpty {
            inventory.add(.copperPickBlade, count: 1)
            inventory.add(.healthPotion, count: 2)
        }
        phase = .title
    }
}
