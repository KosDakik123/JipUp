import SwiftUI
import SwiftData

struct MoodCheckInView: View {
    @SwiftUI.Environment(\.modelContext) private var modelContext: ModelContext
    @StateObject private var suggester = ActionSuggester()

    @State private var selectedMood: MoodType = .happy
    @State private var energyLevel: Double = 5
    @State private var selectedLocation: UserLocation = .home
    @State private var showingSuggestion = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    VStack(spacing: 6) {
                        Text("How are you feeling?")
                            .font(.title2.bold())
                        Text("Be honest. We dare you to change it.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Mood").font(.headline).padding(.horizontal)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
                            ForEach(MoodType.allCases, id: \.self) { mood in
                                MoodButton(mood: mood, isSelected: selectedMood == mood) {
                                    selectedMood = mood
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Energy Level").font(.headline)
                            Spacer()
                            Text("\(Int(energyLevel)) / 10")
                                .font(.headline).bold()
                                .foregroundStyle(energyColor)
                        }
                        .padding(.horizontal)
                        Slider(value: $energyLevel, in: 1...10, step: 1)
                            .tint(energyColor)
                            .padding(.horizontal)
                        HStack {
                            Text("Drained")
                            Spacer()
                            Text("Charged")
                        }
                        .font(.caption).foregroundStyle(.secondary).padding(.horizontal)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Where are you?").font(.headline).padding(.horizontal)
                        HStack(spacing: 12) {
                            ForEach(UserLocation.allCases, id: \.self) { loc in
                                LocationButton(location: loc, isSelected: selectedLocation == loc) {
                                    selectedLocation = loc
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    Button {
                        submitCheckIn()
                    } label: {
                        HStack {
                            if suggester.isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "bolt.fill")
                                Text("Get My Challenge").bold()
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal)
                    .disabled(suggester.isLoading)
                }
                .padding(.bottom, 32)
            }
            .navigationTitle("Check In")
            .sheet(isPresented: $showingSuggestion) {
                if let suggestion = suggester.suggestion {
                    SuggestionView(
                        suggestion: suggestion,
                        preMood: selectedMood,
                        energyLevel: Int(energyLevel)
                    )
                }
            }
        }
    }

    private func submitCheckIn() {
        let entry = MoodEntry(
            moodType: selectedMood,
            energyLevel: Int(energyLevel),
            location: selectedLocation
        )
        modelContext.insert(entry)
        try? modelContext.save()
        Task {
            await suggester.fetchSuggestion(for: entry, recentHistory: [])
            await MainActor.run { showingSuggestion = true }
        }
    }

    private var energyColor: Color {
        switch Int(energyLevel) {
        case 1...3: return .red
        case 4...6: return .orange
        default:    return .green
        }
    }
}

struct MoodButton: View {
    let mood: MoodType
    let isSelected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(mood.emoji).font(.system(size: 32))
                Text(mood.rawValue.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.caption)
                    .foregroundStyle(isSelected ? .white : .primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? Color.purple : Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct LocationButton: View {
    let location: UserLocation
    let isSelected: Bool
    let action: () -> Void
    var icon: String {
        switch location {
        case .home:     return "house.fill"
        case .work:     return "briefcase.fill"
        case .outdoors: return "leaf.fill"
        case .transit:  return "tram.fill"
        }
    }
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title3)
                Text(location.rawValue.capitalized).font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .foregroundStyle(isSelected ? .white : .primary)
            .background(isSelected ? Color.purple : Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

#Preview {
    MoodCheckInView()
        .modelContainer(ModelContainer.previewContainer)
}
