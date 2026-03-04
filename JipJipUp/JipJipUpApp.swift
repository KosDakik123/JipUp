import SwiftUI
import SwiftData
import FirebaseCore
import GoogleSignIn

@main
struct JipJipUpApp: App {

    init() {
        if FirebaseApp.app() == nil {
                FirebaseApp.configure()
            }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .onOpenURL { url in
                    GIDSignIn.sharedInstance.handle(url)
                }
        }
        .modelContainer(ModelContainer.appContainer)
    }
}

struct RootView: View {
    @AppStorage("currentUserId") private var currentUserId: String?

    var body: some View {
        if currentUserId == nil {
            AuthView()
        } else {
            ContentView()
        }
    }
}
