//
//  Appcontainer.swift
//  JipJipUp
//
//  Created by 42 on 03.03.26.
//

import SwiftData
import SwiftUI

// MARK: — Single source of truth for your SwiftData schema

@available(macOS 14, *)
extension ModelContainer {
    /// Call this once in your @main App struct
    static var appContainer: ModelContainer = {
        let schema = Schema([
            User.self,
            MoodEntry.self,
            Action.self,
            ActionHistory.self
        ])
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false   // flip to true for Previews / Tests
        )
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("SwiftData container failed to initialise: \(error)")
        }
    }()

    /// In-memory container — use this in Swift Testing & Xcode Previews
    static var previewContainer: ModelContainer = {
        let schema = Schema([
            User.self,
            MoodEntry.self,
            Action.self,
            ActionHistory.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Preview container failed: \(error)")
        }
    }()
}
