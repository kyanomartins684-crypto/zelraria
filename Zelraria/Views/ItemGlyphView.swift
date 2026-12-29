//
//  ItemGlyphView.swift
//  Zelraria
//
//  A small, scale-independent icon painter. Weapons and tools are drawn with
//  Canvas shapes; common materials borrow SF Symbols.
//

import SwiftUI

struct ItemGlyph: View {
    let item: ItemID
    var size: CGFloat = 24

    var body: some View {
        Group {
            switch item.category {
            case .pickBlade:
                PickaxeGlyph(head: Color(uiColor: item.tint),
                             handle: Color(uiColor: GameColors.dirt))
                    .frame(width: size, height: size)
            case .consumable:
                PotionGlyph()
                    .frame(width: size, height: size)
            case .material:
                materialGlyph
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(item.displayName)
    }

    @ViewBuilder
    private var materialGlyph: some View {
        switch item {
        case .bone:
            BoneGlyph().frame(width: size, height: size)
        case .batWing:
            WingGlyph().frame(width: size, height: size)
        case .bossCore:
            CoreGlyph().frame(width: size, height: size)
        default:
            Image(systemName: item.symbolName)
                .font(.system(size: size * 0.72, weight: .bold))
                .foregroundColor(Color(uiColor: item.tint))
                .frame(width: size, height: size)
        }
    }
}

// MARK: - Weapons

struct SwordGlyph: View {
    var tint: Color = Color(uiColor: GameColors.iron)
    var accent: Color = Color(uiColor: GameColors.gold)

    var body: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            var ctx = context
            ctx.translateBy(x: w / 2, y: h / 2)
            ctx.rotate(by: .degrees(45))

            var blade = Path()
            blade.move(to: CGPoint(x: -w * 0.055, y: h * 0.10))
            blade.addLine(to: CGPoint(x: 0, y: -h * 0.42))
            blade.addLine(to: CGPoint(x: w * 0.055, y: h * 0.10))
            blade.closeSubpath()
            ctx.fill(blade, with: .color(tint))

            var shine = Path()
            shine.move(to: CGPoint(x: -w * 0.014, y: h * 0.05))
            shine.addLine(to: CGPoint(x: 0, y: -h * 0.35))
            ctx.stroke(shine, with: .color(.white.opacity(0.7)), lineWidth: max(0.6, w * 0.018))

            let guardRect = CGRect(x: -w * 0.18, y: h * 0.10, width: w * 0.36, height: h * 0.055)
            ctx.fill(Path(roundedRect: guardRect, cornerRadius: h * 0.02), with: .color(accent))

            let gripRect = CGRect(x: -w * 0.045, y: h * 0.15, width: w * 0.09, height: h * 0.19)
            ctx.fill(Path(roundedRect: gripRect, cornerRadius: h * 0.02),
                     with: .color(Color(uiColor: GameColors.dirt)))

            let pommel = CGRect(x: -w * 0.06, y: h * 0.32, width: w * 0.12, height: w * 0.12)
            ctx.fill(Path(ellipseIn: pommel), with: .color(accent))
        }
    }
}

struct PickaxeGlyph: View {
    var head: Color = Color(uiColor: GameColors.iron)
    var handle: Color = Color(uiColor: GameColors.dirt)

    var body: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            var ctx = context
            ctx.translateBy(x: w / 2, y: h / 2)
            ctx.rotate(by: .degrees(-45))

            let handleRect = CGRect(x: -w * 0.035, y: -h * 0.04, width: w * 0.07, height: h * 0.5)
            let handlePath = Path(roundedRect: handleRect, cornerRadius: w * 0.03)
            ctx.fill(handlePath, with: .color(handle))
            ctx.stroke(handlePath, with: .color(.white.opacity(0.22)), lineWidth: max(0.5, w * 0.015))

            var pick = Path()
            pick.move(to: CGPoint(x: -w * 0.33, y: h * 0.10))
            pick.addQuadCurve(to: CGPoint(x: w * 0.33, y: h * 0.10),
                              control: CGPoint(x: 0, y: -h * 0.28))
            pick.addQuadCurve(to: CGPoint(x: -w * 0.33, y: h * 0.10),
                              control: CGPoint(x: 0, y: -h * 0.08))
            pick.closeSubpath()
            ctx.fill(pick, with: .color(head))
            ctx.stroke(pick, with: .color(.white.opacity(0.38)), lineWidth: max(0.6, w * 0.02))

            var edge = Path()
            edge.move(to: CGPoint(x: -w * 0.31, y: h * 0.07))
            edge.addQuadCurve(to: CGPoint(x: w * 0.31, y: h * 0.07),
                              control: CGPoint(x: 0, y: -h * 0.25))
            ctx.stroke(edge, with: .color(.white.opacity(0.45)), lineWidth: max(0.6, w * 0.02))
        }
    }
}

// MARK: - Consumables & materials

struct PotionGlyph: View {
    var body: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height

            let cork = CGRect(x: w * 0.38, y: h * 0.08, width: w * 0.24, height: h * 0.12)
            context.fill(Path(roundedRect: cork, cornerRadius: w * 0.03),
                         with: .color(Color(uiColor: GameColors.dirt)))

            let neck = CGRect(x: w * 0.41, y: h * 0.18, width: w * 0.18, height: h * 0.18)
            context.fill(Path(roundedRect: neck, cornerRadius: w * 0.03),
                         with: .color(Color.white.opacity(0.35)))

            let body = CGRect(x: w * 0.26, y: h * 0.32, width: w * 0.48, height: h * 0.56)
            let bottle = Path(roundedRect: body, cornerRadius: w * 0.16)
            context.fill(bottle, with: .color(Color.white.opacity(0.22)))
            context.stroke(bottle, with: .color(Color.white.opacity(0.7)), lineWidth: max(0.8, w * 0.035))

            let liquid = CGRect(x: w * 0.30, y: h * 0.52, width: w * 0.40, height: h * 0.33)
            context.fill(Path(roundedRect: liquid, cornerRadius: w * 0.12),
                         with: .linearGradient(Gradient(colors: [Color(uiColor: GameColors.blood).opacity(0.95),
                                                                Color(uiColor: GameColors.blood).opacity(0.55)]),
                                               startPoint: CGPoint(x: liquid.midX, y: liquid.minY),
                                               endPoint: CGPoint(x: liquid.midX, y: liquid.maxY)))
            let shine = CGRect(x: w * 0.34, y: h * 0.38, width: w * 0.10, height: h * 0.16)
            context.fill(Path(roundedRect: shine, cornerRadius: w * 0.05),
                         with: .color(.white.opacity(0.55)))
        }
    }
}

struct BoneGlyph: View {
    var body: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            var ctx = context
            ctx.translateBy(x: w / 2, y: h / 2)
            ctx.rotate(by: .degrees(-40))
            let boneColor = Color(uiColor: GameColors.bone)
            let shaft = CGRect(x: -w * 0.26, y: -h * 0.06, width: w * 0.52, height: h * 0.12)
            ctx.fill(Path(roundedRect: shaft, cornerRadius: h * 0.06), with: .color(boneColor))
            for x in [-w * 0.30, w * 0.30] {
                for y in [-h * 0.10, h * 0.10] {
                    let knob = CGRect(x: x - w * 0.10, y: y - h * 0.09, width: w * 0.20, height: h * 0.18)
                    ctx.fill(Path(ellipseIn: knob), with: .color(boneColor))
                }
            }
        }
    }
}

struct WingGlyph: View {
    var body: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let tint = Color(uiColor: ItemID.batWing.tint)
            var path = Path()
            path.move(to: CGPoint(x: w * 0.5, y: h * 0.78))
            path.addQuadCurve(to: CGPoint(x: w * 0.08, y: h * 0.22),
                              control: CGPoint(x: w * 0.16, y: h * 0.56))
            path.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.40),
                              control: CGPoint(x: w * 0.30, y: h * 0.34))
            path.addQuadCurve(to: CGPoint(x: w * 0.92, y: h * 0.22),
                              control: CGPoint(x: w * 0.70, y: h * 0.34))
            path.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.78),
                              control: CGPoint(x: w * 0.84, y: h * 0.56))
            path.closeSubpath()
            context.fill(path, with: .color(tint.opacity(0.9)))
            context.stroke(path, with: .color(.white.opacity(0.5)), lineWidth: max(0.5, w * 0.02))
        }
    }
}

struct CoreGlyph: View {
    var body: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let rect = CGRect(x: w * 0.14, y: h * 0.14, width: w * 0.72, height: h * 0.72)
            context.fill(Path(ellipseIn: rect),
                         with: .radialGradient(Gradient(colors: [Color.white,
                                                                 Color(uiColor: ItemID.bossCore.tint),
                                                                 Color(uiColor: GameColors.blood).opacity(0.55)]),
                                               center: CGPoint(x: rect.midX, y: rect.midY),
                                               startRadius: 0,
                                               endRadius: rect.width / 2))
            let sparkle = CGRect(x: w * 0.34, y: h * 0.30, width: w * 0.18, height: h * 0.18)
            context.fill(Path(ellipseIn: sparkle), with: .color(.white.opacity(0.7)))
        }
    }
}
