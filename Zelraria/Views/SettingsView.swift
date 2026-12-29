//
//  SettingsView.swift
//  Zelraria
//
//  Audio, feel and control settings. Reached from the gear button on the title
//  screen and from the SETTINGS button in the satchel header. The game pauses
//  while the panel is open and every change is saved at once.
//

import SwiftUI

struct SettingsView: View {
    @ObservedObject var state: GameStateManager
    @ObservedObject private var audio = AudioService.shared
    @ObservedObject private var controller = ControllerService.shared
    @ObservedObject private var controls = ControlSettings.shared
    let onClose: () -> Void

    var body: some View {
        GeometryReader { geo in
            let scale = ViewportUI.scale(for: geo.size, minimum: 0.62)
            let panelWidth = min(geo.size.width - 20 * scale, 560 * scale)

            ZStack {
                Color.black.opacity(0.84)
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 5 * scale) {
                    header(scale)

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 6 * scale) {
                            audioSection(scale)
                            avatarSection(scale)
                            difficultySection(scale)
                            feelSection(scale)
                            touchSection(scale)
                            controllerSection(scale)
                            resetButton(scale)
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
            Image(systemName: "gearshape.fill")
                .font(.system(size: 13 * scale, weight: .bold))
                .foregroundColor(Color(uiColor: GameColors.gold))
            VStack(alignment: .leading, spacing: 0) {
                Text("SETTINGS")
                    .font(.system(size: 15 * scale, weight: .black, design: .serif))
                    .tracking(2.4 * scale)
                    .foregroundColor(Color(uiColor: GameColors.gold))
                Text("Audio, feel and controls")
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

    // MARK: Audio

    private func audioSection(_ scale: CGFloat) -> some View {
        section("speaker.wave.2.fill", "AUDIO", scale: scale) {
            volumeRow(icon: "speaker.wave.2.fill", title: "Sound effects", value: $audio.soundVolume, scale: scale)
            volumeRow(icon: "music.note", title: "Music", value: $audio.musicVolume, scale: scale)
        }
    }

    private func volumeRow(icon: String, title: String, value: Binding<Float>, scale: CGFloat) -> some View {
        HStack(spacing: 6 * scale) {
            Image(systemName: icon)
                .font(.system(size: 8 * scale, weight: .bold))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.8))
                .frame(width: 13 * scale)
            Text(title)
                .font(.system(size: 8 * scale, weight: .bold, design: .serif))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.9))
                .frame(width: 92 * scale, alignment: .leading)
            Slider(value: value, in: 0...1)
                .tint(Color(uiColor: GameColors.gold))
            Text("\(Int((value.wrappedValue * 100).rounded()))%")
                .font(.system(size: 8 * scale, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundColor(Color(uiColor: GameColors.gold))
                .frame(width: 32 * scale, alignment: .trailing)
        }
        .padding(.vertical, 2 * scale)
    }

    // MARK: Avatar

    private func avatarSection(_ scale: CGFloat) -> some View {
        section("person.crop.circle.fill", "AVATAR", scale: scale) {
            hint("Hair, skin, clothes colour and face detail. The knight in the mine uses this look. It is saved with your profile.", scale: scale)
            swatchRow("SKIN", colors: PlayerLook.skins, selected: $state.look.skin, scale: scale)
            swatchRow("HAIR", colors: PlayerLook.hairs, selected: $state.look.hair, scale: scale)
            swatchRow("CLOTHES", colors: PlayerLook.clothes, selected: $state.look.clothes, scale: scale)
            HStack(spacing: 4 * scale) {
                Text("FACE")
                    .font(.system(size: 7.4 * scale, weight: .heavy, design: .rounded))
                    .tracking(1 * scale)
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.8))
                    .frame(width: 60 * scale, alignment: .leading)
                ForEach(Array(PlayerLook.faceNames.enumerated()), id: \.offset) { index, name in
                    Button {
                        state.look.face = index
                        Haptics.tap()
                    } label: {
                        Text(name.uppercased())
                            .font(.system(size: 6.8 * scale, weight: .heavy, design: .rounded))
                            .tracking(0.6 * scale)
                            .foregroundColor(state.look.face == index
                                             ? Color(uiColor: GameColors.gold)
                                             : Color(uiColor: GameColors.parchment).opacity(0.6))
                            .padding(.horizontal, 7 * scale)
                            .padding(.vertical, 4 * scale)
                            .background(Capsule().fill(state.look.face == index
                                                       ? Color(uiColor: GameColors.gold).opacity(0.18)
                                                       : Color.black.opacity(0.3)))
                            .overlay(Capsule().stroke(state.look.face == index
                                                      ? Color(uiColor: GameColors.gold)
                                                      : Color.white.opacity(0.16), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func swatchRow(_ title: String, colors: [UIColor], selected: Binding<Int>, scale: CGFloat) -> some View {
        HStack(spacing: 5 * scale) {
            Text(title)
                .font(.system(size: 7.4 * scale, weight: .heavy, design: .rounded))
                .tracking(1 * scale)
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.8))
                .frame(width: 60 * scale, alignment: .leading)
            ForEach(Array(colors.enumerated()), id: \.offset) { index, color in
                Circle()
                    .fill(Color(uiColor: color))
                    .frame(width: 18 * scale, height: 18 * scale)
                    .overlay(Circle().stroke(selected.wrappedValue == index
                                             ? Color(uiColor: GameColors.gold)
                                             : Color.black.opacity(0.45),
                                             lineWidth: selected.wrappedValue == index ? 2.2 : 0.8))
                    .onTapGesture {
                        selected.wrappedValue = index
                        Haptics.tap()
                    }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 1.5 * scale)
    }

    // MARK: Difficulty

    private func difficultySection(_ scale: CGFloat) -> some View {
        section("flame.fill", "DIFFICULTY", scale: scale) {
            HStack(spacing: 5 * scale) {
                ForEach(GameDifficulty.allCases, id: \.rawValue) { level in
                    Button {
                        state.difficulty = level
                        Haptics.tap()
                    } label: {
                        VStack(spacing: 1 * scale) {
                            Text(level.label)
                                .font(.system(size: 7.4 * scale, weight: .heavy, design: .rounded))
                                .tracking(0.6 * scale)
                            Text(level.detail)
                                .font(.system(size: 6 * scale, weight: .medium))
                        }
                        .foregroundColor(state.difficulty == level
                                         ? Color(uiColor: GameColors.gold)
                                         : Color(uiColor: GameColors.parchment).opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5 * scale)
                        .background(RoundedRectangle(cornerRadius: 6 * scale).fill(state.difficulty == level
                                                                                  ? Color(uiColor: GameColors.gold).opacity(0.16)
                                                                                  : Color.black.opacity(0.3)))
                        .overlay(RoundedRectangle(cornerRadius: 6 * scale).stroke(state.difficulty == level
                                                                                 ? Color(uiColor: GameColors.gold)
                                                                                 : Color.white.opacity(0.14), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                }
            }
            hint("Difficulty scales the damage you take. You can change it here at any time.", scale: scale)
        }
    }

    // MARK: Feel

    private func feelSection(_ scale: CGFloat) -> some View {
        section("waveform.path", "FEEL", scale: scale) {
            toggleRow(title: "Screen shake", detail: "The camera shakes on hits and heavy landings.",
                      isOn: $state.screenShakeEnabled, scale: scale)
            toggleRow(title: "Vibration", detail: "Supported controllers and phones rumble on hits.",
                      isOn: $state.vibrationEnabled, scale: scale)
        }
    }

    private func toggleRow(title: String, detail: String, isOn: Binding<Bool>, scale: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 6 * scale) {
            VStack(alignment: .leading, spacing: 1 * scale) {
                Text(title)
                    .font(.system(size: 8.5 * scale, weight: .bold, design: .serif))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.92))
                Text(detail)
                    .font(.system(size: 6.6 * scale, weight: .medium))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .scaleEffect(0.72)
                .tint(Color(uiColor: GameColors.gold))
        }
        .padding(.vertical, 2 * scale)
    }

    // MARK: Touch controls

    private func touchSection(_ scale: CGFloat) -> some View {
        section("hand.tap.fill", "TOUCH BUTTONS", scale: scale) {
            hint("Choose what each on-screen button does. If you pick an action that is already on another button, the two buttons swap.", scale: scale)
            ForEach(TouchSlot.allCases) { slot in
                bindRow(title: slot.slotTitle,
                        selection: Binding(get: { controls.action(for: slot) },
                                           set: { controls.setTouchAction($0, for: slot) }),
                        options: TouchAction.allCases,
                        label: { $0.label },
                        scale: scale)
            }
        }
    }

    // MARK: Controller

    private func controllerSection(_ scale: CGFloat) -> some View {
        section("gamecontroller.fill", "CONTROLLER", scale: scale) {
            HStack(spacing: 5 * scale) {
                Image(systemName: controller.connected ? "checkmark.circle.fill" : "circle.dashed")
                    .font(.system(size: 8 * scale, weight: .bold))
                    .foregroundColor(controller.connected
                                     ? Color(uiColor: GameColors.moss)
                                     : Color(uiColor: GameColors.parchment).opacity(0.4))
                Text(controller.connected ? "Connected: \(controller.controllerName)" : "No controller connected")
                    .font(.system(size: 7.4 * scale, weight: .semibold))
                    .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.75))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            TimelineView(.periodic(from: .now, by: 0.12)) { _ in
                let stick = controller.moveVector
                HStack(spacing: 6 * scale) {
                    Text(String(format: "Left stick  x %.2f   y %.2f", stick.dx, stick.dy))
                        .font(.system(size: 7 * scale, weight: .semibold, design: .monospaced))
                        .foregroundColor(Color(uiColor: GameColors.crystal).opacity(0.9))
                    Spacer(minLength: 0)
                    Text("Dead zone \(Int(ControllerService.deadZone * 100))%")
                        .font(.system(size: 7 * scale, weight: .semibold, design: .monospaced))
                        .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.5))
                }
            }
            hint("Choose the controller button for each action. LB / RB stay on hotbar duty and Menu stays on pause.", scale: scale)
            ForEach(PadAction.allCases) { action in
                bindRow(title: action.title,
                        selection: Binding(get: { controls.padInput(for: action) },
                                           set: { controls.setPadInput($0, for: action) }),
                        options: PadInput.allCases,
                        label: { $0.label },
                        scale: scale)
            }
            Button {
                controller.rumble(intensity: 0.6, sharpness: 0.5, duration: 0.25)
            } label: {
                HStack(spacing: 4 * scale) {
                    Image(systemName: "waveform")
                        .font(.system(size: 8 * scale, weight: .bold))
                    Text("TEST RUMBLE")
                        .font(.system(size: 7.4 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.8 * scale)
                }
                .foregroundColor(Color(uiColor: GameColors.gold))
                .padding(.horizontal, 10 * scale)
                .padding(.vertical, 5 * scale)
                .background(Capsule().stroke(Color(uiColor: GameColors.gold).opacity(0.45), lineWidth: 0.9))
            }
            .buttonStyle(.plain)
            .disabled(!controller.connected)
            .opacity(controller.connected ? 1 : 0.4)
            .padding(.top, 2 * scale)
        }
    }

    private func resetButton(_ scale: CGFloat) -> some View {
        HStack {
            Spacer(minLength: 0)
            Button {
                controls.resetControls()
            } label: {
                HStack(spacing: 4 * scale) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 8 * scale, weight: .bold))
                    Text("RESET CONTROLS TO DEFAULT")
                        .font(.system(size: 7.4 * scale, weight: .heavy, design: .rounded))
                        .tracking(0.8 * scale)
                }
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.75))
                .padding(.horizontal, 10 * scale)
                .padding(.vertical, 5 * scale)
                .background(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 0.9))
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
        }
    }

    // MARK: Rows

    private func hint(_ text: String, scale: CGFloat) -> some View {
        Text(text)
            .font(.system(size: 6.6 * scale, weight: .medium))
            .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.5))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func bindRow<Option: Hashable>(title: String, selection: Binding<Option>, options: [Option],
                                           label: @escaping (Option) -> String, scale: CGFloat) -> some View {
        HStack(spacing: 6 * scale) {
            Text(title)
                .font(.system(size: 8 * scale, weight: .bold, design: .serif))
                .foregroundColor(Color(uiColor: GameColors.parchment).opacity(0.9))
            Spacer(minLength: 0)
            Picker(title, selection: selection) {
                ForEach(options, id: \.self) { option in
                    Text(label(option)).tag(option)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .tint(Color(uiColor: GameColors.gold))
        }
        .padding(.vertical, 1.5 * scale)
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
}
