//
//  VirtualControlsView.swift
//  Zelraria
//
//  A floating joystick plus four action buttons, sized for a 4.7" landscape
//  screen and scaled up on a Mac window. Each button reads its action from
//  ControlSettings, so the settings screen can re-bind them. Input is written
//  into the shared InputState, never into SwiftUI observable state, to keep the
//  60 Hz loop light.
//

import SwiftUI

struct VirtualControlsView: View {
    @ObservedObject var state: GameStateManager
    let input: InputState
    @ObservedObject private var controls = ControlSettings.shared

    @State private var knob: CGSize = .zero
    @State private var held: TouchSlot?

    var body: some View {
        GeometryReader { geo in
            // Grows with a Mac window, capped on a phone.
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.74)
            let base = 100 * scale
            let leftInset = max(10, geo.safeAreaInsets.leading + 10)
            let bottomInset = max(10, geo.safeAreaInsets.bottom + 10)
            let rightInset = max(10, geo.safeAreaInsets.trailing + 10)

            ZStack {
                joystick(base: base, scale: scale)
                    .position(x: leftInset + base / 2,
                              y: geo.size.height - bottomInset - base / 2)

                if showsDashSlot {
                    slotButton(slot: .dash, diameter: 48 * scale, scale: scale)
                        .position(x: geo.size.width - rightInset - 48 * scale,
                                  y: geo.size.height - bottomInset - 132 * scale)
                }

                slotButton(slot: .jump, diameter: 52 * scale, scale: scale)
                    .position(x: geo.size.width - rightInset - 52 * scale,
                              y: geo.size.height - bottomInset - 96 * scale)

                slotButton(slot: .mine, diameter: 60 * scale, scale: scale)
                    .position(x: geo.size.width - rightInset - 60 * scale,
                              y: geo.size.height - bottomInset - 8 * scale)

                slotButton(slot: .strike, diameter: 70 * scale, scale: scale)
                    .position(x: geo.size.width - rightInset - 70 * scale,
                              y: geo.size.height - bottomInset - 48 * scale)
            }
        }
        .onDisappear {
            input.reset()
            held = nil
            knob = .zero
        }
    }

    /// The upper DASH slot appears once DASH is earned, or earlier when the
    /// player has moved a different action onto that slot.
    private var showsDashSlot: Bool {
        state.dashUnlocked || controls.action(for: .dash) != .dash
    }

    // MARK: Joystick

    private func joystick(base: CGFloat, scale: CGFloat) -> some View {
        let knobSize = 40 * scale
        let maxRadius = base * 0.30

        return ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.black.opacity(0.50), Color.black.opacity(0.28)],
                        center: .center,
                        startRadius: 2,
                        endRadius: base / 2
                    )
                )
            Circle()
                .stroke(Color(uiColor: GameColors.parchment).opacity(0.22), lineWidth: 1.2)
            Circle()
                .stroke(Color(uiColor: GameColors.gold).opacity(0.16), lineWidth: 0.8)
                .padding(base * 0.12)
            Circle()
                .strokeBorder(style: StrokeStyle(lineWidth: 0.7, dash: [2, 4]))
                .foregroundColor(Color.white.opacity(0.12))
                .padding(base * 0.20)

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(uiColor: GameColors.parchment).opacity(0.30),
                                     Color.black.opacity(0.55)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        Circle().stroke(Color(uiColor: GameColors.gold).opacity(0.55), lineWidth: 1.2)
                    )
                Circle()
                    .fill(Color(uiColor: GameColors.gold).opacity(0.55))
                    .frame(width: knobSize * 0.22, height: knobSize * 0.22)
            }
            .frame(width: knobSize, height: knobSize)
            .offset(knob)
            .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
        }
        .frame(width: base, height: base)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let translation = value.translation
                    let length = (translation.width * translation.width
                                  + translation.height * translation.height).squareRoot()
                    let clamp = length > maxRadius ? maxRadius / max(length, 0.0001) : 1
                    let offset = CGSize(width: translation.width * clamp,
                                        height: translation.height * clamp)
                    knob = offset

                    let nx = Double(offset.width / maxRadius)
                    let ny = Double(-offset.height / maxRadius)
                    if (nx * nx + ny * ny).squareRoot() < 0.16 {
                        input.move = .zero
                    } else {
                        input.move = CGVector(dx: nx, dy: ny)
                    }
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.7)) {
                        knob = .zero
                    }
                    input.move = .zero
                }
        )
        .accessibilityLabel("Movement joystick")
    }

    // MARK: Action buttons

    private func slotButton(slot: TouchSlot, diameter: CGFloat, scale: CGFloat) -> some View {
        let action = controls.action(for: slot)
        let pressed = held == slot
        let tint = tint(for: action)

        return VStack(spacing: 8 * scale) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [tint.opacity(0.32), Color.black.opacity(0.72)],
                            center: .center,
                            startRadius: 1,
                            endRadius: diameter * 0.62
                        )
                    )
                Circle()
                    .stroke(tint.opacity(pressed ? 0.95 : 0.55), lineWidth: 1.6)
                Circle()
                    .stroke(Color.white.opacity(0.10), lineWidth: 0.8)
                    .padding(5 * scale)

                glyph(for: action, diameter: diameter, scale: scale)
                    .frame(width: diameter * 0.52, height: diameter * 0.52)
            }
            .frame(width: diameter, height: diameter)
            .scaleEffect(pressed ? 0.92 : 1)
            .shadow(color: tint.opacity(pressed ? 0.5 : 0.2), radius: 5)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard held != slot else { return }
                        held = slot
                        press(action)
                        Haptics.tap()
                    }
                    .onEnded { _ in
                        held = nil
                        release(action)
                    }
            )

            Text(action.label)
                .font(.system(size: 8.5 * scale, weight: .heavy, design: .rounded))
                .tracking(1.5 * scale)
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.75))
        }
        .frame(width: diameter + 16 * scale)
        .accessibilityLabel(accessibilityTitle(for: action))
    }

    private func tint(for action: TouchAction) -> Color {
        switch action {
        case .jump, .strike: return Color(uiColor: GameColors.gold)
        case .mine, .dash: return Color(uiColor: GameColors.crystal)
        }
    }

    @ViewBuilder
    private func glyph(for action: TouchAction, diameter: CGFloat, scale: CGFloat) -> some View {
        switch action {
        case .jump:
            Image(systemName: "arrow.up")
                .font(.system(size: 20 * scale, weight: .black))
                .foregroundColor(Color(uiColor: GameColors.gold))
        case .strike:
            PickaxeGlyph(head: Color(uiColor: GameColors.parchment),
                         handle: Color(uiColor: GameColors.gold))
                .padding(11 * scale)
        case .mine:
            PickaxeGlyph(head: Color(uiColor: GameColors.iron),
                         handle: Color(uiColor: GameColors.dirt))
                .padding(9 * scale)
        case .dash:
            Image(systemName: "arrow.up.right.circle.fill")
                .font(.system(size: 19 * scale, weight: .bold))
                .foregroundColor(Color(uiColor: GameColors.crystal))
        }
    }

    private func press(_ action: TouchAction) {
        switch action {
        case .strike:
            input.attackHeld = true
        case .mine:
            input.mineHeld = true
        case .jump:
            input.jumpRequested = true
            input.jumpHeld = true
        case .dash:
            input.dashRequested = true
        }
    }

    private func release(_ action: TouchAction) {
        switch action {
        case .strike:
            input.attackHeld = false
        case .mine:
            input.mineHeld = false
        case .jump:
            input.jumpHeld = false
        case .dash:
            break
        }
    }

    private func accessibilityTitle(for action: TouchAction) -> String {
        switch action {
        case .strike: return "Swing Pick-Blade"
        case .mine: return "Mine the tile you face"
        case .jump: return "Jump"
        case .dash: return "Dash with the Grapple Vine"
        }
    }
}
