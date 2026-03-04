import Foundation
import WidgetKit

enum WidgetDataStore {
    static let appGroupId = "group.yourname.JipJipUp"

    private enum Keys {
        static let xp        = "widget_xp"
        static let level     = "widget_level"
        static let username  = "widget_username"
        static let moodEmoji = "widget_moodEmoji"
    }

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupId)
    }

    // Plain types only — no User or MoodType so widget target can access this too
    static func update(xp: Int, level: Int, username: String, moodEmoji: String) {
        guard let defaults else { return }
        defaults.set(xp,        forKey: Keys.xp)
        defaults.set(level,     forKey: Keys.level)
        defaults.set(username,  forKey: Keys.username)
        defaults.set(moodEmoji, forKey: Keys.moodEmoji)
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func snapshot() -> (xp: Int, level: Int, username: String, moodEmoji: String)? {
        guard let defaults else { return nil }
        let xp        = defaults.integer(forKey: Keys.xp)
        let level     = defaults.integer(forKey: Keys.level)
        let username  = defaults.string(forKey: Keys.username)  ?? "You"
        let moodEmoji = defaults.string(forKey: Keys.moodEmoji) ?? "⚡️"
        return (xp, level, username, moodEmoji)
    }
}
