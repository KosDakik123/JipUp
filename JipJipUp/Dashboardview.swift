import SwiftUI
import SwiftData
import Charts
import FirebaseAuth

struct DashboardView: View {
    @Query private var users: [User]
    @Query private var history: [ActionHistory]
    @Query private var moodEntries: [MoodEntry]
    @State private var showingProfile = false

    private var user: User? { users.first }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let user = user {
                        ProfileHeaderView(user: user)
                        XPProgressView(user: user)
                        ResilienceScoreView(history: history)
                        ActivityHistoryView(history: history)
                        MoodChartView(entries: moodEntries)
                    } else {
                        VStack(spacing: 16) {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .font(.system(size: 60)).foregroundStyle(.purple)
                            Text("Complete your first check-in to start tracking!")
                                .multilineTextAlignment(.center).foregroundStyle(.secondary)
                        }
                        .padding(.top, 60)
                    }
                }
                .padding()
            }
            .navigationTitle("Stats")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.purple)
                    }
                }
            }
            .sheet(isPresented: $showingProfile) {
                ProfileView(user: user)
            }
        }
    }
}

// MARK: - Profile Header
struct ProfileHeaderView: View {
    let user: User
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(Color.purple.opacity(0.2)).frame(width: 60, height: 60)
                Text(user.level > 0 ? "\(user.level)" : "⚡")
                    .font(.title.bold()).foregroundStyle(.purple)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(user.username).font(.title3.bold())
                Text("Level \(user.level)  •  \(user.xp) XP total")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(spacing: 2) {
                Text("🧊").font(.title2)
                Text("\(user.freezeTokens) freezes")
                    .font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - XP Progress Bar
struct XPProgressView: View {
    let user: User
    private var nextLevel: Int { user.level + 1 }
    private var xpToNext: Int { XPEngine.xpForNextLevel(currentXP: user.xp) }
    private var progress: Double {
        let needed = Int(pow(Double(nextLevel * 5), 2))
        let current = Int(pow(Double(user.level * 5), 2))
        let range = max(needed - current, 1)
        let earned = user.xp - current
        return min(max(Double(earned) / Double(range), 0), 1.0)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Level \(user.level) → \(nextLevel)").font(.headline)
                Spacer()
                Text("\(xpToNext) XP to go").font(.caption).foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8).fill(Color(.systemGray5)).frame(height: 14)
                    RoundedRectangle(cornerRadius: 8).fill(Color.purple)
                        .frame(width: geo.size.width * progress, height: 14)
                        .animation(.spring(), value: progress)
                }
            }
            .frame(height: 14)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Resilience Score
struct ResilienceScoreView: View {
    let history: [ActionHistory]
    private var completed: Int { history.filter { $0.status == .completed }.count }
    private var total: Int { history.filter { $0.status != .suggested }.count }
    private var score: Int { total > 0 ? Int(Double(completed) / Double(total) * 100) : 0 }
    private var totalXP: Int { history.reduce(0) { $0 + $1.xpEarned } }

    var body: some View {
        HStack {
            StatBox(value: "\(score)%", label: "Resilience")
            Divider().frame(height: 50)
            StatBox(value: "\(completed)", label: "Completed")
            Divider().frame(height: 50)
            StatBox(value: "\(totalXP)", label: "Total XP")
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct StatBox: View {
    let value: String
    let label: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 32, weight: .black)).foregroundStyle(.purple)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Activity History
struct ActivityHistoryView: View {
    let history: [ActionHistory]
    private var recent: [ActionHistory] {
        history.sorted { $0.createdAt > $1.createdAt }.prefix(10).map { $0 }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Activity").font(.headline)
            if recent.isEmpty {
                Text("No activity yet — complete your first challenge!")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center).padding()
            } else {
                ForEach(recent) { entry in
                    HStack(spacing: 12) {
                        Image(systemName: entry.status == .completed ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(entry.status == .completed ? .green : .red)
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.action?.recommendedAction ?? "Challenge")
                                .font(.subheadline).lineLimit(1)
                            Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if entry.xpEarned > 0 {
                            Text("+\(entry.xpEarned) XP")
                                .font(.caption.bold()).foregroundStyle(.purple)
                        }
                    }
                    .padding(.vertical, 4)
                    Divider()
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Mood Chart (fixed)
struct MoodChartView: View {
    let entries: [MoodEntry]
    private var recent: [MoodEntry] {
        entries.sorted { $0.timestamp < $1.timestamp }.suffix(7).map { $0 }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Energy This Week").font(.headline)
            if recent.isEmpty {
                Text("No check-ins yet!")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center).padding()
            } else {
                Chart(recent) { entry in
                    LineMark(
                        x: .value("Day", entry.timestamp, unit: .day),
                        y: .value("Energy", entry.energyLevel)
                    )
                    .foregroundStyle(Color.purple)
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Day", entry.timestamp, unit: .day),
                        y: .value("Energy", entry.energyLevel)
                    )
                    .foregroundStyle(Color.purple)
                    .annotation(position: .top) {
                        Text(entry.moodType.emoji).font(.caption)
                    }
                }
                .chartYScale(domain: 1...10)
                .chartYAxis {
                    AxisMarks(values: [1, 3, 5, 7, 10]) { value in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                    }
                }
                .frame(height: 180)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Profile / Account View
struct ProfileView: View {
    let user: User?
    @SwiftUI.AppStorage("currentUserId") private var currentUserId: String?
    @SwiftUI.Environment(\.dismiss) private var dismiss: DismissAction
    @SwiftUI.Environment(\.modelContext) private var modelContext: ModelContext
    @State private var showingLogoutConfirm = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        ZStack {
                            Circle().fill(Color.purple.opacity(0.2)).frame(width: 60, height: 60)
                            Text(user != nil ? (user!.level > 0 ? "\(user!.level)" : "⚡") : "⚡")
                                .font(.title.bold()).foregroundStyle(.purple)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(user?.username ?? "Guest").font(.title3.bold())
                            Text("Level \(user?.level ?? 0)  •  \(user?.xp ?? 0) XP")
                                .font(.subheadline).foregroundStyle(.secondary)
                            if let provider = user?.authProvider {
                                Text("Signed in with \(provider.capitalized)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("Stats") {
                    LabeledContent("Total XP", value: "\(user?.xp ?? 0)")
                    LabeledContent("Level", value: "\(user?.level ?? 0)")
                    LabeledContent("Freeze Tokens", value: "\(user?.freezeTokens ?? 0)")
                }

                Section {
                    Button(role: .destructive) {
                        showingLogoutConfirm = true
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Sign Out", isPresented: $showingLogoutConfirm) {
                Button("Sign Out", role: .destructive) {
                    signOut()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your progress is saved locally. You can sign back in anytime.")
            }
        }
    }

    private func signOut() {
        try? Auth.auth().signOut()
        currentUserId = nil
        dismiss()
    }
}

#Preview {
    DashboardView()
        .modelContainer(ModelContainer.previewContainer)
}
