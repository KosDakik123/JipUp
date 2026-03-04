import Foundation
import Combine

struct SuggestedAction: Codable, Sendable {
    let actionTitle: String
    let challengeType: String
    let potentialXP: Int

    enum CodingKeys: String, CodingKey {
        case actionTitle   = "action_title"
        case challengeType = "challenge_type"
        case potentialXP   = "potential_xp"
    }
}

final class ActionSuggester: ObservableObject {
    var objectWillChange: ObservableObjectPublisher
    

    @Published var suggestion: SuggestedAction?
    @Published var isLoading: Bool
    @Published var errorMessage: String?

    // Get your free key at: https://aistudio.google.com/app/apikey
    private let geminiKey = "AIzaSyBcEwMVgaXJCeu8gOYWtkoceCgH5jTa48I"

    init() {
        self.objectWillChange = ObservableObjectPublisher()  // add this line
        self.suggestion = nil
        self.isLoading = false
        self.errorMessage = nil
    }

    func fetchSuggestion(for entry: MoodEntry, recentHistory: [ActionHistory]) async {
        await MainActor.run {
            self.isLoading = true
            self.errorMessage = nil
        }

        let prompt = """
        You are a life coach app. Based on this mood check-in, suggest ONE action challenge.
        
        Mood: \(entry.moodType.rawValue)
        Energy level: \(entry.energyLevel)/10
        Location: \(entry.location.rawValue)
        Time of day: \(TimeSuitability.current.rawValue)
        
        Respond ONLY with valid JSON in this exact format, nothing else:
        {
          "action_title": "A specific, actionable challenge in one sentence",
          "challenge_type": "Micro-habit or Breakthrough or Reflection or Grounding or Connection",
          "potential_xp": 25
        }
        
        Rules:
        - If energy < 4, suggest a Micro-habit (potential_xp 10-25)
        - If energy >= 7, suggest a Breakthrough (potential_xp 40-50)
        - Otherwise suggest Reflection or Grounding (potential_xp 20-35)
        - Be specific and encouraging
        """

        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=\(geminiKey)")!

        let body: [String: Any] = [
            "contents": [
                ["parts": [["text": prompt]]]
            ],
            "generationConfig": [
                "temperature": 0.7,
                "maxOutputTokens": 200
            ]
        ]

        guard !geminiKey.contains("YOUR_GEMINI"),
              let httpBody = try? JSONSerialization.data(withJSONObject: body) else {
            let fallback = localFallback(for: entry)
            await MainActor.run {
                self.suggestion = fallback
                self.isLoading = false
            }
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = httpBody
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            let (data, _) = try await URLSession.shared.data(for: request)

            // Parse Gemini response structure
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let candidates = json["candidates"] as? [[String: Any]],
               let content = candidates.first?["content"] as? [String: Any],
               let parts = content["parts"] as? [[String: Any]],
               let text = parts.first?["text"] as? String {

                // Clean the text and parse our JSON
                let cleaned = text
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "```json", with: "")
                    .replacingOccurrences(of: "```", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                if let jsonData = cleaned.data(using: .utf8),
                   let decoded = try? JSONDecoder().decode(SuggestedAction.self, from: jsonData) {
                    await MainActor.run {
                        self.suggestion = decoded
                        self.isLoading = false
                    }
                    return
                }
            }
            // If parsing failed, use fallback
            throw URLError(.cannotParseResponse)

        } catch {
            let fallback = localFallback(for: entry)
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.suggestion = fallback
                self.isLoading = false
            }
        }
    }

    func localFallback(for entry: MoodEntry) -> SuggestedAction {
        let isLowEnergy = entry.energyLevel < 4
        switch entry.moodType {
        case .anxious:
            return SuggestedAction(actionTitle: "Step outside and take 5 slow deep breaths.", challengeType: isLowEnergy ? "Micro-habit" : "Grounding", potentialXP: isLowEnergy ? 15 : 25)
        case .lowEnergy:
            return SuggestedAction(actionTitle: "Drink a full glass of water and stretch for 2 minutes.", challengeType: "Micro-habit", potentialXP: 15)
        case .sad:
            return SuggestedAction(actionTitle: "Write down 3 things that went okay today.", challengeType: "Reflection", potentialXP: 20)
        case .stressed:
            return SuggestedAction(actionTitle: "Close your laptop for 10 minutes and go for a short walk.", challengeType: isLowEnergy ? "Micro-habit" : "Breakthrough", potentialXP: isLowEnergy ? 20 : 35)
        case .confident:
            return SuggestedAction(actionTitle: "Tackle the one task you have been avoiding all week.", challengeType: "Breakthrough", potentialXP: 50)
        case .happy:
            return SuggestedAction(actionTitle: "Share your energy - send an encouraging message to someone.", challengeType: "Connection", potentialXP: 30)
        }
    }
}
