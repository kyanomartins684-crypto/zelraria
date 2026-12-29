//
//  ControllerService.swift
//  Zelraria
//
//  Gamepad support for Xbox and PlayStation controllers (and any other
//  extended-gamepad controller). Handles hot-plugging through the
//  GameController notifications, applies stick dead zones, exposes live
//  gameplay state for the SpriteKit scene and publishes discrete menu
//  commands for the SwiftUI layers. Also drives light controller haptics
//  where the device supports them.
//

import Foundation
import UIKit
import GameController
#if canImport(CoreHaptics)
import CoreHaptics
#endif

enum ControllerVendor: Equatable {
    case xbox
    case playstation
    case generic
}

/// Discrete navigation commands produced by the controller for menus.
enum ControllerCommand: Equatable {
    case confirm
    case back
    case up
    case down
    case left
    case right
    case tabLeft
    case tabRight
    case pause
}

struct ControllerCommandEvent: Equatable {
    let id: Int
    let command: ControllerCommand
}

/// Snapshot passed to the HUD so on-screen glyphs match the connected device.
enum ControllerGlyph: Hashable {
    case a, b, x, y
    case leftBumper, rightBumper
    case start
    case rightStick
}

final class ControllerService: ObservableObject {
    static let shared = ControllerService()

    /// Radial dead zone applied to both thumbsticks before any scaling.
    static let deadZone: CGFloat = 0.24

    // MARK: Published state (SwiftUI)

    @Published private(set) var connected: Bool = false
    @Published private(set) var vendor: ControllerVendor = .generic
    @Published private(set) var controllerName: String = ""
    @Published private(set) var lastCommand: ControllerCommandEvent?

    /// Capture-harness override so screenshots can show the controller HUD
    /// without a physical pad attached.
    private(set) var captureVendor: ControllerVendor?

    var activeVendor: ControllerVendor { captureVendor ?? vendor }
    var showsControllerUI: Bool { connected || captureVendor != nil }

    // MARK: Live gameplay state (read by ZelrariaScene each frame)

    private(set) var leftStick: CGVector = .zero
    private(set) var rightStick: CGVector = .zero
    private(set) var dpad: CGVector = .zero
    private(set) var attackHeld: Bool = false
    private(set) var jumpHeld: Bool = false
    private(set) var mineHeld: Bool = false

    private var jumpQueued = false
    private var relicQueued = false
    private var dashQueued = false
    private var hotbarQueue = 0

    private var currentController: GCController?
    private var commandCounter = 0
    private var observers: [NSObjectProtocol] = []

    #if canImport(CoreHaptics)
    private var hapticsEngine: CHHapticEngine?
    #endif
    private var stickDirection: Int = 0
    private var repeatTimer: Timer?
    private var heldDpadMask: Int = 0

    private init() {
        observeControllers()
        if let existing = GCController.controllers().first(where: { $0.extendedGamepad != nil }) {
            attach(existing)
        }
    }

    // MARK: - Hot plug

    private func observeControllers() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] note in
            guard let self, let controller = note.object as? GCController else { return }
            if controller.extendedGamepad != nil, self.currentController == nil || self.currentController === controller {
                self.attach(controller)
            }
        })
        observers.append(center.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] note in
            guard let self, let controller = note.object as? GCController else { return }
            guard controller === self.currentController else { return }
            self.detach(controller)
            if let fallback = GCController.controllers().first(where: { $0.extendedGamepad != nil && $0 !== controller }) {
                self.attach(fallback)
            }
        })
    }

    private func attach(_ controller: GCController) {
        currentController = controller
        controller.playerIndex = .index1
        GCController.shouldMonitorBackgroundEvents = false

        connected = true
        vendor = Self.vendor(for: controller)
        controllerName = controller.vendorName ?? controller.productCategory
        prepareHaptics(for: controller)
        bindButtons(on: controller)
    }

    private func detach(_ controller: GCController) {
        controller.extendedGamepad?.leftThumbstick.valueChangedHandler = nil
        controller.extendedGamepad?.rightThumbstick.valueChangedHandler = nil
        controller.extendedGamepad?.buttonA.pressedChangedHandler = nil
        controller.extendedGamepad?.buttonB.pressedChangedHandler = nil
        controller.extendedGamepad?.buttonX.pressedChangedHandler = nil
        controller.extendedGamepad?.buttonY.pressedChangedHandler = nil
        controller.extendedGamepad?.leftShoulder.pressedChangedHandler = nil
        controller.extendedGamepad?.rightShoulder.pressedChangedHandler = nil
        controller.extendedGamepad?.buttonMenu.pressedChangedHandler = nil
        controller.extendedGamepad?.buttonOptions?.pressedChangedHandler = nil
        controller.extendedGamepad?.dpad.up.pressedChangedHandler = nil
        controller.extendedGamepad?.dpad.down.pressedChangedHandler = nil
        controller.extendedGamepad?.dpad.left.pressedChangedHandler = nil
        controller.extendedGamepad?.dpad.right.pressedChangedHandler = nil

        currentController = nil
        connected = false
        vendor = .generic
        controllerName = ""
        resetLiveState()
        #if canImport(CoreHaptics)
        hapticsEngine?.stop()
        hapticsEngine = nil
        #endif
    }

    static func vendor(for controller: GCController) -> ControllerVendor {
        let name = "\(controller.vendorName ?? "") \(controller.productCategory)".lowercased()
        if name.contains("xbox") || name.contains("microsoft") { return .xbox }
        if name.contains("dualshock") || name.contains("dualsense") || name.contains("playstation")
            || name.contains("sony") || name.contains("ps ") { return .playstation }
        return .generic
    }

    private func resetLiveState() {
        leftStick = .zero
        rightStick = .zero
        dpad = .zero
        attackHeld = false
        jumpHeld = false
        mineHeld = false
        jumpQueued = false
        relicQueued = false
        dashQueued = false
        hotbarQueue = 0
        stickDirection = 0
        heldDpadMask = 0
        repeatTimer?.invalidate()
        repeatTimer = nil
    }

    // MARK: - Binding

    private func bindButtons(on controller: GCController) {
        guard let pad = controller.extendedGamepad else { return }

        pad.leftThumbstick.valueChangedHandler = { [weak self] _, x, y in
            guard let self else { return }
            self.leftStick = Self.applyDeadZone(x: x, y: y)
            self.handleStickNavigation(self.leftStick)
        }
        pad.rightThumbstick.valueChangedHandler = { [weak self] _, x, y in
            self?.rightStick = Self.applyDeadZone(x: x, y: y)
        }

        // Re-bindable buttons: the action each one triggers comes from the
        // player's controller bindings in ControlSettings.
        bindButton(pad.buttonA, input: .a)
        bindButton(pad.buttonB, input: .b)
        bindButton(pad.buttonX, input: .x)
        bindButton(pad.buttonY, input: .y)
        bindButton(pad.leftTrigger, input: .lt)
        bindButton(pad.rightTrigger, input: .rt)

        // Fixed controls: LB / RB cycle the hotbar, Menu / Options pause.
        pad.leftShoulder.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            self?.hotbarQueue -= 1
            self?.publish(.tabLeft)
        }
        pad.rightShoulder.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            self?.hotbarQueue += 1
            self?.publish(.tabRight)
        }
        pad.buttonMenu.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            self?.publish(.pause)
        }
        pad.buttonOptions?.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            self?.publish(.pause)
        }

        pad.dpad.up.pressedChangedHandler = { [weak self] _, _, pressed in
            self?.handleDpad(bit: 1, dx: 0, dy: 1, command: .up, pressed: pressed)
        }
        pad.dpad.down.pressedChangedHandler = { [weak self] _, _, pressed in
            self?.handleDpad(bit: 2, dx: 0, dy: -1, command: .down, pressed: pressed)
        }
        pad.dpad.left.pressedChangedHandler = { [weak self] _, _, pressed in
            self?.handleDpad(bit: 4, dx: -1, dy: 0, command: .left, pressed: pressed)
        }
        pad.dpad.right.pressedChangedHandler = { [weak self] _, _, pressed in
            self?.handleDpad(bit: 8, dx: 1, dy: 0, command: .right, pressed: pressed)
        }
    }

    private func bindButton(_ button: GCControllerButtonInput, input: PadInput) {
        button.pressedChangedHandler = { [weak self] _, _, pressed in
            self?.handlePadInput(input, pressed: pressed)
        }
    }

    /// Routes a physical controller button through the player's binding map.
    private func handlePadInput(_ input: PadInput, pressed: Bool) {
        guard let action = ControlSettings.shared.controllerAction(for: input) else { return }
        switch action {
        case .jump:
            jumpHeld = pressed
            if pressed {
                jumpQueued = true
                publish(.confirm)
            }
        case .strike:
            attackHeld = pressed
        case .mine:
            mineHeld = pressed
        case .dash:
            if pressed { dashQueued = true }
        case .relic:
            if pressed { relicQueued = true }
        case .back:
            if pressed { publish(.back) }
        }
    }

    private static func applyDeadZone(x: Float, y: Float) -> CGVector {
        let dx = CGFloat(x)
        let dy = CGFloat(y)
        let length = (dx * dx + dy * dy).squareRoot()
        guard length > deadZone else { return .zero }
        let scaled = min(1, (length - deadZone) / (1 - deadZone))
        return CGVector(dx: dx / length * scaled, dy: dy / length * scaled)
    }

    // MARK: - Menu navigation from stick and D-pad

    private func handleDpad(bit: Int, dx: CGFloat, dy: CGFloat, command: ControllerCommand, pressed: Bool) {
        if pressed {
            heldDpadMask |= bit
            dpad = CGVector(dx: dpad.dx + dx, dy: dpad.dy + dy)
            publish(command)
        } else {
            heldDpadMask &= ~bit
            dpad = CGVector(dx: max(-1, min(1, dpad.dx - dx)), dy: max(-1, min(1, dpad.dy - dy)))
        }
    }

    private func handleStickNavigation(_ stick: CGVector) {
        let direction: Int
        let command: ControllerCommand
        if abs(stick.dx) < 0.55, abs(stick.dy) < 0.55 {
            direction = 0
            command = .confirm
        } else if abs(stick.dx) > abs(stick.dy) {
            direction = stick.dx > 0 ? 4 : 3
            command = stick.dx > 0 ? .right : .left
        } else {
            direction = stick.dy > 0 ? 1 : 2
            command = stick.dy > 0 ? .up : .down
        }

        guard direction != stickDirection else { return }
        stickDirection = direction
        guard direction != 0 else { return }
        publish(command)
        startRepeatTimer(for: command)
    }

    private func startRepeatTimer(for command: ControllerCommand) {
        repeatTimer?.invalidate()
        let timer = Timer(timeInterval: 0.34, repeats: true) { [weak self] _ in
            guard let self else { return }
            if self.stickDirection != 0 {
                self.publish(commandForStickDirection(self.stickDirection))
            } else if self.heldDpadMask != 0 {
                if self.heldDpadMask & 1 != 0 { self.publish(.up) }
                else if self.heldDpadMask & 2 != 0 { self.publish(.down) }
                else if self.heldDpadMask & 4 != 0 { self.publish(.left) }
                else if self.heldDpadMask & 8 != 0 { self.publish(.right) }
            } else {
                self.repeatTimer?.invalidate()
                self.repeatTimer = nil
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        repeatTimer = timer
    }

    private func commandForStickDirection(_ direction: Int) -> ControllerCommand {
        switch direction {
        case 1: return .up
        case 2: return .down
        case 3: return .left
        case 4: return .right
        default: return .confirm
        }
    }

    private func publish(_ command: ControllerCommand) {
        let deliver = { [weak self] in
            guard let self else { return }
            self.commandCounter += 1
            self.lastCommand = ControllerCommandEvent(id: self.commandCounter, command: command)
        }
        if Thread.isMainThread { deliver() } else { DispatchQueue.main.async(execute: deliver) }
    }

    // MARK: - Polling API for the scene

    /// Left stick plus D-pad, clamped to a unit circle.
    var moveVector: CGVector {
        let combined = CGVector(dx: leftStick.dx + dpad.dx, dy: leftStick.dy + dpad.dy)
        let length = combined.length
        return length > 1 ? combined * (1 / length) : combined
    }

    func consumeJump() -> Bool {
        defer { jumpQueued = false }
        return jumpQueued
    }

    func consumeRelic() -> Bool {
        defer { relicQueued = false }
        return relicQueued
    }

    func consumeDash() -> Bool {
        defer { dashQueued = false }
        return dashQueued
    }

    func consumeHotbarStep() -> Int {
        defer { hotbarQueue = 0 }
        return hotbarQueue
    }

    // MARK: - Light haptics

    private func prepareHaptics(for controller: GCController) {
        #if canImport(CoreHaptics)
        guard let deviceHaptics = controller.haptics else { return }
        hapticsEngine = deviceHaptics.createEngine(withLocality: .default)
        hapticsEngine?.isAutoShutdownEnabled = true
        #endif
    }

    /// Plays a short rumble on the pad. Silently does nothing when the pad
    /// or the simulator does not support haptics.
    func rumble(intensity: Float = 0.35, sharpness: Float = 0.45, duration: Double = 0.07) {
        #if canImport(CoreHaptics)
        guard connected, let engine = hapticsEngine else { return }
        do {
            let strength = CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity)
            let sharp = CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            let event = CHHapticEvent(eventType: .hapticTransient,
                                      parameters: [strength, sharp],
                                      relativeTime: 0,
                                      duration: duration)
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            try engine.start()
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Controller haptics are best effort.
        }
        #endif
    }

    // MARK: - Capture harness

    /// Shows the controller HUD for screenshots without a physical pad.
    func enterCaptureMode(vendor: ControllerVendor) {
        captureVendor = vendor
    }

    func exitCaptureMode() {
        captureVendor = nil
    }

    // MARK: - Keyboard bridge

    /// Lets the Mac keyboard controls share the menu navigation pipeline with
    /// the gamepad (title, satchel, story overlays).
    func sendKeyboardCommand(_ command: ControllerCommand) {
        publish(command)
    }
}
