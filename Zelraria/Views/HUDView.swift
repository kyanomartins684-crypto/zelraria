//
//  HUDView.swift
//  Zelraria
//
//  Zelda-style hearts, a Terraria-style quick bar, score/minimap and the boss
//  banner. Decorative layers explicitly disable hit testing so the virtual
//  controls always win the touch.
//

import SwiftUI
import UIKit

struct HUDView: View {
    @ObservedObject var state: GameStateManager
    let bridge: GameBridge

    var body: some View {
        GeometryReader { geo in
            let scale = hudScale(for: geo.size)
            ZStack {
                VStack(spacing: 0) {
                    HStack(alignment: .top, spacing: 8) {
                        vitals(scale)
                            .allowsHitTesting(false)
                        Spacer(minLength: 6)
                        trailingControls(scale)
                    }
                    Spacer(minLength: 0)
                }

                if let boss = state.boss {
                    bossBanner(boss, scale: scale)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .padding(.top, 2)
                        .allowsHitTesting(false)
                }

                VStack {
                    Spacer(minLength: 0)
                    hotbar(scale)
                        .padding(.bottom, geo.safeAreaInsets.bottom + 4)
                }

                if let toast = state.toast {
                    toastView(toast, scale: scale)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .padding(.top, 86 * scale)
                        .allowsHitTesting(false)
                }
            }
            .padding(.leading, max(8, geo.safeAreaInsets.leading + 8))
            .padding(.trailing, max(8, geo.safeAreaInsets.trailing + 8))
            .padding(.top, max(6, geo.safeAreaInsets.top + 4))
            .animation(.easeOut(duration: 0.18), value: state.toast)
        }
    }

    private func hudScale(for size: CGSize) -> CGFloat {
        ViewportUI.scale(for: size, minimum: 0.72)
    }

    // MARK: Vitals

    private func vitals(_ scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4 * scale) {
            HeartRow(health: state.health, maxHealth: state.maxHealth, scale: scale)

            HStack(spacing: 4 * scale) {
                Text("STA")
                    .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                    .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.8))
                StaminaBar(fraction: state.staminaFraction, scale: scale)
            }

            HStack(spacing: 4 * scale) {
                Text("AET")
                    .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                    .foregroundColor(Color(uiColor: GameColors.crystal).opacity(0.9))
                AetherBar(fraction: state.aetherFraction, scale: scale)
            }

            HStack(spacing: 5 * scale) {
                Image(systemName: "arrow.down.to.line.compact")
                    .font(.system(size: 7 * scale, weight: .bold))
                    .foregroundColor(Color(uiColor: GameColors.crystal))
                Text(state.depth <= 0 ? "SURFACE" : "\(state.depth) m BELOW")
                    .font(.system(size: 7.5 * scale, weight: .bold, design: .rounded))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.85))
                    .tracking(0.5)
                Text("ACT \(state.currentLevel.act.numeral) · LV \(state.currentLevelID)")
                    .font(.system(size: 7 * scale, weight: .heavy, design: .rounded))
                    .tracking(0.5)
                    .foregroundColor(Color(uiColor: state.currentLevel.act.accent))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 7 * scale)
        .padding(.vertical, 6 * scale)
        .zelrariaPanel(corner: 9 * scale)
    }

    // MARK: Trailing controls

    private func trailingControls(_ scale: CGFloat) -> some View {
        VStack(alignment: .trailing, spacing: 4 * scale) {
            HStack(spacing: 5 * scale) {
                goldChip(scale)
                scoreChip(scale)
                menuButton(scale)
            }

            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                minimap(scale)
            }
            .frame(width: 78 * scale, height: 78 * scale)
            .allowsHitTesting(false)
        }
    }

    private func goldChip(_ scale: CGFloat) -> some View {
        HStack(spacing: 3 * scale) {
            Image(systemName: "diamond.fill")
                .font(.system(size: 7 * scale, weight: .bold))
            Text("\(state.gold)")
                .font(.system(size: 9 * scale, weight: .heavy, design: .rounded))
                .monospacedDigit()
        }
        .foregroundColor(Color(uiColor: GameColors.parchment))
        .padding(.horizontal, 6 * scale)
        .padding(.vertical, 4 * scale)
        .zelrariaPanel(corner: 7 * scale)
        .accessibilityLabel("Gold \(state.gold)")
    }

    private func scoreChip(_ scale: CGFloat) -> some View {
        HStack(spacing: 3 * scale) {
            Image(systemName: "star.fill")
                .font(.system(size: 8 * scale, weight: .bold))
            Text("\(state.score)")
                .font(.system(size: 10 * scale, weight: .heavy, design: .rounded))
                .monospacedDigit()
        }
        .foregroundColor(Color(uiColor: GameColors.gold))
        .padding(.horizontal, 7 * scale)
        .padding(.vertical, 4 * scale)
        .zelrariaPanel(corner: 7 * scale)
        .accessibilityLabel("Score \(state.score)")
    }

    private func menuButton(_ scale: CGFloat) -> some View {
        Button {
            state.toggleMenu()
        } label: {
            Image(systemName: "backpack.fill")
                .font(.system(size: 12 * scale, weight: .bold))
                .foregroundColor(Color(uiColor: GameColors.parchment))
                .frame(width: 27 * scale, height: 27 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 7 * scale, style: .continuous)
                        .fill(Color.black.opacity(0.5))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7 * scale, style: .continuous)
                        .stroke(Color(uiColor: GameColors.gold).opacity(0.55), lineWidth: 0.9)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open satchel and forge")
    }

    private func minimap(_ scale: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                .fill(Color.black.opacity(0.62))
            if let image = bridge.minimapImage {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.none)
                    .aspectRatio(1, contentMode: .fill)
            } else {
                Image(systemName: "map.fill")
                    .font(.system(size: 22 * scale))
                    .foregroundColor(Color.white.opacity(0.18))
            }
            VStack {
                HStack {
                    Text("MAP")
                        .font(.system(size: 6 * scale, weight: .heavy, design: .rounded))
                        .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.85))
                        .padding(.leading, 5 * scale)
                        .padding(.top, 3 * scale)
                    Spacer()
                }
                Spacer()
            }
        }
        .frame(width: 78 * scale, height: 78 * scale)
        .clipShape(RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                .stroke(Color(uiColor: GameColors.gold).opacity(0.45), lineWidth: 1)
        )
    }

    // MARK: Hotbar

    private func hotbar(_ scale: CGFloat) -> some View {
        HStack(spacing: 2.5 * scale) {
            ForEach(0..<state.inventory.columns, id: \.self) { index in
                hotbarSlot(index: index, scale: scale)
            }
        }
        .padding(3.5 * scale)
        .zelrariaPanel(corner: 8 * scale)
    }

    private func hotbarSlot(index: Int, scale: CGFloat) -> some View {
        let slot = state.inventory[index]
        let selected = state.selectedSlot == index
        return Button {
            state.selectSlot(index)
            if slot.item == .healthPotion {
                state.useHealthPotion()
            } else {
                Haptics.tap()
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 4.5 * scale, style: .continuous)
                    .fill(selected ? Color(uiColor: GameColors.gold).opacity(0.20) : Color.black.opacity(0.35))
                RoundedRectangle(cornerRadius: 4.5 * scale, style: .continuous)
                    .stroke(selected ? Color(uiColor: GameColors.gold) : Color.white.opacity(0.12),
                            lineWidth: selected ? 1.4 : 0.7)

                if let item = slot.item {
                    ItemGlyph(item: item, size: 19 * scale)
                        .opacity(selected ? 1 : 0.9)
                    if slot.count > 1 {
                        Text("\(slot.count)")
                            .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(uiColor: GameColors.parchment))
                            .padding(.horizontal, 2)
                            .background(Capsule().fill(Color.black.opacity(0.75)))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .padding(1.5 * scale)
                    }
                }

                Text("\(index + 1)")
                    .font(.system(size: 5.5 * scale, weight: .bold, design: .rounded))
                    .foregroundColor(Color.white.opacity(0.35))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(2.5 * scale)
            }
            .frame(width: 30 * scale, height: 30 * scale)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(slot.item?.displayName ?? "Empty slot \(index + 1)")
    }

    // MARK: Boss & toast

    private func bossBanner(_ boss: BossStatus, scale: CGFloat) -> some View {
        VStack(spacing: 3 * scale) {
            Text(boss.name.uppercased())
                .font(.system(size: 9 * scale, weight: .black, design: .serif))
                .tracking(2 * scale)
                .foregroundColor(Color(uiColor: GameColors.gold))

            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.65))
                Capsule()
                    .fill(LinearGradient(colors: [Color(uiColor: GameColors.blood),
                                                  Color(uiColor: ItemID.bossCore.tint)],
                                         startPoint: .leading,
                                         endPoint: .trailing))
                    .frame(width: 226 * scale * CGFloat(max(0.02, boss.fraction)))
            }
            .frame(width: 226 * scale, height: 5.5 * scale)
            .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.7))
        }
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 5 * scale)
        .background(
            RoundedRectangle(cornerRadius: 8 * scale, style: .continuous)
                .fill(Color.black.opacity(0.45))
        )
    }

    private func toastView(_ toast: ToastMessage, scale: CGFloat) -> some View {
        Text(toast.text)
            .font(.system(size: 10.5 * scale, weight: .semibold, design: .serif))
            .foregroundColor(Color(uiColor: GameColors.parchment))
            .padding(.horizontal, 12 * scale)
            .padding(.vertical, 5 * scale)
            .background(
                Capsule().fill(Color.black.opacity(0.68))
            )
            .overlay(
                Capsule().stroke(Color(uiColor: GameColors.gold).opacity(0.35), lineWidth: 0.8)
            )
            .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

// MARK: - Hearts

struct HeartRow: View {
    let health: Int
    let maxHealth: Int
    let scale: CGFloat

    var body: some View {
        let hearts = max(1, maxHealth / 2)
        let perRow = hearts <= 10 ? hearts : Int(ceil(Double(hearts) / 2))
        let heartSize = (hearts <= 10 ? 14 : 11) * scale
        return VStack(alignment: .leading, spacing: 2 * scale) {
            ForEach(0..<((hearts + perRow - 1) / perRow), id: \.self) { row in
                HStack(spacing: 2 * scale) {
                    ForEach(0..<min(perRow, hearts - row * perRow), id: \.self) { column in
                        HeartIcon(fill: fillAmount(for: row * perRow + column), size: heartSize)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Health \(health) of \(maxHealth)")
    }

    private func fillAmount(for index: Int) -> Double {
        let remaining = health - index * 2
        return Double(max(0, min(2, remaining))) / 2
    }
}

struct HeartIcon: View {
    let fill: Double
    let size: CGFloat

    var body: some View {
        ZStack {
            Image(systemName: "heart.fill")
                .resizable()
                .scaledToFit()
                .foregroundColor(Color.black.opacity(0.55))
                .frame(width: size, height: size)

            Image(systemName: "heart.fill")
                .resizable()
                .scaledToFit()
                .foregroundColor(Color(uiColor: GameColors.blood))
                .frame(width: size, height: size)
                .mask(alignment: .leading) {
                    GeometryReader { proxy in
                        Rectangle()
                            .frame(width: proxy.size.width * CGFloat(fill),
                                   height: proxy.size.height,
                                   alignment: .leading)
                    }
                }
        }
        .shadow(color: .black.opacity(0.55), radius: 1, y: 1)
    }
}

// MARK: - Aether

struct AetherBar: View {
    let fraction: Double
    let scale: CGFloat

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.12))
                Capsule()
                    .fill(LinearGradient(colors: [Color(uiColor: GameColors.crystal),
                                                  Color(uiColor: GameColors.violet)],
                                         startPoint: .leading,
                                         endPoint: .trailing))
                    .frame(width: max(0, proxy.size.width * CGFloat(min(1, max(0, fraction)))))
            }
        }
        .frame(width: 84 * scale, height: 4.5 * scale)
        .overlay(Capsule().stroke(Color.black.opacity(0.35), lineWidth: 0.5))
        .accessibilityLabel("Aether")
    }
}

// MARK: - Stamina

struct StaminaBar: View {
    let fraction: Double
    let scale: CGFloat

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.12))
                Capsule()
                    .fill(LinearGradient(colors: [Color(uiColor: GameColors.gold),
                                                  Color(uiColor: GameColors.moss)],
                                         startPoint: .leading,
                                         endPoint: .trailing))
                    .frame(width: max(0, proxy.size.width * CGFloat(min(1, max(0, fraction)))))
            }
        }
        .frame(width: 84 * scale, height: 4.5 * scale)
        .overlay(Capsule().stroke(Color.black.opacity(0.35), lineWidth: 0.5))
        .accessibilityLabel("Stamina")
    }
}

// MARK: - UI scale

/// Shared scale for the HUD, menus and overlays. On a phone the UI is capped
/// at the 667 x 375 design size. On a Mac window it grows with the window, so
/// text, slots and panels stay readable and never crowd each other.
enum ViewportUI {
    static func scale(for size: CGSize, minimum: CGFloat) -> CGFloat {
        #if targetEnvironment(macCatalyst)
        return min(2.4, max(0.85, min(size.height / 375, size.width / 667)))
        #else
        return min(1.0, max(minimum, size.height / 375))
        #endif
    }
}

// MARK: - Shared chrome

extension View {
    func zelrariaPanel(corner: CGFloat = 9) -> some View {
        background(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Color.black.opacity(0.42))
                .overlay(
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .stroke(Color.white.opacity(0.10), lineWidth: 0.8)
                )
        )
    }
}
