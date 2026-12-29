//
//  ControllerPromptView.swift
//  Zelraria
//
//  On-screen controller button icons. Glyphs match the device in use:
//  coloured letters and bumpers for Xbox pads, shapes (cross, circle,
//  square, triangle) and L1/R1 for PlayStation pads. Shown in place of the
//  touch controls while a controller is connected.
//

import SwiftUI

// MARK: - Glyph badge

struct ControllerGlyphBadge: View {
    let glyph: ControllerGlyph
    let vendor: ControllerVendor
    let size: CGFloat

    private var width: CGFloat {
        switch glyph {
        case .leftBumper, .rightBumper, .start: return size * 1.55
        default: return size
        }
    }

    var body: some View {
        ZStack {
            switch glyph {
            case .leftBumper, .rightBumper, .start:
                RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                    .fill(Color.black.opacity(0.74))
                RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                    .stroke(Color.white.opacity(0.30), lineWidth: max(0.7, size * 0.055))
                bumperContent
            default:
                Circle()
                    .fill(Color.black.opacity(0.74))
                Circle()
                    .stroke(Color.white.opacity(0.30), lineWidth: max(0.7, size * 0.055))
                faceContent
            }
        }
        .frame(width: width, height: size)
        .shadow(color: .black.opacity(0.35), radius: 1.5, y: 1)
    }

    @ViewBuilder
    private var bumperContent: some View {
        switch glyph {
        case .leftBumper:
            Text(vendor == .playstation ? "L1" : "LB")
                .font(.system(size: size * 0.52, weight: .black, design: .rounded))
                .foregroundColor(Color(uiColor: GameColors.parchment))
        case .rightBumper:
            Text(vendor == .playstation ? "R1" : "RB")
                .font(.system(size: size * 0.52, weight: .black, design: .rounded))
                .foregroundColor(Color(uiColor: GameColors.parchment))
        default:
            VStack(spacing: size * 0.12) {
                ForEach(0..<3, id: \.self) { _ in
                    Capsule()
                        .fill(Color(uiColor: GameColors.parchment))
                        .frame(width: size * 0.72, height: size * 0.11)
                }
            }
        }
    }

    @ViewBuilder
    private var faceContent: some View {
        switch glyph {
        case .a, .b, .x, .y:
            if vendor == .playstation {
                playstationShape
            } else {
                Text(letter)
                    .font(.system(size: size * 0.62, weight: .black, design: .rounded))
                    .foregroundColor(vendor == .xbox ? xboxColor : Color(uiColor: GameColors.parchment))
            }
        case .rightStick:
            ZStack {
                Circle()
                    .stroke(Color(uiColor: GameColors.parchment).opacity(0.85), lineWidth: max(0.8, size * 0.08))
                    .padding(size * 0.22)
                Text("R")
                    .font(.system(size: size * 0.46, weight: .black, design: .rounded))
                    .foregroundColor(Color(uiColor: GameColors.parchment))
            }
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private var playstationShape: some View {
        let color = playstationColor
        let line = max(1.3, size * 0.13)
        switch glyph {
        case .a:
            // Cross
            ZStack {
                Capsule().fill(color).frame(width: size * 0.56, height: line)
                    .rotationEffect(.degrees(45))
                Capsule().fill(color).frame(width: size * 0.56, height: line)
                    .rotationEffect(.degrees(-45))
            }
        case .b:
            Circle()
                .stroke(color, lineWidth: line)
                .frame(width: size * 0.48, height: size * 0.48)
        case .x:
            RoundedRectangle(cornerRadius: size * 0.05)
                .stroke(color, lineWidth: line)
                .frame(width: size * 0.44, height: size * 0.44)
        default:
            TriangleGlyph()
                .stroke(color, style: StrokeStyle(lineWidth: line, lineJoin: .round))
                .frame(width: size * 0.52, height: size * 0.46)
        }
    }

    private var letter: String {
        switch glyph {
        case .a: return "A"
        case .b: return "B"
        case .x: return "X"
        case .y: return "Y"
        default: return ""
        }
    }

    private var xboxColor: Color {
        switch glyph {
        case .a: return Color(red: 0.45, green: 0.82, blue: 0.24)
        case .b: return Color(red: 0.96, green: 0.34, blue: 0.34)
        case .x: return Color(red: 0.30, green: 0.60, blue: 0.96)
        case .y: return Color(red: 1.0, green: 0.82, blue: 0.26)
        default: return Color(uiColor: GameColors.parchment)
        }
    }

    private var playstationColor: Color {
        switch glyph {
        case .a: return Color(red: 0.55, green: 0.78, blue: 1.0)     // Cross
        case .b: return Color(red: 1.0, green: 0.48, blue: 0.52)      // Circle
        case .x: return Color(red: 1.0, green: 0.62, blue: 0.84)      // Square
        case .y: return Color(red: 0.48, green: 0.90, blue: 0.68)     // Triangle
        default: return Color(uiColor: GameColors.parchment)
        }
    }
}

private struct TriangleGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Hint rows

private struct ControllerHint: View {
    let glyphs: [ControllerGlyph]
    let label: String
    let vendor: ControllerVendor
    let scale: CGFloat

    var body: some View {
        HStack(spacing: 2.5 * scale) {
            ForEach(glyphs, id: \.self) { glyph in
                ControllerGlyphBadge(glyph: glyph, vendor: vendor, size: 15 * scale)
            }
            Text(label)
                .font(.system(size: 7 * scale, weight: .heavy, design: .rounded))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.82))
                .lineLimit(1)
        }
    }
}

/// Bottom-left gameplay strip shown while a controller is connected.
struct ControllerGameplayHUD: View {
    @ObservedObject var controller: ControllerService

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.72)
            let vendor = controller.activeVendor
            let startLabel = vendor == .playstation ? "OPTIONS" : "MENU"

            VStack(alignment: .leading, spacing: 4 * scale) {
                HStack(spacing: 4 * scale) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 8 * scale, weight: .bold))
                        .foregroundColor(Color(uiColor: GameColors.gold))
                    Text("\((controller.captureVendor != nil || controller.controllerName.isEmpty ? controllerDisplayName(vendor) : controller.controllerName).uppercased()) CONNECTED")
                        .font(.system(size: 6.5 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.8 * scale)
                        .foregroundColor(Color(uiColor: GameColors.gold).opacity(0.9))
                        .lineLimit(1)
                }

                HStack(spacing: 8 * scale) {
                    ControllerHint(glyphs: [.a], label: "JUMP", vendor: vendor, scale: scale)
                    ControllerHint(glyphs: [.x], label: "ATTACK / SPIN-MINE", vendor: vendor, scale: scale)
                    ControllerHint(glyphs: [.y], label: "RELIC", vendor: vendor, scale: scale)
                    ControllerHint(glyphs: [.b], label: "BACK", vendor: vendor, scale: scale)
                }
                HStack(spacing: 8 * scale) {
                    ControllerHint(glyphs: [.leftBumper, .rightBumper], label: "HOTBAR", vendor: vendor, scale: scale)
                    ControllerHint(glyphs: [.rightStick], label: "AIM", vendor: vendor, scale: scale)
                    ControllerHint(glyphs: [.start], label: startLabel, vendor: vendor, scale: scale)
                }
            }
            .padding(.horizontal, 8 * scale)
            .padding(.vertical, 6 * scale)
            .background(
                RoundedRectangle(cornerRadius: 9 * scale, style: .continuous)
                    .fill(Color.black.opacity(0.50))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9 * scale, style: .continuous)
                    .stroke(Color(uiColor: GameColors.gold).opacity(0.30), lineWidth: 0.8)
            )
            .position(
                x: max(10, geo.safeAreaInsets.leading + 10) + 150 * scale,
                y: geo.size.height - max(10, geo.safeAreaInsets.bottom + 10) - 116 * scale
            )
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }

    private func controllerDisplayName(_ vendor: ControllerVendor) -> String {
        switch vendor {
        case .xbox: return "Xbox controller"
        case .playstation: return "PlayStation controller"
        case .generic: return "Gamepad"
        }
    }
}

/// Compact strip for menus: tabs, select and back.
struct ControllerMenuHints: View {
    @ObservedObject var controller: ControllerService
    let scale: CGFloat

    var body: some View {
        let vendor = controller.activeVendor
        HStack(spacing: 5 * scale) {
            ControllerHint(glyphs: [.leftBumper, .rightBumper], label: "TAB", vendor: vendor, scale: scale)
            ControllerHint(glyphs: [.a], label: "SELECT", vendor: vendor, scale: scale)
            ControllerHint(glyphs: [.b], label: "BACK", vendor: vendor, scale: scale)
        }
        .fixedSize()
    }
}
