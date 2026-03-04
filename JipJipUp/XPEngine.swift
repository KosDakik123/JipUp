import Foundation

struct XPEngine {

    static func calculate(
        action: Action,
        energyLevel: Int,
        photoSubmitted: Bool,
        preMood: MoodType,
        postMood: MoodType?
    ) -> XPResult {
        let band = action.intensityBand
        let base = band.baseXP
        let slug = energyLevel < 3 ? band.slugBonus : 0
        let proof = photoSubmitted ? band.proofBonus : 0
        let multiplier = vibeShiftMultiplier(from: preMood, to: postMood)
        let raw = Double(base + slug + proof) * multiplier
        let total = Int(raw.rounded())
        return XPResult(
            base: base,
            slugBonus: slug,
            proofBonus: proof,
            multiplier: multiplier,
            total: total,
            breakdown: buildBreakdown(base: base, slug: slug, proof: proof, multiplier: multiplier, total: total)
        )
    }

    static func vibeShiftMultiplier(from pre: MoodType, to post: MoodType?) -> Double {
        guard let post = post else { return 1.0 }
        let negative: Set<MoodType> = [.sad, .anxious, .stressed, .lowEnergy]
        let positive: Set<MoodType> = [.happy, .confident]
        return negative.contains(pre) && positive.contains(post) ? 1.2 : 1.0
    }

    static let streakFreezeCost: Int = 500

    static func canBuyFreeze(user: User) -> Bool {
        user.xp >= streakFreezeCost
    }

    static func level(for xp: Int) -> Int {
        Int(sqrt(Double(xp)) / 5)
    }

    static func xpForNextLevel(currentXP: Int) -> Int {
        let currentLevel = level(for: currentXP)
        let nextLevel = currentLevel + 1
        let xpNeeded = Int(pow(Double(nextLevel * 5), 2))
        return max(0, xpNeeded - currentXP)
    }

    private static func buildBreakdown(base: Int, slug: Int, proof: Int, multiplier: Double, total: Int) -> String {
        var parts: [String] = ["Base: \(base) XP"]
        if slug > 0       { parts.append("Slug Bonus: +\(slug) XP") }
        if proof > 0      { parts.append("Proof Bonus: +\(proof) XP") }
        if multiplier > 1 { parts.append("Vibe Shift: x\(multiplier)") }
        parts.append("Total: \(total) XP")
        return parts.joined(separator: "\n")
    }
}

struct XPResult {
    let base: Int
    let slugBonus: Int
    let proofBonus: Int
    let multiplier: Double
    let total: Int
    let breakdown: String
    var hadVibeShift: Bool  { multiplier > 1.0 }
    var hadSlugBonus: Bool  { slugBonus > 0 }
    var hadProofBonus: Bool { proofBonus > 0 }
}

extension XPResult: Identifiable {
    var id: Int { total }
}
