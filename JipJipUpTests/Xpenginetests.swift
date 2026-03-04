import Testing
@testable import JipJipUp

@Suite("XP Engine Tests")
struct XPEngineTests {

    // Helper — makes a dummy Action
    func makeAction(intensity: Int, requiresPhoto: Bool = true) -> Action {
        Action(
            recommendedAction: "Test action",
            intensityLevel: intensity,
            timeSuitability: .morning,
            requiresPhoto: requiresPhoto,
            xpReward: 0
        )
    }

    // MARK: — Base XP

    @Test("Low intensity gives 10 base XP")
    func lowIntensityBase() {
        let action = makeAction(intensity: 1)
        let result = XPEngine.calculate(
            action: action,
            energyLevel: 5,
            photoSubmitted: false,
            preMood: .happy,
            postMood: nil
        )
        #expect(result.base == 10)
        #expect(result.total == 10)
    }

    @Test("Medium intensity gives 25 base XP")
    func mediumIntensityBase() {
        let action = makeAction(intensity: 3)
        let result = XPEngine.calculate(
            action: action,
            energyLevel: 5,
            photoSubmitted: false,
            preMood: .happy,
            postMood: nil
        )
        #expect(result.base == 25)
        #expect(result.total == 25)
    }

    @Test("High intensity gives 50 base XP")
    func highIntensityBase() {
        let action = makeAction(intensity: 5)
        let result = XPEngine.calculate(
            action: action,
            energyLevel: 5,
            photoSubmitted: false,
            preMood: .happy,
            postMood: nil
        )
        #expect(result.base == 50)
        #expect(result.total == 50)
    }

    // MARK: — Slug Bonus

    @Test("Slug bonus applied when energy < 3")
    func slugBonusApplied() {
        let action = makeAction(intensity: 3)
        let result = XPEngine.calculate(
            action: action,
            energyLevel: 2,         // < 3 triggers slug bonus
            photoSubmitted: false,
            preMood: .lowEnergy,
            postMood: nil
        )
        #expect(result.slugBonus == 10)
        #expect(result.hadSlugBonus == true)
        #expect(result.total == 35)  // 25 + 10
    }

    @Test("Slug bonus NOT applied when energy >= 3")
    func slugBonusNotApplied() {
        let action = makeAction(intensity: 3)
        let result = XPEngine.calculate(
            action: action,
            energyLevel: 3,
            photoSubmitted: false,
            preMood: .happy,
            postMood: nil
        )
        #expect(result.slugBonus == 0)
        #expect(result.hadSlugBonus == false)
    }

    // MARK: — Proof Bonus

    @Test("Proof bonus applied when photo submitted")
    func proofBonusApplied() {
        let action = makeAction(intensity: 1)
        let result = XPEngine.calculate(
            action: action,
            energyLevel: 5,
            photoSubmitted: true,
            preMood: .happy,
            postMood: nil
        )
        #expect(result.proofBonus == 10)
        #expect(result.hadProofBonus == true)
        #expect(result.total == 20) // 10 + 10
    }

    // MARK: — Vibe Shift Multiplier

    @Test("Vibe shift multiplier 1.2x on sad to confident")
    func vibeShiftSadToConfident() {
        let action = makeAction(intensity: 3)
        let result = XPEngine.calculate(
            action: action,
            energyLevel: 5,
            photoSubmitted: false,
            preMood: .sad,
            postMood: .confident
        )
        #expect(result.multiplier == 1.2)
        #expect(result.hadVibeShift == true)
        #expect(result.total == 30) // 25 * 1.2 = 30
    }

    @Test("No vibe shift when mood stays the same")
    func noVibeShift() {
        let result = XPEngine.vibeShiftMultiplier(from: .happy, to: .happy)
        #expect(result == 1.0)
    }

    @Test("No vibe shift when post mood is nil")
    func noVibeShiftNilPost() {
        let result = XPEngine.vibeShiftMultiplier(from: .sad, to: nil)
        #expect(result == 1.0)
    }

    // MARK: — Full Formula

    @Test("Full XP formula: medium + slug + proof + vibe shift")
    func fullFormula() {
        let action = makeAction(intensity: 3)
        let result = XPEngine.calculate(
            action: action,
            energyLevel: 2,         // slug bonus
            photoSubmitted: true,   // proof bonus
            preMood: .sad,
            postMood: .happy        // vibe shift
        )
        // (25 + 10 + 15) * 1.2 = 50 * 1.2 = 60
        #expect(result.total == 60)
    }

    // MARK: — Level Calculation

    @Test("Level 0 at 0 XP")
    func levelZero() {
        #expect(XPEngine.level(for: 0) == 0)
    }

    @Test("Level increases with XP")
    func levelIncreases() {
        #expect(XPEngine.level(for: 100) > XPEngine.level(for: 0))
    }

    // MARK: — Streak Freeze

    @Test("Can buy freeze with enough XP")
    func canBuyFreeze() {
        let user = User(username: "TestUser", xp: 600)
        #expect(XPEngine.canBuyFreeze(user: user) == true)
    }

    @Test("Cannot buy freeze with insufficient XP")
    func cannotBuyFreeze() {
        let user = User(username: "TestUser", xp: 499)
        #expect(XPEngine.canBuyFreeze(user: user) == false)
    }
}
