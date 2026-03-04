import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.black, .indigo, .purple],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            TabView(selection: $selectedTab) {
                MoodCheckInView()
                    .tabItem { Label("Check In", systemImage: "bolt.fill") }
                    .tag(0)
                EvolutionGalleryView()
                    .tabItem { Label("Gallery", systemImage: "photo.on.rectangle.angled") }
                    .tag(1)
                DashboardView()
                    .tabItem { Label("Stats", systemImage: "chart.line.uptrend.xyaxis") }
                    .tag(2)
            }
            .tint(.purple)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(ModelContainer.previewContainer)
}
