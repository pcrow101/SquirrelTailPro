//
//  SquirrelTailProApp.swift
//  SquirrelTailPro
//
//  Created by paul crow on 11/05/2026.
//

import SwiftUI

/// Holds a file URL that should be loaded by the next newly-opened ContentView tab.
final class PendingOpen {
    static var url: URL? = nil
}

@main
struct SquirrelTailProApp: App {
    init() {
        // Enable the standard macOS tab bar so every new window becomes a tab.
        NSWindow.allowsAutomaticWindowTabbing = true
    }

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .frame(minWidth: 800, minHeight: 500)
        }
        .windowStyle(.automatic)
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1300, height: 700)
    }
}
