//
//  SquirrelTailProApp.swift
//  SquirrelTailPro
//
//  Created by paul crow on 11/05/2026.
//

import SwiftUI

@main
struct SquirrelTailProApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 800, minHeight: 500)
        }
        .windowStyle(.automatic)
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1300, height: 700)
    }
}
