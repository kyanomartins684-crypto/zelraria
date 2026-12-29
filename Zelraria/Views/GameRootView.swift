//
//  GameRootView.swift
//  Zelraria
//
//  Root navigation: title screen, SpriteView, HUD, virtual controls, the
//  tabbed forge/camp menu, the death overlay and the story overlays (cutscene,
//  villager dialogue, level clear, ending). Non-interactive HUD layers disable
//  hit testing so touches reach the joystick, action buttons and villagers.
//

import SwiftUI
import SpriteKit

struct GameRootView: View {
    @StateObject private var state = GameStateManager()
    @ObservedObject private var controller = ControllerService.shared
    @State private var scene: ZelrariaScene?
    @State private var showHowTo = false
    @State private var showSettings = false
    @State private var showFirstRunHint = !UserDefaults.standard.bool(forKey: "zelraria.hintDismissed")

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            #if targetEnvironment(macCatalyst)
            KeyboardCaptureView(input: state.input)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            #endif

            if let scene, state.phase != .title {
                SpriteView(
                    scene: scene,
                    isPaused: state.phase != .playing || state.isMenuOpen || state.overlay != nil || showHowTo || showSettings || state.isPaused,
                    preferredFramesPerSecond: 60,
                    options: [.ignoresSiblingOrder],
                    debugOptions: []
                )
                .ignoresSafeArea()

                HUDView(state: state, bridge: state.bridge)

                if state.phase == .playing && !state.isMenuOpen && state.overlay == nil && !showHowTo && !showSettings {
                    if controller.showsControllerUI {
                        ControllerGameplayHUD(controller: controller)
                            .zIndex(1)
                    } else {
                        VirtualControlsView(state: state, input: state.input)
                    }

                    #if targetEnvironment(macCatalyst)
                    MacControlsHint()
                    #endif
                }

            }

            if state.phase == .playing, scene != nil, !state.isMenuOpen, state.overlay == nil, !showHowTo, !showSettings {
                Button(action: { state.togglePause() }) {
                    Image(systemName: state.isPaused ? "play.fill" : "pause.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(uiColor: GameColors.parchment))
                        .padding(8)
                        .background(Circle().fill(Color.black.opacity(0.6)))
                }
                .padding(10)
                .zIndex(5)
            }

            if state.isMenuOpen {
                CraftingMenuView(
                    state: state,
                    onClose: { state.setMenu(open: false) },
                    onExitToTitle: abandonExpedition,
                    onShowHelp: { showHowTo = true },
                    isHelpOpen: showHowTo,
                    onShowSettings: { showSettings = true },
                    isSettingsOpen: showSettings
                )
                .transition(.opacity)
                .zIndex(2)
            }

            if state.phase == .dead {
                DeathOverlay(
                    state: state,
                    onRetry: retryExpedition,
                    onAbandon: abandonExpedition
                )
                .transition(.opacity)
                .zIndex(3)
            }

            if state.phase == .title {
                TitleScreen(state: state,
                            onShowHelp: { showHowTo = true },
                            isHelpOpen: showHowTo,
                            onShowSettings: { showSettings = true },
                            isSettingsOpen: showSettings)
                    .transition(.opacity)
                    .zIndex(4)
            }

            overlayView
                .zIndex(6)

            if showSettings {
                SettingsView(state: state, onClose: { showSettings = false })
                    .transition(.opacity)
                    .zIndex(8)
            }

            if showHowTo {
                HowToPlayView(onClose: { showHowTo = false })
                    .transition(.opacity)
                    .zIndex(7)
            }

            if state.phase != .title, scene == nil {
                SceneLoadErrorView(onReturnToTitle: abandonExpedition)
            }

            if showFirstRunHint, state.phase == .title {
                FirstRunHint(onClose: {
                    showFirstRunHint = false
                    UserDefaults.standard.set(true, forKey: "zelraria.hintDismissed")
                })
            }
        }
        .background(Color.black)
        .animation(.easeInOut(duration: 0.25), value: state.phase)
        .animation(.easeInOut(duration: 0.18), value: state.isMenuOpen)
        .onChange(of: state.isMenuOpen) { open in
            if open {
                state.input.reset()
            }
            _ = controller.consumeHotbarStep()
        }
        .onChange(of: controller.lastCommand) { event in
            handleControllerCommand(event)
        }
        .onReceive(NotificationCenter.default.publisher(for: .zelrariaToggleHelp)) { _ in
            showHowTo.toggle()
        }
        .onChange(of: state.sceneToken) { _ in
            if state.phase == .playing {
                buildScene()
            }
        }
        .onChange(of: state.phase) { newPhase in
            if newPhase == .title {
                scene = nil
            }
        }
        .statusBarHidden(true)
        .preferredColorScheme(.dark)
        .onAppear {
            if CaptureDirector.shared.parseArguments() {
                CaptureDirector.shared.start(state: state)
                if let overlay = CaptureDirector.shared.uiOverlay {
                    openCaptureOverlay(overlay)
                }
            }
        }
    }

    /// Opens the UI overlay asked for by a "-zelShot ui-*" capture.
    private func openCaptureOverlay(_ name: String) {
        // Non-title UI captures need a live scene behind the overlay.
        // Build it now if the scene has not been created yet.
        if name != "title", scene == nil {
            buildScene()
        }
        switch name {
        case "guide": showHowTo = true
        case "settings": showSettings = true
        case "satchel-forge": state.openCamp(tab: .forge)
        case "satchel-town": state.openCamp(tab: .town)
        case "satchel-skills": state.openCamp(tab: .skills)
        case "satchel-codex": state.openCamp(tab: .codex)
        case "death":
            state.handlePlayerDeath()
        default: break
        }
    }

    // MARK: Controller

    private func handleControllerCommand(_ event: ControllerCommandEvent?) {
        guard let event else { return }
        if showSettings {
            switch event.command {
            case .pause, .back, .confirm:
                showSettings = false
            default:
                break
            }
            return
        }
        if showHowTo {
            switch event.command {
            case .pause, .back, .confirm:
                showHowTo = false
            default:
                break
            }
            return
        }
        switch event.command {
        case .pause:
            guard state.phase == .playing else { return }
            if state.isMenuOpen {
                state.setMenu(open: false)
            } else if state.overlay == nil {
                state.toggleMenu()
            } else if case .dialogue = state.overlay {
                state.dismissOverlay()
            }
        case .back:
            if state.isMenuOpen {
                state.setMenu(open: false)
            } else if state.phase == .playing, case .dialogue = state.overlay {
                state.dismissOverlay()
            }
        case .tabLeft, .tabRight:
            guard state.phase == .playing, !state.isMenuOpen, state.overlay == nil else { return }
            state.cycleHotbar(by: event.command == .tabLeft ? -1 : 1)
            _ = controller.consumeHotbarStep()
        default:
            break
        }
    }

    // MARK: Overlays

    @ViewBuilder
    private var overlayView: some View {
        if let overlay = state.overlay {
            switch overlay {
            case .intro:
                IntroCutsceneView(state: state)
            case .dialogue(let npc):
                DialogueOverlayView(state: state, npc: npc)
            case .levelComplete(let summary):
                LevelCompleteView(state: state, summary: summary)
            case .ending(let summary):
                EndingView(state: state, summary: summary)
            }
        }
    }

    // MARK: Scene lifecycle

    private func buildScene() {
        PlayerEntity.applyLook(state.look)
        let reference = CGSize(width: 667, height: 375)
        let built = ZelrariaScene(size: reference,
                                  state: state,
                                  seed: state.runSeed,
                                  levelID: state.currentLevelID,
                                  npcs: state.unlockedNPCs)
        if CaptureDirector.shared.isActive {
            built.captureMode = true
            built.captureScenario = CaptureDirector.shared.scenario
        }
        scene = built
    }

    private func retryExpedition() {
        state.respawn()
        if let scene {
            scene.respawnPlayer()
        } else if state.phase == .playing {
            buildScene()
        }
    }

    private func abandonExpedition() {
        scene = nil
        state.returnToTitle()
    }
}

#if targetEnvironment(macCatalyst)

// MARK: - Mac keyboard hint

private struct MacControlsHint: View {
    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.85)
            Text("A / D  MOVE   ·   SPACE  JUMP   ·   J  STRIKE   ·   K  MINE   ·   R  RELIC   ·   Q / E  ITEM   ·   H  HELP   ·   ESC  MENU")
                .font(.system(size: 6.4 * scale, weight: .heavy, design: .rounded))
                .tracking(0.6 * scale)
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: geo.size.width * 0.56)
                .padding(.horizontal, 9 * scale)
                .padding(.vertical, 3.5 * scale)
                .background(Capsule().fill(Color.black.opacity(0.42)))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 52 * scale)
        }
        .allowsHitTesting(false)
    }
}

#endif

// MARK: - Title

private struct TitleScreen: View {
    @ObservedObject var state: GameStateManager
    @ObservedObject private var controller = ControllerService.shared
    let onShowHelp: () -> Void
    let isHelpOpen: Bool
    let onShowSettings: () -> Void
    let isSettingsOpen: Bool
    @State private var showNewGameConfirm = false
    @State private var focus: Int = 0
    @State private var newGameArmed = false

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.70)

            ZStack {
                TitleBackdrop()

                HStack(alignment: .center, spacing: 14 * scale) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("A KNIGHT-MINER'S DESCENT")
                            .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                            .tracking(3.2 * scale)
                            .foregroundColor(Color(uiColor: GameColors.moss).opacity(0.9))

                        Text("ZELRARIA")
                            .font(.system(size: 46 * scale, weight: .black, design: .serif))
                            .tracking(2.5 * scale)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color(uiColor: GameColors.parchment),
                                             Color(uiColor: GameColors.gold)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: Color(uiColor: GameColors.gold).opacity(0.30), radius: 10 * scale)
                            .padding(.top, -4 * scale)

                        HStack(spacing: 5 * scale) {
                            Rectangle()
                                .fill(Color(uiColor: GameColors.gold).opacity(0.45))
                                .frame(width: 46 * scale, height: 1)
                            Circle()
                                .fill(Color(uiColor: GameColors.gold))
                                .frame(width: 4 * scale, height: 4 * scale)
                            Rectangle()
                                .fill(Color(uiColor: GameColors.gold).opacity(0.45))
                                .frame(width: 46 * scale, height: 1)
                        }
                        .padding(.vertical, 6 * scale)

                        Text("The Aether Core is shattered. Malakor's Void spills across the land, and five villagers look to you. Descend through four Acts, re-forge your Pick-Blade on the waygate road, and break the guardians of the deep.")
                            .font(.system(size: 9 * scale, weight: .medium, design: .serif))
                            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.72))
                            .lineSpacing(2 * scale)
                            .frame(width: 330 * scale, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 8 * scale) {
                            Button(action: {
                                focus = 0
                                newGameArmed = false
                                state.beginFromTitle()
                            }) {
                                HStack(spacing: 6 * scale) {
                                    Image(systemName: state.hasProgress ? "arrow.forward.circle.fill" : "flame.fill")
                                        .font(.system(size: 10 * scale, weight: .bold))
                                    Text(primaryLabel)
                                        .font(.system(size: 10 * scale, weight: .black, design: .serif))
                                        .tracking(1.2 * scale)
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 8 * scale, weight: .black))
                                }
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundColor(Color(red: 0.055, green: 0.067, blue: 0.086))
                                .padding(.horizontal, 18 * scale)
                                .padding(.vertical, 9 * scale)
                                .background(
                                    Capsule().fill(
                                        LinearGradient(
                                            colors: [Color(uiColor: GameColors.parchment),
                                                     Color(uiColor: GameColors.gold)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                )
                                .overlay(
                                    Capsule().stroke(Color.white.opacity(focus == 0 && controller.showsControllerUI ? 0.85 : 0),
                                                    lineWidth: 1.6)
                                        .padding(-2.5 * scale)
                                )
                                .shadow(color: Color(uiColor: GameColors.gold).opacity(focus == 0 ? 0.50 : 0.35),
                                        radius: 9 * scale, y: 3 * scale)
                            }
                            .buttonStyle(.plain)

                            if state.hasProgress {
                                Button {
                                    focus = 1
                                    newGameArmed = false
                                    showNewGameConfirm = true
                                } label: {
                                    Text(newGameArmed ? "CONFIRM NEW GAME?" : "NEW GAME")
                                        .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                                        .tracking(1 * scale)
                                        .fixedSize(horizontal: true, vertical: false)
                                        .foregroundColor(newGameArmed
                                                         ? Color(uiColor: GameColors.blood)
                                                         : Color(uiColor: GameColors.parchment).opacity(0.65))
                                        .padding(.horizontal, 10 * scale)
                                        .padding(.vertical, 8 * scale)
                                        .background(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 0.9))
                                        .overlay(
                                            Capsule().stroke(Color(uiColor: GameColors.gold).opacity(focus == 1 && controller.showsControllerUI ? 0.9 : 0),
                                                            lineWidth: 1.4)
                                                .padding(-2 * scale)
                                        )
                                }
                                .buttonStyle(.plain)
                            }

                        }
                        .padding(.top, 12 * scale)

                        HStack(spacing: 8 * scale) {
                            Button {
                                focus = 2
                                newGameArmed = false
                                onShowHelp()
                            } label: {
                                HStack(spacing: 5 * scale) {
                                    Image(systemName: "questionmark.circle.fill")
                                        .font(.system(size: 8.5 * scale, weight: .bold))
                                    Text("HOW TO PLAY")
                                        .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                                        .tracking(1 * scale)
                                }
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundColor(Color(uiColor: GameColors.gold))
                                .padding(.horizontal, 11 * scale)
                                .padding(.vertical, 7 * scale)
                                .background(Capsule().stroke(Color(uiColor: GameColors.gold).opacity(0.45), lineWidth: 0.9))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 7 * scale)

                        Text(footerLine)
                            .font(.system(size: 7 * scale, weight: .bold, design: .rounded))
                            .tracking(1 * scale)
                            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
                            .padding(.top, 9 * scale)

                        if controller.showsControllerUI {
                            HStack(spacing: 6 * scale) {
                                ControllerGlyphBadge(glyph: .a, vendor: controller.activeVendor, size: 14 * scale)
                                Text(focus == 1 ? (newGameArmed ? "CONFIRM NEW GAME" : "NEW GAME") : "START")
                                    .font(.system(size: 6.8 * scale, weight: .heavy, design: .rounded))
                                    .tracking(0.8 * scale)
                                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.7))
                                if state.hasProgress {
                                    HStack(spacing: 2 * scale) {
                                        ControllerGlyphBadge(glyph: .leftBumper, vendor: controller.activeVendor, size: 13 * scale)
                                        ControllerGlyphBadge(glyph: .rightBumper, vendor: controller.activeVendor, size: 13 * scale)
                                    }
                                    Text("SWITCH")
                                        .font(.system(size: 6.8 * scale, weight: .heavy, design: .rounded))
                                        .tracking(0.8 * scale)
                                        .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.55))
                                }
                            }
                            .padding(.top, 7 * scale)
                        }
                    }

                    Spacer(minLength: 4 * scale)

                    legendCard(scale)
                }
                .padding(.horizontal, max(18, geo.safeAreaInsets.leading + 16))
                .padding(.trailing, max(18, geo.safeAreaInsets.trailing + 16))
                .padding(.vertical, 12 * scale)

                VStack {
                    HStack {
                        Spacer()
                        Button(action: onShowSettings) {
                            HStack(spacing: 4 * scale) {
                                Image(systemName: "gearshape.fill")
                                    .font(.system(size: 8 * scale, weight: .bold))
                                Text("SETTINGS")
                                    .font(.system(size: 7.2 * scale, weight: .heavy, design: .rounded))
                                    .tracking(0.8 * scale)
                            }
                            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.75))
                            .padding(.horizontal, 10 * scale)
                            .padding(.vertical, 5 * scale)
                            .background(Capsule().fill(Color.black.opacity(0.35)))
                            .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, topBarInset(geo) + 8 * scale)
                        .padding(.trailing, max(14, geo.safeAreaInsets.trailing + 12))
                    }
                    Spacer()
                }
            }
        }
        .ignoresSafeArea()
        .alert("Begin a new game?", isPresented: $showNewGameConfirm) {
            Button("Keep my save", role: .cancel) { newGameArmed = false }
            Button("Begin anew", role: .destructive) {
                newGameArmed = false
                state.startNewGame()
            }
        } message: {
            Text("Your expeditions, skills, relics and satchel will be reset.")
        }
        .onChange(of: controller.lastCommand) { event in
            handleController(event)
        }
    }

    private func handleController(_ event: ControllerCommandEvent?) {
        guard let event, !showNewGameConfirm, !isHelpOpen, !isSettingsOpen else { return }
        switch event.command {
        case .confirm:
            if focus == 1, state.hasProgress {
                if newGameArmed {
                    newGameArmed = false
                    state.startNewGame()
                } else {
                    newGameArmed = true
                    Haptics.tap()
                }
            } else {
                newGameArmed = false
                state.beginFromTitle()
            }
        case .left, .right, .up, .down, .tabLeft, .tabRight:
            guard state.hasProgress else { return }
            focus = focus == 0 ? 1 : 0
            newGameArmed = false
            Haptics.tap()
        case .back:
            focus = 0
            newGameArmed = false
        default:
            break
        }
    }

    /// On a Mac window the top edge includes the title bar, which the title
    /// screen draws under; keep the settings button below it.
    private func topBarInset(_ geo: GeometryProxy) -> CGFloat {
        #if targetEnvironment(macCatalyst)
        return 30 + max(0, geo.safeAreaInsets.top)
        #else
        return max(0, geo.safeAreaInsets.top)
        #endif
    }

    private var primaryLabel: String {
        if state.hasProgress {
            return "CONTINUE — ACT \(state.currentLevel.act.numeral) · LV \(state.currentLevelID)"
        }
        return "BEGIN THE DESCENT"
    }

    private var footerLine: String {
        if state.hasProgress {
            return "\(state.completedLevels.count)/21 EXPEDITIONS   ·   \(state.achievements.count)/20 TROPHIES   ·   \(state.maxHearts)/20 HEARTS   ·   \(state.playtimeLabel) PLAYED   ·   \(state.difficulty.label)"
        }
        return "20 EXPEDITIONS   ·   4 ACTS   ·   5 BOSSES   ·   1 VOID SOVEREIGN   ·   \(state.difficulty.label)"
    }

    private func legendCard(_ scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 5 * scale) {
            Text("HOW TO DELVE")
                .font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded))
                .tracking(1.8 * scale)
                .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.85))

            #if targetEnvironment(macCatalyst)
            legendRow(icon: "keyboard", title: "A / D", detail: "Move left and right", scale: scale)
            legendRow(icon: "space", title: "Space", detail: "Jump — hold for a higher arc", scale: scale)
            legendRow(icon: "bolt.fill", title: "J", detail: "Strike — hold to Spin-Mine", scale: scale)
            legendRow(icon: "hammer.fill", title: "K", detail: "Mine · R relic · Shift dash", scale: scale)
            legendRow(icon: "backpack.fill", title: "Q / E · Esc · H", detail: "Hotbar · Satchel · This guide", scale: scale)
            #else
            legendRow(icon: "circle.circle.fill", title: "Joystick", detail: "Move in four directions", scale: scale)
            legendRow(icon: "bolt.fill", title: "Strike", detail: "Swing your Pick-Blade", scale: scale)
            legendRow(icon: "hammer.fill", title: "Mine", detail: "Break the tile you face", scale: scale)
            legendRow(icon: "backpack.fill", title: "Satchel", detail: "Forge, Town, Skills, Codex", scale: scale)
            #endif

            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(height: 0.7)
                .padding(.vertical, 1 * scale)

            Text("Each level has a sealed waygate. Break its guardian, step through, and the road east opens. Villagers in the Whispering Meadow trade quests for Heart Containers and Resonance Points. Press HOW TO PLAY for the full field guide.")
                .font(.system(size: 6.8 * scale, weight: .medium, design: .serif))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(9 * scale)
        .frame(width: 208 * scale, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 11 * scale, style: .continuous)
                .fill(Color.black.opacity(0.38))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11 * scale, style: .continuous)
                .stroke(Color(uiColor: GameColors.gold).opacity(0.22), lineWidth: 0.8)
        )
    }

    private func legendRow(icon: String, title: String, detail: String, scale: CGFloat) -> some View {
        HStack(spacing: 6 * scale) {
            Image(systemName: icon)
                .font(.system(size: 8 * scale, weight: .bold))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.8))
                .frame(width: 13 * scale)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: 7.8 * scale, weight: .bold, design: .serif))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.85))
                Text(detail)
                    .font(.system(size: 6.2 * scale, weight: .medium))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.42))
            }
            Spacer(minLength: 0)
        }
    }
}

private struct TitleBackdrop: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.055, green: 0.086, blue: 0.071),
                        Color(red: 0.031, green: 0.043, blue: 0.063),
                        Color(red: 0.024, green: 0.024, blue: 0.043)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [Color(uiColor: GameColors.gold).opacity(0.15), .clear],
                    center: UnitPoint(x: 0.30, y: 0.48),
                    startRadius: 6,
                    endRadius: max(60, geo.size.width * 0.55)
                )

                Canvas { context, size in
                    var path = Path()
                    let courses: CGFloat = 9
                    let rowHeight = size.height / courses
                    var row = 0
                    while CGFloat(row) <= courses {
                        let y = CGFloat(row) * rowHeight
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))

                        let shift = row % 2 == 0 ? CGFloat(0) : size.width / 14
                        var x = shift
                        while x < size.width {
                            path.move(to: CGPoint(x: x, y: y))
                            path.addLine(to: CGPoint(x: x, y: y + rowHeight))
                            x += size.width / 7
                        }
                        row += 1
                    }
                    context.stroke(path, with: .color(.white.opacity(0.032)), lineWidth: 1)
                }

                RadialGradient(
                    colors: [.clear, Color.black.opacity(0.58)],
                    center: .center,
                    startRadius: max(40, geo.size.height * 0.18),
                    endRadius: max(120, geo.size.width * 0.72)
                )
            }
            .ignoresSafeArea()
        }
    }
}

// MARK: - Death

private struct DeathOverlay: View {
    @ObservedObject var state: GameStateManager
    @ObservedObject private var controller = ControllerService.shared
    let onRetry: () -> Void
    let onAbandon: () -> Void

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.70)

            ZStack {
                Color.black.opacity(0.72)
                    .ignoresSafeArea()

                VStack(spacing: 7 * scale) {
                    Image(systemName: "heart.slash.fill")
                        .font(.system(size: 24 * scale, weight: .regular))
                        .foregroundColor(Color(uiColor: GameColors.blood))

                    Text("THE DEEP CLAIMS YOU")
                        .font(.system(size: 21 * scale, weight: .black, design: .serif))
                        .tracking(2.4 * scale)
                        .foregroundColor(Color(uiColor: GameColors.parchment))

                    Text("Your lantern gutters out beneath \(state.lastRunSummary?.levelName ?? "Zelaria"). The Corruption keeps what it takes, but the villagers keep your satchel.")
                        .font(.system(size: 8 * scale, weight: .medium, design: .serif))
                        .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.55))
                        .multilineTextAlignment(.center)
                        .frame(width: 320 * scale)

                    if let summary = state.lastRunSummary {
                        HStack(spacing: 14 * scale) {
                            summaryStat("RENOWN", value: "\(summary.score)", scale: scale)
                            summaryStat("DEPTH", value: "\(summary.depth) m", scale: scale)
                            summaryStat("SLAIN", value: "\(summary.kills)", scale: scale)
                        }
                        .padding(.top, 2 * scale)
                    }

                    HStack(spacing: 8 * scale) {
                        Button(action: onRetry) {
                            Text("RISE AGAIN")
                                .font(.system(size: 9 * scale, weight: .black, design: .serif))
                                .tracking(1.2 * scale)
                                .foregroundColor(Color(red: 0.055, green: 0.067, blue: 0.086))
                                .padding(.horizontal, 16 * scale)
                                .padding(.vertical, 7 * scale)
                                .background(
                                    Capsule().fill(
                                        LinearGradient(colors: [Color(uiColor: GameColors.parchment),
                                                                Color(uiColor: GameColors.gold)],
                                                       startPoint: .top,
                                                       endPoint: .bottom)
                                    )
                                )
                        }
                        .buttonStyle(.plain)

                        Button(action: onAbandon) {
                            Text("RETURN TO TITLE")
                                .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                                .tracking(1 * scale)
                                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.7))
                                .padding(.horizontal, 14 * scale)
                                .padding(.vertical, 7 * scale)
                                .background(
                                    Capsule().stroke(Color.white.opacity(0.22), lineWidth: 0.9)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4 * scale)
                }
                .padding(.horizontal, 22 * scale)
                .padding(.vertical, 16 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 13 * scale, style: .continuous)
                        .fill(Color(red: 0.055, green: 0.063, blue: 0.090))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 13 * scale, style: .continuous)
                        .stroke(Color(uiColor: GameColors.blood).opacity(0.35), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.6), radius: 20)
            }
        }
        .onChange(of: controller.lastCommand) { event in
            guard let event else { return }
            switch event.command {
            case .confirm: onRetry()
            case .back: onAbandon()
            default: break
            }
        }
    }

    private func summaryStat(_ label: String, value: String, scale: CGFloat) -> some View {
        VStack(spacing: 1 * scale) {
            Text(value)
                .font(.system(size: 13 * scale, weight: .black, design: .rounded))
                .foregroundColor(Color(uiColor: GameColors.gold))
            Text(label)
                .font(.system(size: 5.8 * scale, weight: .heavy, design: .rounded))
                .tracking(1.2 * scale)
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.45))
        }
        .frame(minWidth: 52 * scale)
    }
}

// MARK: - How to play

extension Notification.Name {
    /// Posted on Mac when the H key asks for the how-to-play guide.
    static let zelrariaToggleHelp = Notification.Name("zelraria.toggleHelp")
}

/// Full-screen field guide. Reached from the title screen, the satchel menu and
/// the H key on Mac. The game pauses while it is open.
struct HowToPlayView: View {
    let onClose: () -> Void

    private var controlsIcon: String {
        #if targetEnvironment(macCatalyst)
        return "keyboard"
        #else
        return "hand.tap.fill"
        #endif
    }

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.62)
            let panelWidth = min(geo.size.width - 20 * scale, 540 * scale)

            ZStack {
                Color.black.opacity(0.84)
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 5 * scale) {
                    header(scale)

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 6 * scale) {
                            goalSection(scale)
                            controlsSection(scale)
                            combatSection(scale)
                            hudSection(scale)
                            tipsSection(scale)
                        }
                        .padding(.bottom, 2 * scale)
                    }
                }
                .padding(11 * scale)
                .frame(width: panelWidth, alignment: .topLeading)
                .frame(maxHeight: geo.size.height - 16 * scale, alignment: .top)
                .background(
                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                        .fill(Color(red: 0.063, green: 0.078, blue: 0.110))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                        .stroke(Color(uiColor: GameColors.gold).opacity(0.30), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.6), radius: 18)
            }
        }
    }

    // MARK: Header

    private func header(_ scale: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 7 * scale) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: 13 * scale, weight: .bold))
                .foregroundColor(Color(uiColor: GameColors.gold))
            VStack(alignment: .leading, spacing: 0) {
                Text("HOW TO PLAY")
                    .font(.system(size: 15 * scale, weight: .black, design: .serif))
                    .tracking(2.4 * scale)
                    .foregroundColor(Color(uiColor: GameColors.gold))
                Text("A knight-miner's field guide to Zelaria")
                    .font(.system(size: 7.2 * scale, weight: .medium, design: .serif))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.55))
            }
            Spacer(minLength: 0)
            Button(action: onClose) {
                HStack(spacing: 3 * scale) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8 * scale, weight: .black))
                    Text("CLOSE")
                        .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.6)
                }
                .foregroundColor(Color.black.opacity(0.85))
                .padding(.horizontal, 10 * scale)
                .padding(.vertical, 5 * scale)
                .background(Capsule().fill(Color(uiColor: GameColors.gold)))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Sections

    private func goalSection(_ scale: CGFloat) -> some View {
        section("flag.checkered", "THE GOAL", scale: scale) {
            point("Descend through four Acts. Every level has a sealed waygate. Defeat its guardian, then step into the waygate to open the road east.", scale: scale)
            point("Beat the five guardians, then face Malakor, the Void Sovereign, and restore the Aether Core.", scale: scale)
            point("Talk to the five villagers in the Whispering Meadow. Their quests reward Heart Containers and Resonance Points.", scale: scale)
        }
    }

    private func controlsSection(_ scale: CGFloat) -> some View {
        section(controlsIcon, "CONTROLS", scale: scale) {
            #if targetEnvironment(macCatalyst)
            controlRow(["A", "D"], "Move left and right. The arrow keys work too.", scale: scale)
            controlRow(["Space"], "Jump. Hold it for a higher jump.", scale: scale)
            controlRow(["J"], "Strike. Hold it to charge the Spin-Mine.", scale: scale)
            controlRow(["K"], "Mine the block you face.", scale: scale)
            controlRow(["Shift"], "Dash. Needs the Grapple Vine and costs Aether.", scale: scale)
            controlRow(["R"], "Use the next relic you own.", scale: scale)
            controlRow(["Q", "E"], "Choose a hotbar item.", scale: scale)
            controlRow(["Esc"], "Open or close the satchel. It also pauses the game.", scale: scale)
            controlRow(["H"], "Open or close this guide.", scale: scale)
            controlRow(["Mouse"], "Click buttons, hotbar slots and villagers. Click a potion slot to drink it.", scale: scale)
            #else
            controlRow(["Joystick"], "Move left and right.", scale: scale)
            controlRow(["JUMP"], "Jump. Hold it for a higher jump.", scale: scale)
            controlRow(["STRIKE"], "Strike. Hold it to charge the Spin-Mine.", scale: scale)
            controlRow(["MINE"], "Mine the block you face.", scale: scale)
            controlRow(["DASH"], "Dash. Needs the Grapple Vine and costs Aether.", scale: scale)
            controlRow(["Hotbar"], "Tap a slot to choose an item. Tap a potion slot to drink it.", scale: scale)
            controlRow(["Backpack"], "Open or close the satchel. It also pauses the game.", scale: scale)
            #endif
        }
    }

    private func combatSection(_ scale: CGFloat) -> some View {
        section("bolt.fill", "FIGHT AND MINE", scale: scale) {
            point("Strike hits the enemies in front of you. Press again in rhythm to chain a combo.", scale: scale)
            point("Hold Strike to charge the Spin-Mine. It breaks a 3 × 3 patch of blocks in front of you and hits every enemy around you.", scale: scale)
            point("Strike, Mine and the Spin-Mine spend stamina (STA). It refills on its own while you wait.", scale: scale)
            point("Mining breaks blocks and drops ore, gems, timber and potions. Mining and hits also earn Aether (AET).", scale: scale)
            point("Dash makes you briefly invulnerable and spends Aether.", scale: scale)
        }
    }

    private func hudSection(_ scale: CGFloat) -> some View {
        section("backpack.fill", "HUD AND SATCHEL", scale: scale) {
            point("Hearts show your health. STA is stamina and AET is Aether. The line under the bars shows your depth and Act.", scale: scale)
            point("FORGE: craft and upgrade gear from what you mine.", scale: scale)
            point("TOWN: talk to villagers, hand in quests and travel to levels you have opened.", scale: scale)
            point("SKILLS: spend Resonance Points on the three skill branches.", scale: scale)
            point("CODEX: view trophies, relics and the bow damage table.", scale: scale)
        }
    }

    private func tipsSection(_ scale: CGFloat) -> some View {
        section("lightbulb.fill", "TIPS", scale: scale) {
            point("Clear Level 2 to earn the Grapple Vine and unlock DASH.", scale: scale)
            point("The Gale Dash skill in SKILLS unlocks DASH even before you own the Grapple Vine.", scale: scale)
            point("The satchel pauses the game, so open it when you need to think.", scale: scale)
            point("If you fall, you keep your satchel and your trophies. RISE AGAIN restarts the level.", scale: scale)
            point("Open SETTINGS from the title screen or the satchel to change volumes, the on-screen buttons and controller buttons.", scale: scale)
        }
    }

    // MARK: Building blocks

    private func section<Content: View>(_ icon: String, _ title: String, scale: CGFloat,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4 * scale) {
            HStack(spacing: 5 * scale) {
                Image(systemName: icon)
                    .font(.system(size: 8 * scale, weight: .bold))
                    .foregroundColor(Color(uiColor: GameColors.gold))
                    .frame(width: 12 * scale)
                Text(title)
                    .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                    .tracking(1.4 * scale)
                    .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.9))
            }
            content()
        }
        .padding(7 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8 * scale, style: .continuous)
                .fill(Color.white.opacity(0.035))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8 * scale, style: .continuous)
                .stroke(Color(uiColor: GameColors.gold).opacity(0.16), lineWidth: 0.8)
        )
    }

    private func point(_ text: String, scale: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 5 * scale) {
            Circle()
                .fill(Color(uiColor: GameColors.gold).opacity(0.8))
                .frame(width: 3 * scale, height: 3 * scale)
                .padding(.top, 3.6 * scale)
            Text(text)
                .font(.system(size: 8 * scale, weight: .medium, design: .serif))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.86))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func controlRow(_ keys: [String], _ detail: String, scale: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 6 * scale) {
            HStack(spacing: 3 * scale) {
                ForEach(keys, id: \.self) { key in
                    Text(key)
                        .font(.system(size: 7.2 * scale, weight: .heavy, design: .rounded))
                        .foregroundColor(Color(uiColor: GameColors.parchment))
                        .lineLimit(1)
                        .padding(.horizontal, 5 * scale)
                        .padding(.vertical, 2 * scale)
                        .background(
                            RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
                                .fill(Color.white.opacity(0.09))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
                                .stroke(Color.white.opacity(0.24), lineWidth: 0.7)
                        )
                }
            }
            .frame(width: 112 * scale, alignment: .leading)
            Text(detail)
                .font(.system(size: 8 * scale, weight: .medium, design: .serif))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.86))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Scene load error

struct SceneLoadErrorView: View {
    let onReturnToTitle: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.85)
                .ignoresSafeArea()

            VStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(Color(uiColor: GameColors.blood))

                Text("Game scene failed to load")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Color(uiColor: GameColors.parchment))

                Text("The world could not be created. Return to the title screen to retry.")
                    .font(.system(size: 12))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.7))

                Button(action: onReturnToTitle) {
                    Text("Return to title")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color.black)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(
                            Capsule().fill(Color(uiColor: GameColors.gold))
                        )
                }
            }
            .padding(24)
        }
    }
}

// MARK: - First run hint

struct FirstRunHint: View {
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text("Controls: joystick to move, J to strike, K to mine, Q/E for items, H for help.")
                .font(.system(size: 12))
                .foregroundColor(Color(uiColor: GameColors.parchment))
                .multilineTextAlignment(.center)

            Button(action: onClose) {
                Text("Got it")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Color(uiColor: GameColors.gold))
            }
        }
        .padding()
        .background(Capsule().fill(Color.black.opacity(0.7)))
    }
}
