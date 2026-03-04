//
//  Actionhistory.swift
//  JipJipUp
//
//  Created by 42 on 03.03.26.
//

import Foundation
import SwiftData

enum ActionStatus: String, Codable, CaseIterable {
    case suggested  = "suggested"
    case accepted   = "accepted"
    case completed  = "completed"
    case skipped    = "skipped"
}

@available(macOS 14, *)
@Model
final class ActionHistory {
    @Attribute(.unique) var id: UUID
    var status: ActionStatus
    var proofPhotoURL: String?          // URL to BeReal-style snap
    var userRejectionReason: String?    // e.g. "Too tired"
    var moodPostAction: MoodType?       // Did the action actually help?
    var xpEarned: Int
    var createdAt: Date

    // Relationships
    var user: User?
    var action: Action?

    // MARK: — Computed: was there a Vibe Shift?
    /// Pass in the mood BEFORE the action to evaluate improvement
    func vibeShiftMultiplier(from preMood: MoodType) -> Double {
        guard let post = moodPostAction else { return 1.0 }
        let improved = vibeImproved(from: preMood, to: post)
        return improved ? 1.2 : 1.0
    }

    /// Simple positive-mood upgrade check
    private func vibeImproved(from pre: MoodType, to post: MoodType) -> Bool {
        let positiveSet: Set<MoodType> = [.happy, .confident]
        let negativeSet: Set<MoodType> = [.sad, .anxious, .stressed, .lowEnergy]
        return negativeSet.contains(pre) && positiveSet.contains(post)
    }

    init(
        id: UUID = UUID(),
        status: ActionStatus = .suggested,
        proofPhotoURL: String? = nil,
        userRejectionReason: String? = nil,
        moodPostAction: MoodType? = nil,
        xpEarned: Int = 0,
        createdAt: Date = Date(),
        user: User? = nil,
        action: Action? = nil
    ) {
        self.id = id
        self.status = status
        self.proofPhotoURL = proofPhotoURL
        self.userRejectionReason = userRejectionReason
        self.moodPostAction = moodPostAction
        self.xpEarned = xpEarned
        self.createdAt = createdAt
        self.user = user
        self.action = action
    }
}
