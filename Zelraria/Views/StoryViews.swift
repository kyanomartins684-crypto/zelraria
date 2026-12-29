//
//  StoryViews.swift
//  Zelraria
//
//  Full-screen story overlays: the opening cutscene, villager dialogue with
//  quest delivery, the level-clear summary and the final ending sequence.
//

import SwiftUI

// MARK: - Opening cutscene

struct IntroCutsceneView: View {
    @ObservedObject var state: GameStateManager
    @ObservedObject private var controller = ControllerService.shared
    @State private var index = 0

    private var slides: [(symbol: String, text: String)] { GameContent.introSlides }

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.7)
            let slide = slides[min(index, slides.count - 1)]

            ZStack {
                Color.black.ignoresSafeArea()

                RadialGradient(colors: [Color(uiColor: GameColors.gold).opacity(0.16), .clear],
                               center: UnitPoint(x: 0.5, y: 0.32),
                               startRadius: 2,
                               endRadius: 250 * scale)
                    .ignoresSafeArea()

                VStack(spacing: 9 * scale) {
                    Spacer(minLength: 0)

                    ZStack {
                        Circle()
                            .fill(Color(uiColor: GameColors.gold).opacity(0.12))
                            .frame(width: 60 * scale, height: 60 * scale)
                        Circle()
                            .stroke(Color(uiColor: GameColors.gold).opacity(0.6), lineWidth: 1.2)
                            .frame(width: 60 * scale, height: 60 * scale)
                        Image(systemName: slide.symbol)
                            .font(.system(size: 23 * scale, weight: .bold))
                            .foregroundColor(Color(uiColor: GameColors.gold))
                    }

                    Text("SHATTERING OF THE CORE")
                        .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                        .tracking(2.4 * scale)
                        .foregroundColor(Color(uiColor: GameColors.moss).opacity(0.9))

                    Text(slide.text)
                        .font(.system(size: 13 * scale, weight: .medium, design: .serif))
                        .foregroundColor(Color(uiColor: GameColors.parchment))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3 * scale)
                        .frame(maxWidth: 440 * scale)
                        .fixedSize(horizontal: false, vertical: true)
                        .id(index)
                        .transition(.opacity)

                    Spacer(minLength: 0)

                    HStack(spacing: 5 * scale) {
                        ForEach(slides.indices, id: \.self) { dot in
                            Circle()
                                .fill(dot == index ? Color(uiColor: GameColors.gold) : Color.white.opacity(0.2))
                                .frame(width: 5 * scale, height: 5 * scale)
                        }
                    }

                    HStack(spacing: 12 * scale) {
                        Button("SKIP") { state.finishIntro() }
                            .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                            .tracking(1.2 * scale)
                            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.55))
                            .buttonStyle(.plain)

                        Button { advance() } label: {
                            Text(index + 1 < slides.count ? "CONTINUE" : "BEGIN THE DESCENT")
                                .font(.system(size: 9.5 * scale, weight: .black, design: .serif))
                                .tracking(1.2 * scale)
                                .foregroundColor(Color(red: 0.055, green: 0.067, blue: 0.086))
                                .padding(.horizontal, 18 * scale)
                                .padding(.vertical, 8 * scale)
                                .background(
                                    Capsule().fill(
                                        LinearGradient(colors: [Color(uiColor: GameColors.parchment),
                                                                Color(uiColor: GameColors.gold)],
                                                       startPoint: .top, endPoint: .bottom)
                                    )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.bottom, 14 * scale)

                    if controller.showsControllerUI {
                        HStack(spacing: 8 * scale) {
                            HStack(spacing: 2.5 * scale) {
                                ControllerGlyphBadge(glyph: .a, vendor: controller.activeVendor, size: 14 * scale)
                                Text("CONTINUE")
                                    .font(.system(size: 6.8 * scale, weight: .heavy, design: .rounded))
                                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.6))
                            }
                            HStack(spacing: 2.5 * scale) {
                                ControllerGlyphBadge(glyph: .b, vendor: controller.activeVendor, size: 14 * scale)
                                Text("SKIP")
                                    .font(.system(size: 6.8 * scale, weight: .heavy, design: .rounded))
                                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.6))
                            }
                        }
                    }
                }
                .padding(.horizontal, 26)
            }
        }
        .ignoresSafeArea()
        .onChange(of: controller.lastCommand) { event in
            guard let event else { return }
            switch event.command {
            case .confirm: advance()
            case .back: state.finishIntro()
            default: break
            }
        }
    }

    private func advance() {
        if index + 1 < slides.count {
            withAnimation(.easeInOut(duration: 0.25)) { index += 1 }
        } else {
            state.finishIntro()
        }
    }
}

// MARK: - Villager dialogue

struct DialogueOverlayView: View {
    @ObservedObject var state: GameStateManager
    @ObservedObject private var controller = ControllerService.shared
    let npc: NPCID

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.68)
            let def = GameContent.npc(npc)
            let claimed = state.claimedQuests.contains(npc.rawValue)

            ZStack {
                Color.black.opacity(0.62).ignoresSafeArea()

                VStack(alignment: .leading, spacing: 6 * scale) {
                    HStack(spacing: 7 * scale) {
                        ZStack {
                            Circle().fill(Color(uiColor: def.tint).opacity(0.2))
                            Circle().stroke(Color(uiColor: def.tint), lineWidth: 1.3)
                            Image(systemName: def.symbol)
                                .font(.system(size: 12 * scale, weight: .bold))
                                .foregroundColor(Color(uiColor: def.tint))
                        }
                        .frame(width: 28 * scale, height: 28 * scale)

                        VStack(alignment: .leading, spacing: 0) {
                            Text(def.name)
                                .font(.system(size: 13 * scale, weight: .black, design: .serif))
                                .foregroundColor(Color(uiColor: GameColors.parchment))
                            Text(def.role.uppercased())
                                .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                                .tracking(1.2 * scale)
                                .foregroundColor(Color(uiColor: def.tint))
                        }

                        Spacer(minLength: 6)

                        Text(def.questTitle.uppercased())
                            .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                            .tracking(0.8 * scale)
                            .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.85))
                            .padding(.horizontal, 7 * scale)
                            .padding(.vertical, 3 * scale)
                            .background(Capsule().fill(Color.white.opacity(0.06)))
                    }

                    Text(state.dialogueText(for: npc))
                        .font(.system(size: 10.5 * scale, weight: .medium, design: .serif))
                        .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.92))
                        .lineSpacing(2.4 * scale)
                        .fixedSize(horizontal: false, vertical: true)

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
                            Spacer(minLength: 4)
                            Text("REWARD: \(def.rewardText)")
                                .font(.system(size: 6.5 * scale, weight: .semibold))
                                .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.8))
                                .lineLimit(2)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: 170 * scale, alignment: .trailing)
                        }
                        .padding(.top, 1 * scale)
                    }

                    HStack(spacing: 8 * scale) {
                        Spacer(minLength: 0)

                        if state.canTurnIn(npc) {
                            Button { state.turnIn(npc) } label: {
                                Text("DELIVER QUEST")
                                    .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                                    .tracking(0.8 * scale)
                                    .foregroundColor(Color.black.opacity(0.85))
                                    .padding(.horizontal, 12 * scale)
                                    .padding(.vertical, 6 * scale)
                                    .background(Capsule().fill(Color(uiColor: GameColors.moss)))
                            }
                            .buttonStyle(.plain)
                        }

                        Button { state.dismissOverlay() } label: {
                            Text(claimed ? "FAREWELL" : "CLOSE")
                                .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                                .tracking(0.8 * scale)
                                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.75))
                                .padding(.horizontal, 12 * scale)
                                .padding(.vertical, 6 * scale)
                                .background(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 0.9))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12 * scale)
                .frame(width: min(520 * scale, geo.size.width - 44))
                .background(
                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                        .fill(Color(red: 0.055, green: 0.063, blue: 0.094))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                        .stroke(Color(uiColor: def.tint).opacity(0.55), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.6), radius: 18)
            }
        }
        .ignoresSafeArea()
        .onChange(of: controller.lastCommand) { event in
            guard let event else { return }
            switch event.command {
            case .confirm:
                if state.canTurnIn(npc) { state.turnIn(npc) } else { state.dismissOverlay() }
            case .back:
                state.dismissOverlay()
            default:
                break
            }
        }
    }
}

// MARK: - Level clear

struct LevelCompleteView: View {
    @ObservedObject var state: GameStateManager
    @ObservedObject private var controller = ControllerService.shared
    let summary: LevelSummary

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.68)

            ZStack {
                Color.black.opacity(0.68).ignoresSafeArea()

                VStack(spacing: 6 * scale) {
                    Image(systemName: summary.firstClear ? "flag.checkered" : "arrow.triangle.2.circlepath")
                        .font(.system(size: 20 * scale, weight: .bold))
                        .foregroundColor(Color(uiColor: GameColors.gold))

                    Text(summary.firstClear ? "LEVEL CLEARED" : "EXPEDITION REPEATED")
                        .font(.system(size: 19 * scale, weight: .black, design: .serif))
                        .tracking(2.2 * scale)
                        .foregroundColor(Color(uiColor: GameColors.parchment))

                    Text("ACT \(summary.actNumeral)  ·  \(summary.levelName.uppercased())")
                        .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                        .tracking(1.4 * scale)
                        .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.85))

                    HStack(spacing: 14 * scale) {
                        stat("GOLD", "+\(summary.goldGained)")
                        stat("SLAIN", "\(summary.kills)")
                        if summary.firstClear {
                            stat("RESONANCE", "+\(summary.pointsGained)")
                            if summary.containersGained > 0 {
                                stat("HEART", "+\(summary.containersGained)")
                            }
                        }
                    }
                    .padding(.top, 2 * scale)

                    if summary.firstClear {
                        VStack(spacing: 2 * scale) {
                            if let relicID = summary.newRelicID, let relic = GameContent.relic(relicID) {
                                Text("New relic — \(relic.name): \(relic.detail)")
                                    .foregroundColor(Color(uiColor: relic.tint))
                            }
                            if summary.unlockedSecret {
                                Text("The Blueprint Grid opens. A secret expedition is now on your map.")
                                    .foregroundColor(Color(uiColor: GameColors.crystal))
                                Text("Four Architect Blueprints recovered — the First Architect is waiting.")
                                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.6))
                            }
                            if state.unlockedNPCs.count != GameContent.npcs.filter({ $0.unlockLevel == 0 || state.completedLevels.contains($0.unlockLevel - 1) }).count {
                                EmptyView()
                            }
                            if let npc = GameContent.npcs.first(where: { $0.unlockLevel == summary.levelID }) {
                                Text("\(npc.name) the \(npc.role.replacingOccurrences(of: "The ", with: "")) has settled in the Whispering Meadow.")
                                    .foregroundColor(Color(uiColor: npc.tint))
                            }
                        }
                        .font(.system(size: 7.5 * scale, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 330 * scale)
                    }

                    HStack(spacing: 8 * scale) {
                        if summary.nextLevelID != nil {
                            Button { state.nextLevel() } label: {
                                Text("NEXT DESCENT")
                                    .font(.system(size: 9 * scale, weight: .black, design: .serif))
                                    .tracking(1.2 * scale)
                                    .foregroundColor(Color(red: 0.055, green: 0.067, blue: 0.086))
                                    .padding(.horizontal, 16 * scale)
                                    .padding(.vertical, 7 * scale)
                                    .background(
                                        Capsule().fill(
                                            LinearGradient(colors: [Color(uiColor: GameColors.parchment),
                                                                    Color(uiColor: GameColors.gold)],
                                                           startPoint: .top, endPoint: .bottom)
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                        }

                        Button { state.openCamp(tab: .town) } label: {
                            Text("OPEN CAMP")
                                .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                                .tracking(1 * scale)
                                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.8))
                                .padding(.horizontal, 14 * scale)
                                .padding(.vertical, 7 * scale)
                                .background(Capsule().stroke(Color.white.opacity(0.24), lineWidth: 0.9))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4 * scale)
                }
                .padding(.horizontal, 22 * scale)
                .padding(.vertical, 14 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 13 * scale, style: .continuous)
                        .fill(Color(red: 0.055, green: 0.063, blue: 0.090))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 13 * scale, style: .continuous)
                        .stroke(Color(uiColor: GameColors.gold).opacity(0.4), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.6), radius: 20)
            }
        }
        .ignoresSafeArea()
        .onChange(of: controller.lastCommand) { event in
            guard let event else { return }
            switch event.command {
            case .confirm:
                if summary.nextLevelID != nil { state.nextLevel() } else { state.openCamp(tab: .town) }
            case .back:
                state.openCamp(tab: .town)
            default:
                break
            }
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(Color(uiColor: GameColors.gold))
            Text(label)
                .font(.system(size: 5.8, weight: .heavy, design: .rounded))
                .tracking(1.2)
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
        }
        .frame(minWidth: 52)
    }
}

// MARK: - Ending

struct EndingView: View {
    @ObservedObject var state: GameStateManager
    @ObservedObject private var controller = ControllerService.shared
    let summary: LevelSummary
    @State private var index = 0

    private var slides: [(symbol: String, text: String)] { GameContent.endingSlides }

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.68)
            let finished = index >= slides.count

            ZStack {
                Color.black.ignoresSafeArea()

                RadialGradient(colors: [Color(uiColor: GameColors.gold).opacity(0.2), .clear],
                               center: UnitPoint(x: 0.5, y: 0.35),
                               startRadius: 2,
                               endRadius: 260 * scale)
                    .ignoresSafeArea()

                VStack(spacing: 9 * scale) {
                    Spacer(minLength: 0)

                    if !finished {
                        let slide = slides[index]
                        ZStack {
                            Circle()
                                .fill(Color(uiColor: GameColors.gold).opacity(0.14))
                                .frame(width: 60 * scale, height: 60 * scale)
                            Circle()
                                .stroke(Color(uiColor: GameColors.gold).opacity(0.6), lineWidth: 1.2)
                                .frame(width: 60 * scale, height: 60 * scale)
                            Image(systemName: slide.symbol)
                                .font(.system(size: 23 * scale, weight: .bold))
                                .foregroundColor(Color(uiColor: GameColors.gold))
                        }

                        Text("THE CORE IS RE-FORGED")
                            .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                            .tracking(2.4 * scale)
                            .foregroundColor(Color(uiColor: GameColors.moss))

                        Text(slide.text)
                            .font(.system(size: 13 * scale, weight: .medium, design: .serif))
                            .foregroundColor(Color(uiColor: GameColors.parchment))
                            .multilineTextAlignment(.center)
                            .lineSpacing(3 * scale)
                            .frame(maxWidth: 450 * scale)
                            .fixedSize(horizontal: false, vertical: true)

                        Spacer(minLength: 0)

                        Button { advance() } label: {
                            Text("CONTINUE")
                                .font(.system(size: 9.5 * scale, weight: .black, design: .serif))
                                .tracking(1.2 * scale)
                                .foregroundColor(Color(red: 0.055, green: 0.067, blue: 0.086))
                                .padding(.horizontal, 18 * scale)
                                .padding(.vertical, 8 * scale)
                                .background(
                                    Capsule().fill(
                                        LinearGradient(colors: [Color(uiColor: GameColors.parchment),
                                                                Color(uiColor: GameColors.gold)],
                                                       startPoint: .top, endPoint: .bottom)
                                    )
                                )
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, 16 * scale)
                    } else {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 24 * scale, weight: .bold))
                            .foregroundColor(Color(uiColor: GameColors.gold))

                        Text("THE CORE IS RE-FORGED")
                            .font(.system(size: 21 * scale, weight: .black, design: .serif))
                            .tracking(2.4 * scale)
                            .foregroundColor(Color(uiColor: GameColors.parchment))

                        Text("Malakor is defeated. The Aether Core beats again, and light returns to Zelaria.")
                            .font(.system(size: 10 * scale, weight: .medium, design: .serif))
                            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.7))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 360 * scale)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 14 * scale) {
                            summaryStat("RENOWN", "\(state.score)")
                            summaryStat("HEARTS", "\(state.maxHearts)/20")
                            summaryStat("TROPHIES", "\(state.achievements.count)/20")
                        }

                        if summary.unlockedSecret {
                            Text("Secret expedition unlocked: Level 21 — The Blueprint Grid. The First Architect is waiting.")
                                .font(.system(size: 8 * scale, weight: .bold))
                                .foregroundColor(Color(uiColor: GameColors.crystal))
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 360 * scale)
                        }

                        HStack(spacing: 10 * scale) {
                            if summary.unlockedSecret {
                                Button { state.enterLevel(GameContent.secretLevel) } label: {
                                    Text("ENTER THE BLUEPRINT GRID")
                                        .font(.system(size: 8.5 * scale, weight: .black, design: .serif))
                                        .tracking(1 * scale)
                                        .foregroundColor(Color.black.opacity(0.85))
                                        .padding(.horizontal, 14 * scale)
                                        .padding(.vertical, 7 * scale)
                                        .background(Capsule().fill(Color(uiColor: GameColors.gold)))
                                }
                                .buttonStyle(.plain)
                            }

                            Button { state.openCamp(tab: .town) } label: {
                                Text("RETURN TO CAMP")
                                    .font(.system(size: 8.5 * scale, weight: .heavy, design: .rounded))
                                    .tracking(1 * scale)
                                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.8))
                                    .padding(.horizontal, 14 * scale)
                                    .padding(.vertical, 7 * scale)
                                    .background(Capsule().stroke(Color.white.opacity(0.24), lineWidth: 0.9))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 2 * scale)
                        Spacer(minLength: 0)
                    }
                }
                .padding(.horizontal, 26)
            }
        }
        .ignoresSafeArea()
        .onChange(of: controller.lastCommand) { event in
            guard let event else { return }
            switch event.command {
            case .confirm:
                if index < slides.count { advance() } else { state.openCamp(tab: .town) }
            case .back:
                if index >= slides.count { state.openCamp(tab: .town) }
            default:
                break
            }
        }
    }

    private func advance() {
        if index + 1 < slides.count {
            withAnimation(.easeInOut(duration: 0.25)) { index += 1 }
        } else {
            withAnimation(.easeInOut(duration: 0.25)) { index = slides.count }
        }
    }

    private func summaryStat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(Color(uiColor: GameColors.gold))
            Text(label)
                .font(.system(size: 5.8, weight: .heavy, design: .rounded))
                .tracking(1.2)
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
        }
        .frame(minWidth: 52)
    }
}
