//
//  ControlSettings.swift
//  Zelraria
//
//  Player-edited control bindings, saved in UserDefaults. Touch bindings say
//  which action each on-screen button performs; pad bindings say which
//  controller button triggers each action. Changing a binding to one that is
//  already in use swaps the two, so every action always has one control.
//

import Foundation
import Combine

/// The four on-screen action buttons. The slot keeps its position on screen;
/// the settings decide which action it performs.
enum TouchSlot: String, CaseIterable, Identifiable {
    case jump, strike, mine, dash
    var id: String { rawValue }
    var slotTitle: String {
        switch self {
        case .jump: return "Top-right button"
        case .strike: return "Right button"
        case .mine: return "Bottom button"
        case .dash: return "Upper button"
        }
    }
}

enum TouchAction: String, CaseIterable, Identifiable {
    case jump, strike, mine, dash
    var id: String { rawValue }
    var label: String {
        switch self {
        case .jump: return "JUMP"
        case .strike: return "STRIKE"
        case .mine: return "MINE"
        case .dash: return "DASH"
        }
    }
}

/// Controller actions the player can re-bind. The menu button, the stick
/// navigation and LB / RB for the hotbar stay fixed.
enum PadAction: String, CaseIterable, Identifiable {
    case jump, strike, mine, dash, relic, back
    var id: String { rawValue }
    var title: String {
        switch self {
        case .jump: return "Jump"
        case .strike: return "Strike"
        case .mine: return "Mine"
        case .dash: return "Dash"
        case .relic: return "Relic"
        case .back: return "Back"
        }
    }
}

enum PadInput: String, CaseIterable, Identifiable {
    case a, b, x, y, lt, rt
    var id: String { rawValue }
    var label: String {
        switch self {
        case .a: return "A / Cross"
        case .b: return "B / Circle"
        case .x: return "X / Square"
        case .y: return "Y / Triangle"
        case .lt: return "LT / L2"
        case .rt: return "RT / R2"
        }
    }
}

final class ControlSettings: ObservableObject {
    static let shared = ControlSettings()

    private static let touchKey = "zelraria.controls.touch"
    private static let padKey = "zelraria.controls.pad"

    @Published var touchBindings: [TouchSlot: TouchAction] {
        didSet { persistTouch() }
    }
    @Published var padBindings: [PadAction: PadInput] {
        didSet { persistPad() }
    }

    private init() {
        var touch = Self.defaultTouch()
        if let stored = UserDefaults.standard.dictionary(forKey: Self.touchKey) as? [String: String] {
            for slot in TouchSlot.allCases {
                if let raw = stored[slot.rawValue], let action = TouchAction(rawValue: raw) {
                    touch[slot] = action
                }
            }
            touch = Self.normalizedTouch(touch)
        }
        var pad = Self.defaultPad()
        if let stored = UserDefaults.standard.dictionary(forKey: Self.padKey) as? [String: String] {
            for action in PadAction.allCases {
                if let raw = stored[action.rawValue], let input = PadInput(rawValue: raw) {
                    pad[action] = input
                }
            }
            pad = Self.normalizedPad(pad)
        }
        touchBindings = touch
        padBindings = pad
    }

    // MARK: Defaults

    static func defaultTouch() -> [TouchSlot: TouchAction] {
        [.jump: .jump, .strike: .strike, .mine: .mine, .dash: .dash]
    }

    static func defaultPad() -> [PadAction: PadInput] {
        [.jump: .a, .strike: .x, .mine: .rt, .dash: .lt, .relic: .y, .back: .b]
    }

    /// Makes sure all four actions are present exactly once.
    private static func normalizedTouch(_ raw: [TouchSlot: TouchAction]) -> [TouchSlot: TouchAction] {
        var result: [TouchSlot: TouchAction] = [:]
        for slot in TouchSlot.allCases {
            let wanted = raw[slot] ?? TouchAction(rawValue: slot.rawValue) ?? .jump
            if result.values.contains(wanted) {
                let fallback = TouchAction.allCases.first { !result.values.contains($0) } ?? .jump
                result[slot] = fallback
            } else {
                result[slot] = wanted
            }
        }
        return result
    }

    private static func normalizedPad(_ raw: [PadAction: PadInput]) -> [PadAction: PadInput] {
        let defaults = defaultPad()
        var result: [PadAction: PadInput] = [:]
        for action in PadAction.allCases {
            let wanted = raw[action] ?? defaults[action] ?? .a
            if result.values.contains(wanted) {
                let fallback = PadInput.allCases.first { !result.values.contains($0) } ?? .a
                result[action] = fallback
            } else {
                result[action] = wanted
            }
        }
        return result
    }

    // MARK: Touch bindings

    func action(for slot: TouchSlot) -> TouchAction {
        touchBindings[slot] ?? TouchAction(rawValue: slot.rawValue) ?? .jump
    }

    /// Assigns an action to a touch slot. If another slot already uses that
    /// action, the two slots swap.
    func setTouchAction(_ action: TouchAction, for slot: TouchSlot) {
        var map = touchBindings
        let previous = map[slot] ?? TouchAction(rawValue: slot.rawValue) ?? .jump
        if let other = map.first(where: { $0.key != slot && $0.value == action })?.key {
            map[other] = previous
        }
        map[slot] = action
        touchBindings = Self.normalizedTouch(map)
    }

    // MARK: Controller bindings

    func padInput(for action: PadAction) -> PadInput {
        padBindings[action] ?? Self.defaultPad()[action] ?? .a
    }

    /// The action currently bound to a controller input, if any.
    func controllerAction(for input: PadInput) -> PadAction? {
        PadAction.allCases.first { padInput(for: $0) == input }
    }

    /// Assigns a controller input to an action. If another action already uses
    /// that input, the two actions swap.
    func setPadInput(_ input: PadInput, for action: PadAction) {
        var map = padBindings
        let previous = map[action] ?? Self.defaultPad()[action] ?? .a
        if let other = map.first(where: { $0.key != action && $0.value == input })?.key {
            map[other] = previous
        }
        map[action] = input
        padBindings = Self.normalizedPad(map)
    }

    // MARK: Reset

    func resetControls() {
        touchBindings = Self.defaultTouch()
        padBindings = Self.defaultPad()
    }

    // MARK: Persistence

    private func persistTouch() {
        var stored: [String: String] = [:]
        for (slot, action) in touchBindings {
            stored[slot.rawValue] = action.rawValue
        }
        UserDefaults.standard.set(stored, forKey: Self.touchKey)
    }

    private func persistPad() {
        var stored: [String: String] = [:]
        for (action, input) in padBindings {
            stored[action.rawValue] = input.rawValue
        }
        UserDefaults.standard.set(stored, forKey: Self.padKey)
    }
}
