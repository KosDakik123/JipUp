import SwiftUI
import SwiftData
import PhotosUI
import WidgetKit

struct SuggestionView: View {
    @SwiftUI.Environment(\.modelContext) private var modelContext: ModelContext
    @SwiftUI.Environment(\.dismiss) private var dismiss: DismissAction
    @Query private var users: [User]
    @SwiftUI.AppStorage("currentUserId") private var currentUserId: String?

    let suggestion: SuggestedAction
    let preMood: MoodType
    let energyLevel: Int

    @State private var postMood: MoodType? = nil
    @State private var photoItem: PhotosPickerItem? = nil
    @State private var photoData: Data? = nil
    @State private var xpResult: XPResult? = nil
    @State private var rejectionReason = ""
    @State private var showingSkipSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    VStack(spacing: 12) {
                        Text("Your Challenge")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                        Text(suggestion.actionTitle)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)
                        HStack(spacing: 16) {
                            Label(suggestion.challengeType, systemImage: "tag.fill")
                                .font(.caption)
                            Label("\(suggestion.potentialXP) XP", systemImage: "star.fill")
                                .font(.caption)
                                .foregroundStyle(.purple)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Snap the Proof")
                            .font(.headline)
                            .padding(.horizontal)
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color(.systemGray6))
                                    .frame(height: 160)
                                if let data = photoData, let uiImage = UIImage(data: data) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(height: 160)
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                } else {
                                    VStack(spacing: 8) {
                                        Image(systemName: "camera.fill")
                                            .font(.largeTitle)
                                            .foregroundStyle(.purple)
                                        Text("Tap to add proof photo")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        .onChange(of: photoItem) { _, newItem in
                            Task { photoData = try? await newItem?.loadTransferable(type: Data.self) }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("How do you feel now?")
                            .font(.headline)
                            .padding(.horizontal)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                            ForEach(MoodType.allCases, id: \.self) { mood in
                                Button { postMood = mood } label: {
                                    VStack(spacing: 4) {
                                        Text(mood.emoji).font(.title2)
                                        Text(mood.rawValue
                                            .replacingOccurrences(of: "_", with: " ")
                                            .capitalized)
                                            .font(.caption)
                                            .foregroundStyle(postMood == mood ? .white : .primary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(postMood == mood ? Color.purple : Color(.systemGray6))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    VStack(spacing: 12) {
                        Button { completeChallenge() } label: {
                            Label("I Did It! Claim XP", systemImage: "checkmark.seal.fill")
                                .bold()
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.purple)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .padding(.horizontal)
                        Button { showingSkipSheet = true } label: {
                            Text("Skip this one").foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.bottom, 32)
            }
            .navigationTitle("Your Challenge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(item: $xpResult) { result in
                XPResultView(result: result, onDismiss: { dismiss() })
            }
            .sheet(isPresented: $showingSkipSheet) {
                SkipReasonView(reason: $rejectionReason) {
                    saveSkip()
                    showingSkipSheet = false
                    dismiss()
                }
            }
        }
    }

    private func completeChallenge() {
        let hasPhoto = photoData != nil
        let action = Action(
            recommendedAction: suggestion.actionTitle,
            intensityLevel: suggestion.potentialXP > 40 ? 5 : suggestion.potentialXP > 20 ? 3 : 1,
            timeSuitability: TimeSuitability.current,
            requiresPhoto: true,
            xpReward: suggestion.potentialXP
        )
        modelContext.insert(action)
        let result = XPEngine.calculate(
            action: action,
            energyLevel: energyLevel,
            photoSubmitted: hasPhoto,
            preMood: preMood,
            postMood: postMood
        )
        let user = getOrCreateUser()
        let historyEntry = ActionHistory(
            status: .completed,
            proofPhotoURL: hasPhoto ? "local://proof" : nil,
            moodPostAction: postMood,
            xpEarned: result.total,
            user: user,
            action: action
        )
        modelContext.insert(historyEntry)
        user.xp += result.total
        user.lastLogin = Date()
        try? modelContext.save()
        WidgetDataStore.update(
            xp: user.xp,
            level: user.level,
            username: user.username,
            moodEmoji: (postMood ?? preMood).emoji
        )
        xpResult = result
    }

    private func saveSkip() {
        let action = Action(
            recommendedAction: suggestion.actionTitle,
            intensityLevel: 1,
            timeSuitability: TimeSuitability.current,
            requiresPhoto: false,
            xpReward: 0
        )
        modelContext.insert(action)
        let historyEntry = ActionHistory(
            status: .skipped,
            userRejectionReason: rejectionReason.isEmpty ? nil : rejectionReason,
            xpEarned: 0,
            user: getOrCreateUser(),
            action: action
        )
        modelContext.insert(historyEntry)
        try? modelContext.save()
    }

    private func getOrCreateUser() -> User {
        if let idString = currentUserId,
           let uuid = UUID(uuidString: idString),
           let existing = users.first(where: { $0.id == uuid }) {
            return existing
        }
        if let existingAny = users.first { return existingAny }
        let newUser = User(username: "You")
        modelContext.insert(newUser)
        return newUser
    }
}

// MARK: - XP Result View
struct XPResultView: View {
    let result: XPResult
    let onDismiss: () -> Void
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(result.hadVibeShift ? "Vibe Shift!" : "XP Earned!")
                .font(.largeTitle.bold())
            Text("+\(result.total) XP")
                .font(.system(size: 60, weight: .black))
                .foregroundStyle(.purple)
            Text(result.breakdown)
                .font(.system(.body, design: .monospaced))
                .padding()
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
            Button("Keep Going") { onDismiss() }
                .bold()
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.purple)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)
            Spacer()
        }
    }
}

// MARK: - Skip Reason View
struct SkipReasonView: View {
    @Binding var reason: String
    @SwiftUI.Environment(\.dismiss) private var dismiss: DismissAction
    let onSkip: () -> Void
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("What is holding you back?")
                    .font(.title3.bold())
                TextField("e.g. Too tired...", text: $reason, axis: .vertical)
                    .lineLimit(3...5)
                    .padding()
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
                Button("Skip Challenge") { onSkip(); dismiss() }
                    .foregroundStyle(.red)
                Spacer()
            }
            .padding(.top, 24)
            .navigationTitle("Skip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
