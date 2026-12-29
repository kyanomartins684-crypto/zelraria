//
//  ZelrariaApp.swift
//  Zelraria
//
//  The single-window entry point. Everything below the root view is SpriteKit
//  plus SwiftUI overlays; the game is landscape-only by Info.plist.
//

import SwiftUI

@main
struct ZelrariaApp: App {
    var body: some Scene {
        WindowGroup {
            GameRootView()
                .preferredColorScheme(.dark)
                .onAppear { AudioService.shared.start() }
        }
    }
}
