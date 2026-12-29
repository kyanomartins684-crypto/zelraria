//
//  CraftingMenuView.swift
//  Zelraria
//
//  The satchel overlay with four tabs: FORGE (recipes + inventory), TOWN
//  (villagers, quests and the expedition map), SKILLS (Resonance tree) and
//  CODEX (trophies, relics and the bow DPS calculator).
//

import SwiftUI

struct CraftingMenuView: View {
    @ObservedObject var state: GameStateManager
    @ObservedObject private var controller = ControllerService.shared
    let onClose: () -> Void
    let onExitToTitle: () -> Void
    var onShowHelp: () -> Void = {}
    var isHelpOpen: Bool = false
    var onShowSettings: () -> Void = {}
    var isSettingsOpen: Bool = false

    @State private var inspectedSlot: Int?
    @State private var showExitConfirm = false
    @State private var townSection: TownSection = .villagers
    @State private var selectedNPC: NPCID = .orin
    @State private var codexSection: CodexSection = .trophies

    // Controller focus per tab.
    @State private var forgeFocus: Int = 0
    @State private var townFocus: Int = 0
    @State private var skillFocus: Int = 0

    // Bow DPS calculator inputs.
    @State private var calcBase: Double = 40
    @State private var calcAmmo: Double = 12
    @State private var calcDraw: Double = 1.1
    @State private var calcCrit: Double = 0.25
    @State private var calcArmor: Double = 1

    private enum TownSection { case villagers, expeditions }
    private enum CodexSection { case trophies, bow }

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.66)

            ZStack {
                Color.black.opacity(0.78)
                    .ignoresSafeArea()

                VStack(spacing: 10 * scale) {
                    header(scale)
                    tabBar(scale)

                    Group {
                        switch state.menuTab {
                        case .forge:
                            forgeTab(scale)
                        case .town:
                            townTab(scale)
                        case .skills:
                            skillsTab(scale)
                        case .codex:
                            codexTab(scale)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    footer(scale)
                }
                .padding(12 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 13 * scale, style: .continuous)
                        .fill(Color(red: 0.063, green: 0.078, blue: 0.110))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 13 * scale, style: .continuous)
                        .stroke(Color(uiColor: GameColors.gold).opacity(0.28), lineWidth: 1)
                )
                .padding(.horizontal, geo.safeAreaInsets.leading + 6)
                .padding(.trailing, geo.safeAreaInsets.trailing + 6)
                .padding(.vertical, geo.safeAreaInsets.bottom + 4)
                .shadow(color: .black.opacity(0.6), radius: 18)
            }
        }
        .alert("Return to the title screen?", isPresented: $showExitConfirm) {
            Button("Stay", role: .cancel) { }
            Button("Return to title", role: .destructive) { onExitToTitle() }
        } message: {
            Text("Your progress, satchel and trophies are saved.")
        }
        .onChange(of: controller.lastCommand) { event in
            handleController(event)
        }
    }

    // MARK: Controller navigation

    private func handleController(_ event: ControllerCommandEvent?) {
        guard let event, !showExitConfirm, !isHelpOpen, !isSettingsOpen else { return }
        switch event.command {
        case .tabLeft, .left:
            switchTab(-1)
        case .tabRight, .right:
            switchTab(1)
        case .up:
            moveFocus(-1)
        case .down:
            moveFocus(1)
        case .confirm:
            activateFocus()
        default:
            break
        }
    }

    private func switchTab(_ step: Int) {
        let tabs = MenuTab.allCases
        guard let current = tabs.firstIndex(of: state.menuTab) else { return }
        let next = ((current + step) % tabs.count + tabs.count) % tabs.count
        state.menuTab = tabs[next]
        Haptics.tap()
    }

    private var unlockedLevelList: [LevelDefinition] {
        GameContent.levels.filter { state.isLevelUnlocked($0.id) }
    }

    private func moveFocus(_ step: Int) {
        switch state.menuTab {
        case .forge:
            let count = RecipeBook.all.count
            forgeFocus = ((forgeFocus + step) % count + count) % count
        case .town:
            if townSection == .villagers {
                let npcs = state.unlockedNPCs
                guard !npcs.isEmpty else { return }
                let current = npcs.firstIndex(of: selectedNPC) ?? 0
                let next = ((current + step) % npcs.count + npcs.count) % npcs.count
                selectedNPC = npcs[next]
                townFocus = next
            } else {
                let levels = unlockedLevelList
                guard !levels.isEmpty else { return }
                townFocus = ((townFocus + step) % levels.count + levels.count) % levels.count
            }
        case .skills:
            let count = GameContent.skills.count
            skillFocus = ((skillFocus + step) % count + count) % count
        case .codex:
            codexSection = codexSection == .trophies ? .bow : .trophies
        }
        Haptics.tap()
    }

    private func activateFocus() {
        switch state.menuTab {
        case .forge:
            guard RecipeBook.all.indices.contains(forgeFocus) else { return }
            let recipe = RecipeBook.all[forgeFocus]
            if state.canCraft(recipe) {
                state.craft(recipe)
            } else {
                state.showToast("Missing materials for \(recipe.title)")
                Haptics.failure()
            }
        case .town:
            if townSection == .villagers {
                let npcs = state.unlockedNPCs
                guard !npcs.isEmpty else { return }
                let npc = npcs.contains(selectedNPC) ? selectedNPC : npcs[0]
                if state.canTurnIn(npc) { state.turnIn(npc) } else { state.presentDialogue(npc) }
            } else {
                let levels = unlockedLevelList
                guard levels.indices.contains(townFocus) else { return }
                state.travel(toLevel: levels[townFocus].id)
            }
        case .skills:
            guard GameContent.skills.indices.contains(skillFocus) else { return }
            state.learnSkill(GameContent.skills[skillFocus])
        case .codex:
            codexSection = codexSection == .trophies ? .bow : .trophies
        }
    }

    // MARK: Header

    private func header(_ scale: CGFloat) -> some View {
        HStack(spacing: 6 * scale) {
            VStack(alignment: .leading, spacing: 1) {
                Text(state.menuTab.title)
                    .font(.system(size: 16 * scale, weight: .black, design: .serif))
                    .tracking(3 * scale)
                    .foregroundColor(Color(uiColor: GameColors.gold))
                Text(state.menuTab.subtitle)
                    .font(.system(size: 7.5 * scale, weight: .medium))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.55))
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            statPip(icon: "heart.fill", text: "\(state.health / 2)/\(state.maxHearts)",
                    tint: Color(uiColor: GameColors.blood), scale: scale)
            statPip(icon: "diamond.fill", text: "\(state.gold)",
                    tint: Color(uiColor: GameColors.parchment), scale: scale)
            statPip(icon: "sparkles", text: "\(Int(state.aether))",
                    tint: Color(uiColor: GameColors.crystal), scale: scale)
            statPip(icon: "circle.hexagongrid.fill", text: "\(state.skillPoints)",
                    tint: Color(uiColor: GameColors.moss), scale: scale)

            Button(action: onShowSettings) {
                HStack(spacing: 3 * scale) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 8 * scale, weight: .black))
                    Text("SETTINGS")
                        .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.6)
                }
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.8))
                .padding(.horizontal, 9 * scale)
                .padding(.vertical, 5 * scale)
                .background(
                    Capsule().stroke(Color.white.opacity(0.22), lineWidth: 0.9)
                )
            }
            .buttonStyle(.plain)

            Button(action: onShowHelp) {
                HStack(spacing: 3 * scale) {
                    Image(systemName: "questionmark")
                        .font(.system(size: 8 * scale, weight: .black))
                    Text("HELP")
                        .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.6)
                }
                .foregroundColor(Color(uiColor: GameColors.gold))
                .padding(.horizontal, 9 * scale)
                .padding(.vertical, 5 * scale)
                .background(
                    Capsule().stroke(Color(uiColor: GameColors.gold).opacity(0.5), lineWidth: 0.9)
                )
            }
            .buttonStyle(.plain)

            Button(action: onClose) {
                HStack(spacing: 3 * scale) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8 * scale, weight: .black))
                    Text("RESUME")
                        .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.6)
                }
                .foregroundColor(Color.black.opacity(0.85))
                .padding(.horizontal, 9 * scale)
                .padding(.vertical, 5 * scale)
                .background(
                    Capsule().fill(Color(uiColor: GameColors.gold))
                )
            }
            .buttonStyle(.plain)
        }
        .frame(height: 24 * scale)
    }

    private func statPip(icon: String, text: String, tint: Color, scale: CGFloat) -> some View {
        HStack(spacing: 2.5 * scale) {
            Image(systemName: icon)
                .font(.system(size: 7.5 * scale, weight: .bold))
            Text(text)
                .font(.system(size: 8.5 * scale, weight: .heavy, design: .rounded))
                .monospacedDigit()
        }
        .foregroundColor(tint)
        .padding(.horizontal, 6 * scale)
        .padding(.vertical, 4 * scale)
        .background(
            Capsule().fill(Color.white.opacity(0.05))
        )
    }

    private func tabBar(_ scale: CGFloat) -> some View {
        HStack(spacing: 4 * scale) {
            ForEach(MenuTab.allCases) { tab in
                let selected = state.menuTab == tab
                Button {
                    state.menuTab = tab
                    Haptics.tap()
                } label: {
                    HStack(spacing: 4 * scale) {
                        Image(systemName: tabIcon(tab))
                            .font(.system(size: 8 * scale, weight: .bold))
                        Text(tab.title)
                            .font(.system(size: 8.5 * scale, weight: .heavy, design: .rounded))
                            .tracking(1.2 * scale)
                        if tab == .skills && state.skillPoints > 0 {
                            Text("\(state.skillPoints)")
                                .font(.system(size: 6.5 * scale, weight: .black, design: .rounded))
                                .foregroundColor(Color.black.opacity(0.85))
                                .padding(.horizontal, 4 * scale)
                                .padding(.vertical, 1 * scale)
                                .background(Capsule().fill(Color(uiColor: GameColors.moss)))
                        }
                    }
                    .foregroundColor(selected ? Color(uiColor: GameColors.gold) : Color(uiColor: GameColors.parchment).opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                            .fill(selected ? Color(uiColor: GameColors.gold).opacity(0.14) : Color.white.opacity(0.03))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                            .stroke(selected ? Color(uiColor: GameColors.gold).opacity(0.55) : Color.white.opacity(0.06), lineWidth: 0.8)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func tabIcon(_ tab: MenuTab) -> String {
        switch tab {
        case .forge: return "hammer.fill"
        case .town: return "person.2.fill"
        case .skills: return "circle.hexagongrid.fill"
        case .codex: return "book.closed.fill"
        }
    }

    // MARK: Forge tab

    private func forgeTab(_ scale: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 8 * scale) {
            recipes(scale)
            satchel(scale, width: 248 * scale)
        }
    }

    private func recipes(_ scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4 * scale) {
            sectionLabel("RECIPES", scale: scale)
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 5 * scale),
                            GridItem(.flexible(), spacing: 5 * scale)
                        ],
                        spacing: 5 * scale
                    ) {
                        ForEach(Array(RecipeBook.all.enumerated()), id: \.element.id) { index, recipe in
                            recipeCard(recipe, scale: scale, focused: index == forgeFocus)
                        }
                    }
                    .padding(.bottom, 1)
                }
                .onChange(of: forgeFocus) { index in
                    guard RecipeBook.all.indices.contains(index) else { return }
                    withAnimation(.easeOut(duration: 0.15)) {
                        proxy.scrollTo(RecipeBook.all[index].id, anchor: .center)
                    }
                }
            }
        }
        .padding(6 * scale)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .zelrariaPanel(corner: 8 * scale)
    }

    private func recipeCard(_ recipe: CraftingRecipe, scale: CGFloat, focused: Bool = false) -> some View {
        let craftable = state.canCraft(recipe)

        return VStack(alignment: .leading, spacing: 3 * scale) {
            HStack(spacing: 4 * scale) {
                ItemGlyph(item: recipe.output, size: 17 * scale)
                VStack(alignment: .leading, spacing: 0) {
                    Text(recipe.title)
                        .font(.system(size: 8.5 * scale, weight: .bold, design: .serif))
                        .foregroundColor(Color(uiColor: GameColors.parchment))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(recipe.note)
                        .font(.system(size: 6 * scale, weight: .medium))
                        .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 4 * scale) {
                ForEach(recipe.ingredients) { ingredient in
                    let owned = state.ingredientCount(ingredient.item)
                    HStack(spacing: 1.5) {
                        ItemGlyph(item: ingredient.item, size: 9 * scale)
                        Text("\(owned)/\(ingredient.count)")
                            .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(owned >= ingredient.count
                                             ? Color(uiColor: GameColors.moss)
                                             : Color(uiColor: GameColors.blood).opacity(0.9))
                    }
                }
                Spacer(minLength: 0)
                Button {
                    state.craft(recipe)
                } label: {
                    Text(craftable ? "FORGE" : "NEED")
                        .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.5)
                        .foregroundColor(craftable ? Color.black.opacity(0.85)
                                                   : Color(uiColor: GameColors.parchment).opacity(0.35))
                        .padding(.horizontal, 6 * scale)
                        .padding(.vertical, 2.5 * scale)
                        .background(
                            Capsule().fill(craftable
                                           ? Color(uiColor: GameColors.gold)
                                           : Color.white.opacity(0.06))
                        )
                }
                .buttonStyle(.plain)
                .disabled(!craftable)
            }
        }
        .padding(5 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 7 * scale, style: .continuous)
                .fill(Color.white.opacity(craftable ? 0.055 : 0.032))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7 * scale, style: .continuous)
                .stroke(focused
                        ? Color(uiColor: GameColors.gold)
                        : (craftable
                           ? Color(uiColor: GameColors.gold).opacity(0.30)
                           : Color.white.opacity(0.06)),
                        lineWidth: focused ? 1.6 : 0.8)
        )
    }

    private func satchel(_ scale: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4 * scale) {
            HStack {
                sectionLabel("SATCHEL", scale: scale)
                Spacer()
                Text("\(state.inventory.slots.filter { !$0.isEmpty }.count)/\(state.inventory.slots.count)")
                    .font(.system(size: 7 * scale, weight: .bold, design: .rounded))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
            }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 2.5 * scale),
                               count: state.inventory.columns),
                spacing: 2.5 * scale
            ) {
                ForEach(0..<(state.inventory.columns * state.inventory.rows), id: \.self) { index in
                    slotButton(index, scale: scale)
                }
            }

            detailPanel(scale)

            Spacer(minLength: 0)
        }
        .padding(6 * scale)
        .frame(width: width, alignment: .topLeading)
        .frame(maxHeight: .infinity, alignment: .top)
        .zelrariaPanel(corner: 8 * scale)
    }

    private func slotButton(_ index: Int, scale: CGFloat) -> some View {
        let slot = state.inventory[index]
        let selected = inspectedSlot == index
        return Button {
            inspectedSlot = index
            Haptics.tap()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
                    .fill(Color.black.opacity(selected ? 0.55 : 0.32))
                RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
                    .stroke(selected
                            ? Color(uiColor: GameColors.gold)
                            : Color.white.opacity(0.10),
                            lineWidth: selected ? 1.2 : 0.6)
                if let item = slot.item {
                    ItemGlyph(item: item, size: 16 * scale)
                    if slot.count > 1 {
                        Text("\(slot.count)")
                            .font(.system(size: 5.5 * scale, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(uiColor: GameColors.parchment))
                            .padding(.horizontal, 1.5)
                            .background(Capsule().fill(Color.black.opacity(0.8)))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .padding(1)
                    }
                }
            }
            .frame(height: 22.5 * scale)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(slot.item?.displayName ?? "Empty slot \(index + 1)")
    }

    private func detailPanel(_ scale: CGFloat) -> some View {
        Group {
            if let index = inspectedSlot,
               state.inventory[index].item != nil,
               let item = state.inventory[index].item {
                VStack(alignment: .leading, spacing: 3 * scale) {
                    HStack(alignment: .top, spacing: 5 * scale) {
                        ItemGlyph(item: item, size: 24 * scale)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.displayName)
                                .font(.system(size: 9 * scale, weight: .bold, design: .serif))
                                .foregroundColor(Color(uiColor: GameColors.parchment))
                            Text(item.detail)
                                .font(.system(size: 6.5 * scale, weight: .medium))
                                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.55))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }

                    HStack(spacing: 4 * scale) {
                        Text(item.category.rawValue.uppercased())
                            .font(.system(size: 6 * scale, weight: .heavy, design: .rounded))
                            .tracking(0.8)
                            .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.75))
                        Text("x\(state.inventory[index].count)")
                            .font(.system(size: 6.5 * scale, weight: .bold, design: .rounded))
                            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.55))
                        Spacer(minLength: 0)
                        if item == .healthPotion {
                            Button {
                                state.useHealthPotion()
                            } label: {
                                Text("DRINK")
                                    .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                                    .foregroundColor(Color.black.opacity(0.85))
                                    .padding(.horizontal, 6 * scale)
                                    .padding(.vertical, 2.5 * scale)
                                    .background(Capsule().fill(Color(uiColor: GameColors.moss)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } else {
                HStack(spacing: 4 * scale) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 8 * scale))
                    Text("Tap a slot to inspect your haul.")
                        .font(.system(size: 7 * scale, weight: .medium))
                }
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.40))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(5 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                .fill(Color.white.opacity(0.04))
        )
    }

    // MARK: Town tab

    private func townTab(_ scale: CGFloat) -> some View {
        VStack(spacing: 4 * scale) {
            HStack(spacing: 4 * scale) {
                subTab("VILLAGERS", active: townSection == .villagers, scale: scale) { townSection = .villagers }
                subTab("EXPEDITIONS", active: townSection == .expeditions, scale: scale) { townSection = .expeditions }
                Spacer()
                Text("\(state.completedLevels.count)/21 CLEARED  ·  \(state.blueprints)/4 BLUEPRINTS")
                    .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                    .tracking(0.8 * scale)
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
            }

            if townSection == .villagers {
                villagersView(scale)
            } else {
                expeditionsView(scale)
            }
        }
    }

    private func subTab(_ title: String, active: Bool, scale: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                .tracking(1.2 * scale)
                .foregroundColor(active ? Color.black.opacity(0.85) : Color(uiColor: GameColors.parchment).opacity(0.6))
                .padding(.horizontal, 9 * scale)
                .padding(.vertical, 3.5 * scale)
                .background(Capsule().fill(active ? Color(uiColor: GameColors.gold) : Color.white.opacity(0.06)))
        }
        .buttonStyle(.plain)
    }

    private func villagersView(_ scale: CGFloat) -> some View {
        let npcs = state.unlockedNPCs
        let selected = npcs.contains(selectedNPC) ? selectedNPC : (npcs.first ?? .orin)

        return HStack(alignment: .top, spacing: 8 * scale) {
            VStack(alignment: .leading, spacing: 4 * scale) {
                sectionLabel("VILLAGERS", scale: scale)
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 4 * scale) {
                        ForEach(npcs, id: \.self) { npc in
                            npcRow(npc, selected: npc == selected, scale: scale)
                        }
                        ForEach(GameContent.npcs.filter { !npcs.contains($0.id) }, id: \.id) { npc in
                            lockedNpcRow(npc, scale: scale)
                        }
                    }
                }
            }
            .padding(6 * scale)
            .frame(width: 152 * scale, alignment: .topLeading)
            .frame(maxHeight: .infinity, alignment: .top)
            .zelrariaPanel(corner: 8 * scale)

            npcDetail(selected, scale: scale)
                .padding(7 * scale)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .zelrariaPanel(corner: 8 * scale)
        }
    }

    private func npcRow(_ npc: NPCID, selected: Bool, scale: CGFloat) -> some View {
        let def = GameContent.npc(npc)
        let claimed = state.claimedQuests.contains(npc.rawValue)
        let ready = state.canTurnIn(npc)
        let status = claimed ? "Quest done" : (ready ? "Deliver now" : "Quest open")

        return Button {
            selectedNPC = npc
            Haptics.tap()
        } label: {
            HStack(spacing: 5 * scale) {
                ZStack {
                    Circle().fill(Color(uiColor: def.tint).opacity(0.2))
                    Circle().stroke(Color(uiColor: def.tint), lineWidth: 1)
                    Image(systemName: def.symbol)
                        .font(.system(size: 8 * scale, weight: .bold))
                        .foregroundColor(Color(uiColor: def.tint))
                }
                .frame(width: 20 * scale, height: 20 * scale)

                VStack(alignment: .leading, spacing: 0) {
                    Text(def.name)
                        .font(.system(size: 8.5 * scale, weight: .bold, design: .serif))
                        .foregroundColor(Color(uiColor: GameColors.parchment))
                    Text(status)
                        .font(.system(size: 6 * scale, weight: .heavy, design: .rounded))
                        .foregroundColor(claimed ? Color(uiColor: GameColors.moss)
                                                 : (ready ? Color(uiColor: GameColors.gold)
                                                          : Color(uiColor: GameColors.parchment).opacity(0.45)))
                }
                Spacer(minLength: 0)
            }
            .padding(4 * scale)
            .background(
                RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                    .fill(selected ? Color(uiColor: GameColors.gold).opacity(0.14) : Color.white.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                    .stroke(selected ? Color(uiColor: GameColors.gold).opacity(0.5) : Color.clear, lineWidth: 0.8)
            )
        }
        .buttonStyle(.plain)
    }

    private func lockedNpcRow(_ npc: NPCDefinition, scale: CGFloat) -> some View {
        HStack(spacing: 5 * scale) {
            ZStack {
                Circle().fill(Color.white.opacity(0.05))
                Image(systemName: "person.crop.circle.badge.questionmark")
                    .font(.system(size: 9 * scale, weight: .bold))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.35))
            }
            .frame(width: 20 * scale, height: 20 * scale)

            VStack(alignment: .leading, spacing: 0) {
                Text("???")
                    .font(.system(size: 8.5 * scale, weight: .bold, design: .serif))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.4))
                Text("Clear Level \(npc.unlockLevel)")
                    .font(.system(size: 6 * scale, weight: .heavy, design: .rounded))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.3))
            }
            Spacer(minLength: 0)
        }
        .padding(4 * scale)
    }

    private func npcDetail(_ npc: NPCID, scale: CGFloat) -> some View {
        let def = GameContent.npc(npc)
        let claimed = state.claimedQuests.contains(npc.rawValue)

        return VStack(alignment: .leading, spacing: 5 * scale) {
            HStack(spacing: 6 * scale) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(def.name)
                        .font(.system(size: 13 * scale, weight: .black, design: .serif))
                        .foregroundColor(Color(uiColor: GameColors.parchment))
                    Text(def.role.uppercased())
                        .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                        .tracking(1.2 * scale)
                        .foregroundColor(Color(uiColor: def.tint))
                }
                Spacer(minLength: 0)
                Text(def.questTitle.uppercased())
                    .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                    .tracking(0.8 * scale)
                    .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.85))
                    .padding(.horizontal, 7 * scale)
                    .padding(.vertical, 3 * scale)
                    .background(Capsule().fill(Color.white.opacity(0.06)))
            }

            ScrollView(.vertical, showsIndicators: false) {
                Text(state.townText(for: npc))
                    .font(.system(size: 9 * scale, weight: .medium, design: .serif))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.88))
                    .lineSpacing(2 * scale)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !claimed {
                HStack(spacing: 7 * scale) {
                    ForEach(Array(def.needs.enumerated()), id: \.offset) { _, need in
                        let owned = state.ingredientCount(need.item)
                        HStack(spacing: 2 * scale) {
                            ItemGlyph(item: need.item, size: 11 * scale)
                            Text("\(owned)/\(need.count)")
                                .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                                .monospacedDigit()
                                .foregroundColor(owned >= need.count
                                                 ? Color(uiColor: GameColors.moss)
                                                 : Color(uiColor: GameColors.blood))
                        }
                    }
                    Spacer(minLength: 0)
                }
                Text("REWARD: \(def.rewardText)")
                    .font(.system(size: 6.8 * scale, weight: .semibold))
                    .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.8))
                    .lineLimit(2)
            } else {
                Text("REWARD CLAIMED: \(def.rewardText)")
                    .font(.system(size: 6.8 * scale, weight: .semibold))
                    .foregroundColor(Color(uiColor: GameColors.moss).opacity(0.85))
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            HStack(spacing: 7 * scale) {
                Button {
                    state.presentDialogue(npc)
                } label: {
                    Text("TALK")
                        .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.8 * scale)
                        .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.8))
                        .padding(.horizontal, 11 * scale)
                        .padding(.vertical, 5 * scale)
                        .background(Capsule().stroke(Color.white.opacity(0.24), lineWidth: 0.9))
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                if state.canTurnIn(npc) {
                    Button {
                        state.turnIn(npc)
                    } label: {
                        Text("DELIVER QUEST")
                            .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                            .tracking(0.8 * scale)
                            .foregroundColor(Color.black.opacity(0.85))
                            .padding(.horizontal, 12 * scale)
                            .padding(.vertical, 5 * scale)
                            .background(Capsule().fill(Color(uiColor: GameColors.moss)))
                    }
                    .buttonStyle(.plain)
                } else if claimed {
                    Label("QUEST COMPLETE", systemImage: "checkmark.seal.fill")
                        .font(.system(size: 7 * scale, weight: .heavy, design: .rounded))
                        .foregroundColor(Color(uiColor: GameColors.moss))
                }
            }
        }
    }

    private func expeditionsView(_ scale: CGFloat) -> some View {
        let unlockedLevels = unlockedLevelList
        return ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 6 * scale) {
                    ForEach(ActID.allCases) { act in
                        let levels = GameContent.levels.filter { $0.act == act && ($0.id <= 20 || state.isLevelUnlocked(21)) }
                        VStack(alignment: .leading, spacing: 3 * scale) {
                            HStack(spacing: 5 * scale) {
                                Text("ACT \(act.numeral) — \(act.title.uppercased())")
                                    .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                                    .tracking(1.2 * scale)
                                    .foregroundColor(Color(uiColor: act.accent))
                                Text(act.blurb)
                                    .font(.system(size: 6.5 * scale, weight: .medium))
                                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.4))
                                    .lineLimit(1)
                            }
                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: 4 * scale), count: 5),
                                spacing: 4 * scale
                            ) {
                                ForEach(levels) { level in
                                    levelCard(level, scale: scale,
                                              focused: unlockedLevels.firstIndex(where: { $0.id == level.id }) == townFocus)
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 2)
            }
            .onChange(of: townFocus) { index in
                guard unlockedLevels.indices.contains(index) else { return }
                withAnimation(.easeOut(duration: 0.15)) {
                    proxy.scrollTo(unlockedLevels[index].id, anchor: .center)
                }
            }
        }
    }

    private func levelCard(_ level: LevelDefinition, scale: CGFloat, focused: Bool = false) -> some View {
        let unlocked = state.isLevelUnlocked(level.id)
        let cleared = state.completedLevels.contains(level.id)
        let current = state.currentLevelID == level.id

        return Button {
            state.travel(toLevel: level.id)
        } label: {
            VStack(alignment: .leading, spacing: 1 * scale) {
                HStack(spacing: 2 * scale) {
                    Text("LV \(level.id)")
                        .font(.system(size: 6.5 * scale, weight: .black, design: .rounded))
                        .foregroundColor(Color(uiColor: level.act.accent))
                    Spacer(minLength: 0)
                    if cleared {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 7 * scale, weight: .bold))
                            .foregroundColor(Color(uiColor: GameColors.moss))
                    } else if !unlocked {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 7.5 * scale, weight: .bold))
                            .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.7))
                    } else if level.isBossLevel {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 6.5 * scale, weight: .bold))
                            .foregroundColor(Color(uiColor: GameColors.blood))
                    }
                }
                Text(level.name)
                    .font(.system(size: 7.5 * scale, weight: .bold, design: .serif))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(unlocked ? 0.95 : 0.35))
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(current ? "YOU ARE HERE" : (cleared ? "CLEARED" : (unlocked ? "TRAVEL" : "SEALED")))
                    .font(.system(size: 5.8 * scale, weight: .heavy, design: .rounded))
                    .tracking(0.6 * scale)
                    .foregroundColor(current ? Color(uiColor: GameColors.gold)
                                             : Color(uiColor: GameColors.parchment).opacity(0.4))
            }
            .padding(4 * scale)
            .frame(maxWidth: .infinity, minHeight: 44 * scale, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                    .fill(current ? Color(uiColor: GameColors.gold).opacity(0.12) : Color.white.opacity(unlocked ? 0.045 : 0.02))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                    .stroke(focused ? Color(uiColor: GameColors.gold)
                                    : (current ? Color(uiColor: GameColors.gold).opacity(0.6) : Color.white.opacity(0.07)),
                            lineWidth: focused ? 1.6 : 0.8)
            )
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .accessibilityLabel("Level \(level.id), \(level.name)")
    }

    // MARK: Skills tab

    private func skillsTab(_ scale: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 6 * scale) {
            ForEach(SkillBranch.allCases) { branch in
                branchPanel(branch, scale: scale)
            }
        }
    }

    private func branchPanel(_ branch: SkillBranch, scale: CGFloat) -> some View {
        let nodes = GameContent.skills.filter { $0.branch == branch }.sorted { $0.order < $1.order }

        return VStack(alignment: .leading, spacing: 4 * scale) {
            HStack(spacing: 4 * scale) {
                Image(systemName: branch.symbol)
                    .font(.system(size: 9 * scale, weight: .bold))
                    .foregroundColor(Color(uiColor: branch.tint))
                Text(branch.title.uppercased())
                    .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                    .tracking(1 * scale)
                    .foregroundColor(Color(uiColor: branch.tint))
            }
            Text(branch.blurb)
                .font(.system(size: 6.5 * scale, weight: .medium))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            let branchBase = (SkillBranch.allCases.firstIndex(of: branch) ?? 0) * 4
            ForEach(nodes) { node in
                skillCard(node, scale: scale, focused: branchBase + node.order - 1 == skillFocus)
            }
            Spacer(minLength: 0)
        }
        .padding(6 * scale)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .zelrariaPanel(corner: 8 * scale)
    }

    private func skillCard(_ node: SkillNode, scale: CGFloat, focused: Bool = false) -> some View {
        let learned = state.unlockedSkills.contains(node.id)
        let available = state.canLearn(node)
        let lockedByPrereq = !learned && !available && node.requires != nil && !state.unlockedSkills.contains(node.requires ?? "")

        return VStack(alignment: .leading, spacing: 2 * scale) {
            HStack(spacing: 4 * scale) {
                Image(systemName: node.symbol)
                    .font(.system(size: 8 * scale, weight: .bold))
                    .foregroundColor(learned ? Color(uiColor: GameColors.gold) : Color(uiColor: GameColors.parchment).opacity(0.55))
                    .frame(width: 12 * scale)
                Text(node.name)
                    .font(.system(size: 8 * scale, weight: .bold, design: .serif))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(learned ? 1 : 0.8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                if learned {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 8 * scale, weight: .bold))
                        .foregroundColor(Color(uiColor: GameColors.moss))
                }
            }
            Text(node.detail)
                .font(.system(size: 6.3 * scale, weight: .medium))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            if !learned {
                Button {
                    state.learnSkill(node)
                } label: {
                    Text(available ? "LEARN · 1 POINT" : (lockedByPrereq ? "LOCKED — NEEDS PREVIOUS" : "NEED A RESONANCE POINT"))
                        .font(.system(size: 6.2 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.5 * scale)
                        .foregroundColor(available ? Color.black.opacity(0.85) : Color(uiColor: GameColors.parchment).opacity(0.35))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 2.5 * scale)
                        .background(Capsule().fill(available ? Color(uiColor: GameColors.gold) : Color.white.opacity(0.06)))
                }
                .buttonStyle(.plain)
                .disabled(!available)
            }
        }
        .padding(4.5 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                .fill(Color.white.opacity(learned ? 0.06 : 0.03))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                .stroke(focused ? Color(uiColor: GameColors.gold)
                                : (learned ? Color(uiColor: GameColors.gold).opacity(0.35) : Color.white.opacity(0.06)),
                        lineWidth: focused ? 1.6 : 0.8)
        )
    }

    // MARK: Codex tab

    private func codexTab(_ scale: CGFloat) -> some View {
        VStack(spacing: 4 * scale) {
            HStack(spacing: 4 * scale) {
                subTab("TROPHIES", active: codexSection == .trophies, scale: scale) { codexSection = .trophies }
                subTab("BOW DPS", active: codexSection == .bow, scale: scale) { codexSection = .bow }
                Spacer()
                Text("\(state.achievements.count)/20 TROPHIES  ·  \(state.relics.count)/5 RELICS")
                    .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                    .tracking(0.8 * scale)
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
            }

            if codexSection == .trophies {
                trophiesView(scale)
            } else {
                bowView(scale)
            }
        }
    }

    private func trophiesView(_ scale: CGFloat) -> some View {
        VStack(spacing: 4 * scale) {
            HStack(spacing: 4 * scale) {
                ForEach(GameContent.relics) { relic in
                    let owned = state.relics.contains(relic.id)
                    HStack(spacing: 3 * scale) {
                        Image(systemName: relic.symbol)
                            .font(.system(size: 7.5 * scale, weight: .bold))
                            .foregroundColor(owned ? Color(uiColor: relic.tint) : Color(uiColor: GameColors.parchment).opacity(0.3))
                        Text(relic.name)
                            .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(owned ? 0.85 : 0.35))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 6 * scale)
                    .padding(.vertical, 3.5 * scale)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                            .fill(Color.white.opacity(owned ? 0.055 : 0.025))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                            .stroke(owned ? Color(uiColor: relic.tint).opacity(0.4) : Color.white.opacity(0.05), lineWidth: 0.8)
                    )
                }
            }

            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 5 * scale),
                        GridItem(.flexible(), spacing: 5 * scale)
                    ],
                    spacing: 4 * scale
                ) {
                    ForEach(GameContent.achievements, id: \.id) { achievement in
                        achievementRow(achievement, scale: scale)
                    }
                }
                .padding(.bottom, 2)
            }
        }
    }

        private func achievementRow(_ achievement: AchievementDef, scale: CGFloat) -> some View {
        let earned = state.achievements.contains(achievement.id)
        let hidden = achievement.secret && !earned
        let lockedIcon = achievement.secret ? "questionmark.circle.fill" : "bolt.fill"

        return HStack(alignment: .top, spacing: 5 * scale) {
            Image(systemName: earned ? "trophy.fill" : lockedIcon)
                .font(.system(size: 9 * scale, weight: .bold))
                .foregroundColor(earned ? Color(uiColor: GameColors.gold) : Color(uiColor: GameColors.parchment).opacity(0.3))
                .frame(width: 13 * scale)

            VStack(alignment: .leading, spacing: 0) {
                Text(hidden ? "Secret Trophy" : achievement.name)
                    .font(.system(size: 8 * scale, weight: .bold, design: .serif))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(earned ? 1 : 0.7))
                    .lineLimit(1)
                Text(hidden ? "Keep exploring Zelaria to reveal this one." : achievement.detail)
                    .font(.system(size: 6.2 * scale, weight: .medium))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 0)
        }
        .padding(4.5 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                .fill(Color.white.opacity(earned ? 0.055 : 0.025))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6 * scale, style: .continuous)
                .stroke(earned ? Color(uiColor: GameColors.gold).opacity(0.3) : Color.white.opacity(0.05), lineWidth: 0.8)
        )
    }

    private func bowView(_ scale: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 8 * scale) {
            VStack(alignment: .leading, spacing: 3 * scale) {
                sectionLabel("BOW & ARROW SCALING MATRIX", scale: scale)
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 3 * scale) {
                        ForEach(GameContent.bowRows) { row in
                            HStack(spacing: 5 * scale) {
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(row.bow)
                                        .font(.system(size: 8 * scale, weight: .bold, design: .serif))
                                        .foregroundColor(Color(uiColor: GameColors.parchment))
                                    Text(row.infusion)
                                        .font(.system(size: 6 * scale, weight: .medium))
                                        .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                Text("\(row.base) dmg · \(String(format: "%.2f", row.draw))s · x\(row.arrows)")
                                    .font(.system(size: 6.3 * scale, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.55))
                                Text(String(format: "%.1f", row.dps))
                                    .font(.system(size: 8.5 * scale, weight: .black, design: .rounded))
                                    .foregroundColor(Color(uiColor: GameColors.gold))
                                    .frame(width: 34 * scale, alignment: .trailing)
                            }
                            .padding(.horizontal, 5 * scale)
                            .padding(.vertical, 3.5 * scale)
                            .background(
                                RoundedRectangle(cornerRadius: 5 * scale, style: .continuous)
                                    .fill(Color.white.opacity(0.035))
                            )
                        }
                    }
                }
            }
            .padding(6 * scale)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .zelrariaPanel(corner: 8 * scale)

            VStack(alignment: .leading, spacing: 4 * scale) {
                sectionLabel("DPS CALCULATOR", scale: scale)
                sliderRow("BASE", value: $calcBase, range: 1...100, format: "%.0f", scale: scale)
                sliderRow("AMMO", value: $calcAmmo, range: 0...40, format: "%.0f", scale: scale)
                sliderRow("DRAW", value: $calcDraw, range: 0.4...1.4, format: "%.2fs", scale: scale)
                sliderRow("CRIT", value: $calcCrit, range: 0...1, format: "%.0f%%", scale: scale, percent: true)
                sliderRow("ARMOR", value: $calcArmor, range: 0...4, format: "%.1f", scale: scale)

                HStack(alignment: .firstTextBaseline, spacing: 4 * scale) {
                    Text(String(format: "%.1f", calculatedDPS))
                        .font(.system(size: 22 * scale, weight: .black, design: .rounded))
                        .foregroundColor(Color(uiColor: GameColors.gold))
                    Text("DPS")
                        .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                        .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.5))
                }

                Text("DPS = (Base + Ammo) × (1 + Skill) × Shots/s × Arrows × Mitigation × (1 + Crit × 0.75). Mitigation = max(0.2, 1 − Armor × 0.75). Bows are a Codex reference in this build; the Pick-Blade is the equipped weapon.")
                    .font(.system(size: 6 * scale, weight: .medium))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(6 * scale)
            .frame(width: 232 * scale, alignment: .topLeading)
            .frame(maxHeight: .infinity, alignment: .top)
            .zelrariaPanel(corner: 8 * scale)
        }
    }

    private var calculatedDPS: Double {
        let base = calcBase + calcAmmo
        let shotsPerSecond = 1.0 / max(0.2, calcDraw)
        let mitigation = max(0.2, 1.0 - calcArmor * (1.0 - 0.25))
        let critFactor = 1.0 + calcCrit * 0.75
        return base * shotsPerSecond * mitigation * critFactor
    }

    private func sliderRow(_ label: String, value: Binding<Double>, range: ClosedRange<Double>,
                           format: String, scale: CGFloat, percent: Bool = false) -> some View {
        HStack(spacing: 4 * scale) {
            Text(label)
                .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                .tracking(0.6 * scale)
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.55))
                .frame(width: 34 * scale, alignment: .leading)
            Slider(value: value, in: range)
                .tint(Color(uiColor: GameColors.gold))
            Text(String(format: format, percent ? value.wrappedValue * 100 : value.wrappedValue))
                .font(.system(size: 7 * scale, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.8))
                .frame(width: 32 * scale, alignment: .trailing)
        }
    }

    // MARK: Footer

    private func footer(_ scale: CGFloat) -> some View {
        HStack(spacing: 8 * scale) {
            HStack(spacing: 4 * scale) {
                Image(systemName: "hammer.fill")
                    .font(.system(size: 8 * scale, weight: .bold))
                    .foregroundColor(Color(uiColor: GameColors.gold))
                Text(state.equippedToolName)
                    .font(.system(size: 7 * scale, weight: .semibold))
                Text("·")
                    .font(.system(size: 7 * scale, weight: .bold))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.35))
                Text("DMG \(state.bridge.loadout.weaponDamage)  ·  DEF \(state.bridge.loadout.defense)  ·  CRIT \(Int(state.bridge.loadout.critChance * 100))%")
                    .font(.system(size: 7 * scale, weight: .semibold))
            }
            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.6))
            .lineLimit(1)
            .minimumScaleFactor(0.8)

            Spacer(minLength: 4 * scale)

            if controller.showsControllerUI {
                ControllerMenuHints(controller: controller, scale: scale)
                    .fixedSize()
                    .layoutPriority(1)
            }

            Button {
                showExitConfirm = true
            } label: {
                Text("RETURN TO TITLE")
                    .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundColor(Color(uiColor: GameColors.blood).opacity(0.85))
                    .padding(.horizontal, 7 * scale)
                    .padding(.vertical, 3.5 * scale)
                    .background(
                        Capsule().stroke(Color(uiColor: GameColors.blood).opacity(0.40), lineWidth: 0.8)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(height: 16 * scale)
    }

    private func sectionLabel(_ text: String, scale: CGFloat) -> some View {
        Text(text)
            .font(.system(size: 7 * scale, weight: .heavy, design: .rounded))
            .tracking(1.6 * scale)
            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
    }
}
