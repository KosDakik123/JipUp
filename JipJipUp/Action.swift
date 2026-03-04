//
//  Action.swift
//  JipJipUp
//
//  Created by 42 on 03.03.26.
//

import Foundation
import SwiftData

enum TimeSuitability: String, Codable, CaseIterable {
    case morning   = "morning"
    case afternoon = "afternoon"
    case evening   = "evening"
    case night     = "night"

    /// Maps the current hour to a TimeSuitability bucket
    static var current: TimeSuitability {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return .morning
        case 12..<17: return .afternoon
        case 17..<21: return .evening
        default:      return .night
        }
    }
}

@available(macOS 14, *)
@Model
final class Action {
    @Attribute(.unique) var id: UUID
    var recommendedAction: String   // Human-readable challenge title
    var intensityLevel: Int         // 1–5
    var timeSuitability: TimeSuitability
    var requiresPhoto: Bool
    var xpReward: Int               // Base XP before multipliers

    // Computed: which intensity band is this?
    var intensityBand: IntensityBand {
        switch intensityLevel {
        case 1...2: return .low
        case 3:     return .medium
        default:    return .high
        }
    }

    init(
        id: UUID = UUID(),
        recommendedAction: String,
        intensityLevel: Int,
        timeSuitability: TimeSuitability,
        requiresPhoto: Bool = true,
        xpReward: Int
    ) {
        self.id = id
        self.recommendedAction = recommendedAction
        self.intensityLevel = intensityLevel
        self.timeSuitability = timeSuitability
        self.requiresPhoto = requiresPhoto
        self.xpReward = xpReward
    }
}

// Intensity band helper used by the XP engine
enum IntensityBand {
    case low, medium, high

    var baseXP: Int {
        switch self {
        case .low:    return 10
        case .medium: return 25
        case .high:   return 50
        }
    }

    var slugBonus: Int {         // Energy < 3
        switch self {
        case .low:    return 5
        case .medium: return 10
        case .high:   return 25
        }
    }

    var proofBonus: Int {        // Photo submitted
        switch self {
        case .low:    return 10
        case .medium: return 15
        case .high:   return 25
        }
    }
}
