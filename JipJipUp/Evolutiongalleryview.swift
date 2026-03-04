//
//  Evolutiongalleryview.swift
//  JipJipUp
//
//  Created by 42 on 03.03.26.
//

import SwiftUI
import SwiftData

struct EvolutionGalleryView: View {
    @Query private var history: [ActionHistory]
    @State private var filterMood: MoodType? = nil

    private var filtered: [ActionHistory] {
        history
            .filter { $0.proofPhotoURL != nil }
            .filter { item in
                guard let mood = filterMood else { return true }
                return item.user?.moodEntries.last?.moodType == mood
            }
            .sorted { $0.createdAt > $1.createdAt }
    }

    let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 3)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                // MARK: — Mood Filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        FilterChip(label: "All", isSelected: filterMood == nil) {
                            filterMood = nil
                        }
                        ForEach(MoodType.allCases, id: \.self) { mood in
                            FilterChip(
                                label: "\(mood.emoji) \(mood.rawValue.replacingOccurrences(of: "_", with: " ").capitalized)",
                                isSelected: filterMood == mood
                            ) {
                                filterMood = mood
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 12)
                }

                if filtered.isEmpty {
                    // MARK: — Empty State
                    VStack(spacing: 16) {
                        Spacer()
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 60))
                            .foregroundStyle(.purple.opacity(0.5))
                        Text("No snaps yet")
                            .font(.title3.bold())
                        Text("Complete challenges with photo proof\nto build your resilience gallery.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding()
                } else {
                    // MARK: — Photo Grid
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 3) {
                            ForEach(filtered) { entry in
                                GalleryCell(history: entry)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Evolution Gallery")
        }
    }
}

// MARK: — Gallery Cell
struct GalleryCell: View {
    let history: ActionHistory

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Placeholder — replace with Kingfisher once backend is live
            RoundedRectangle(cornerRadius: 0)
                .fill(Color(.systemGray5))
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(systemName: "photo.fill")
                        .foregroundStyle(.secondary)
                }

            if let mood = history.moodPostAction {
                Text(mood.emoji)
                    .font(.caption)
                    .padding(4)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .padding(4)
            }
        }
    }
}

// MARK: — Filter Chip
struct FilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.purple : Color(.systemGray6))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
    }
}

#Preview {
    EvolutionGalleryView()
        .modelContainer(ModelContainer.previewContainer)
}
