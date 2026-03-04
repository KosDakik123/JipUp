import Foundation
import SwiftData

enum MoodType: String, Codable, CaseIterable {
    case anxious    = "anxious"
    case lowEnergy  = "low_energy"
    case confident  = "confident"
    case happy      = "happy"
    case sad        = "sad"
    case stressed   = "stressed"

    var emoji: String {
        switch self {
        case .anxious:   return "😰"
        case .lowEnergy: return "😴"
        case .confident: return "😎"
        case .happy:     return "😊"
        case .sad:       return "😢"
        case .stressed:  return "😤"
        }
    }
}

enum UserLocation: String, Codable, CaseIterable {
    case home     = "home"
    case work     = "work"
    case outdoors = "outdoors"
    case transit  = "transit"
}

@Model
final class MoodEntry {
    @Attribute(.unique) var id: UUID
    var moodType: MoodType
    var energyLevel: Int
    var location: UserLocation
    var timestamp: Date
    var user: User?

    init(
        id: UUID = UUID(),
        moodType: MoodType,
        energyLevel: Int,
        location: UserLocation = .home,
        timestamp: Date = Date(),
        user: User? = nil
    ) {
        self.id = id
        self.moodType = moodType
        self.energyLevel = energyLevel
        self.location = location
        self.timestamp = timestamp
        self.user = user
    }
}
