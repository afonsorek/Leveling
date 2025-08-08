//
//  SoloLevelingApp.swift
//  SoloLeveling
//
//  Created by Afonso Rekbaim on 29/07/25.
//

import SwiftUI
import SwiftData

@main
struct SoloLevelingApp: App {
    var body: some Scene {
        WindowGroup {
            ContentContainerView()
        }
        .modelContainer(for: [UserModel.self, TaskModel.self])
    }
}
