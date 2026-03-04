import Foundation
import SwiftData

@Model
final class User {
    @Attribute(.unique) var id: UUID
    var username: String
    var xp: Int
    var freezeTokens: Int
    var lastLogin: Date

    // Authentication metadata
    var authProvider: String?
    var authIdentifier: String?

    // Computed property — not stored in SwiftData
    var level: Int {
        Int(sqrt(Double(xp)) / 5)
    }

    // Relationships
    @Relationship(deleteRule: .cascade) var moodEntries: [MoodEntry] = []
    @Relationship(deleteRule: .cascade) var actionHistories: [ActionHistory] = []

    init(
        id: UUID = UUID(),
        username: String,
        xp: Int = 0,
        freezeTokens: Int = 0,
        lastLogin: Date = Date(),
        authProvider: String? = nil,
        authIdentifier: String? = nil
    ) {
        self.id = id
        self.username = username
        self.xp = xp
        self.freezeTokens = freezeTokens
        self.lastLogin = lastLogin
        self.authProvider = authProvider
        self.authIdentifier = authIdentifier
    }
}
