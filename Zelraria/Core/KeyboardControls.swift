//
//  KeyboardControls.swift
//  Zelraria
//
//  Keyboard support for the Mac version (Mac Catalyst). Uses GameController's
//  GCKeyboard so keys work no matter which view has focus, with a first
//  responder fallback for cases where GCKeyboard is not available.
//
//  Layout:
//    A / D or Left / Right  move
//    Space / W / Up         jump (hold for a higher jump)
//    J or Z                 strike; hold to Spin-Mine
//    K or X                 mine the tile you face
//    R                      use the next relic
//    Shift                  dash with the Grapple Vine
//    Q / E or Tab           cycle hotbar items
//    Return                 confirm
//    Escape                 open or close the satchel menu
//    Backspace              back
//    H                      open or close the how-to-play guide
//

#if targetEnvironment(macCatalyst)

import SwiftUI
import UIKit
import GameController

/// Logical game keys shared by the GCKeyboard path and the responder fallback.
private enum GameKey: UInt16 {
    case a, d, w, s
    case left, right, up, down
    case space, j, k, z, x, r, q, e, h, tab, shift, enter, escape, backspace
}

// MARK: - Router

/// Listens for physical key events and writes them into InputState. It also
/// publishes menu navigation commands through ControllerService, so the title,
/// satchel and story overlays work from the keyboard.
final class MacKeyboardRouter {
    static let shared = MacKeyboardRouter()

    private weak var input: InputState?
    private var held: Set<GameKey> = []
    private var keyboard: GCKeyboard?
    private var observers: [NSObjectProtocol] = []
    private var started = false
    private var usingGCKeyboard = false

    private init() {}

    func start(input: InputState) {
        self.input = input
        guard !started else { return }
        started = true

        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: .GCKeyboardDidConnect, object: nil, queue: .main) { [weak self] note in
            guard let self else { return }
            if let keyboard = note.object as? GCKeyboard {
                self.attach(keyboard)
            } else {
                self.attach(GCKeyboard.coalesced)
            }
        })
        observers.append(center.addObserver(forName: .GCKeyboardDidDisconnect, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.detach()
        })
        attach(GCKeyboard.coalesced)
        applyHeldState()
    }

    // MARK: GCKeyboard

    private func attach(_ keyboard: GCKeyboard?) {
        guard let keyboard, let profile = keyboard.keyboardInput else { return }
        self.keyboard = keyboard
        usingGCKeyboard = true
        profile.keyChangedHandler = { [weak self] _, _, keyCode, pressed in
            guard let self, let key = Self.key(for: keyCode) else { return }
            DispatchQueue.main.async {
                self.handle(key, down: pressed)
            }
        }
    }

    private func detach() {
        keyboard?.keyboardInput?.keyChangedHandler = nil
        keyboard = nil
        usingGCKeyboard = false
        held.removeAll()
        applyHeldState()
    }

    private static func key(for code: GCKeyCode) -> GameKey? {
        switch code {
        case .keyA: return .a
        case .keyD: return .d
        case .keyW: return .w
        case .keyS: return .s
        case .leftArrow: return .left
        case .rightArrow: return .right
        case .upArrow: return .up
        case .downArrow: return .down
        case .spacebar: return .space
        case .keyJ: return .j
        case .keyK: return .k
        case .keyZ: return .z
        case .keyX: return .x
        case .keyR: return .r
        case .keyQ: return .q
        case .keyE: return .e
        case .keyH: return .h
        case .tab: return .tab
        case .leftShift, .rightShift: return .shift
        case .returnOrEnter, .keypadEnter: return .enter
        case .escape: return .escape
        case .deleteOrBackspace: return .backspace
        default: return nil
        }
    }

    // MARK: Responder fallback

    /// Called by the responder view only when GCKeyboard is not driving input.
    func handleFromResponder(_ code: UIKeyboardHIDUsage, down: Bool) -> Bool {
        guard !usingGCKeyboard, let key = Self.key(for: code) else { return false }
        handle(key, down: down)
        return true
    }

    private static func key(for code: UIKeyboardHIDUsage) -> GameKey? {
        switch code {
        case .keyboardA: return .a
        case .keyboardD: return .d
        case .keyboardW: return .w
        case .keyboardS: return .s
        case .keyboardLeftArrow: return .left
        case .keyboardRightArrow: return .right
        case .keyboardUpArrow: return .up
        case .keyboardDownArrow: return .down
        case .keyboardSpacebar: return .space
        case .keyboardJ: return .j
        case .keyboardK: return .k
        case .keyboardZ: return .z
        case .keyboardX: return .x
        case .keyboardR: return .r
        case .keyboardQ: return .q
        case .keyboardE: return .e
        case .keyboardH: return .h
        case .keyboardTab: return .tab
        case .keyboardLeftShift, .keyboardRightShift: return .shift
        case .keyboardReturnOrEnter, .keypadEnter: return .enter
        case .keyboardEscape: return .escape
        case .keyboardDeleteOrBackspace: return .backspace
        default: return nil
        }
    }

    // MARK: Handling

    private func handle(_ key: GameKey, down: Bool) {
        if down {
            // Ignore auto-repeat so holding a key does not re-trigger one-shots.
            if held.contains(key) { return }
            held.insert(key)
            oneShot(key)
        } else {
            held.remove(key)
        }
        applyHeldState()
    }

    private func oneShot(_ key: GameKey) {
        guard let input else { return }
        switch key {
        case .space:
            input.jumpRequested = true
            ControllerService.shared.sendKeyboardCommand(.confirm)
        case .w, .up:
            input.jumpRequested = true
            ControllerService.shared.sendKeyboardCommand(.up)
        case .s, .down:
            ControllerService.shared.sendKeyboardCommand(.down)
        case .a, .left:
            ControllerService.shared.sendKeyboardCommand(.left)
        case .d, .right:
            ControllerService.shared.sendKeyboardCommand(.right)
        case .q:
            ControllerService.shared.sendKeyboardCommand(.tabLeft)
        case .e, .tab:
            ControllerService.shared.sendKeyboardCommand(.tabRight)
        case .h:
            NotificationCenter.default.post(name: .zelrariaToggleHelp, object: nil)
        case .enter:
            ControllerService.shared.sendKeyboardCommand(.confirm)
        case .escape:
            ControllerService.shared.sendKeyboardCommand(.pause)
        case .backspace:
            ControllerService.shared.sendKeyboardCommand(.back)
        case .shift:
            input.dashRequested = true
        case .r:
            input.relicRequested = true
        default:
            break
        }
    }

    private func applyHeldState() {
        guard let input else { return }
        var dx: CGFloat = 0
        if held.contains(.a) || held.contains(.left) { dx -= 1 }
        if held.contains(.d) || held.contains(.right) { dx += 1 }
        input.move = CGVector(dx: dx, dy: 0)

        input.jumpHeld = held.contains(.space) || held.contains(.w) || held.contains(.up)
        input.attackHeld = held.contains(.j) || held.contains(.z)
        input.mineHeld = held.contains(.k) || held.contains(.x)
    }
}

// MARK: - SwiftUI bridge

/// Sits behind the game layers. It starts the keyboard router and sets the
/// window size limits; it never receives clicks.
struct KeyboardCaptureView: UIViewRepresentable {
    let input: InputState

    func makeUIView(context: Context) -> KeyboardCaptureUIView {
        let view = KeyboardCaptureUIView()
        view.input = input
        view.backgroundColor = .clear
        MacKeyboardRouter.shared.start(input: input)
        return view
    }

    func updateUIView(_ uiView: KeyboardCaptureUIView, context: Context) {
        uiView.input = input
    }
}

final class KeyboardCaptureUIView: UIView {
    var input: InputState?

    override var canBecomeFirstResponder: Bool { true }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        configureWindow()
        DispatchQueue.main.async { [weak self] in
            _ = self?.becomeFirstResponder()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if window != nil, !isFirstResponder {
            _ = becomeFirstResponder()
        }
    }

    /// Clicks and drags pass through to the game controls below.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        false
    }

    private func configureWindow() {
        guard let scene = window?.windowScene,
              let restrictions = scene.sizeRestrictions else { return }
        restrictions.minimumSize = CGSize(width: 900, height: 506)
        restrictions.maximumSize = CGSize(width: 2400, height: 1350)
    }

    // MARK: Key handling (fallback only; GCKeyboard is the primary path)

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var handled = false
        for press in presses {
            guard let key = press.key else { continue }
            handled = MacKeyboardRouter.shared.handleFromResponder(key.keyCode, down: true) || handled
        }
        if !handled {
            super.pressesBegan(presses, with: event)
        }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var handled = false
        for press in presses {
            guard let key = press.key else { continue }
            handled = MacKeyboardRouter.shared.handleFromResponder(key.keyCode, down: false) || handled
        }
        if !handled {
            super.pressesEnded(presses, with: event)
        }
    }

    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses {
            guard let key = press.key else { continue }
            _ = MacKeyboardRouter.shared.handleFromResponder(key.keyCode, down: false)
        }
    }
}

#endif
