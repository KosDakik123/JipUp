import SwiftUI
import SwiftData
import AuthenticationServices
import FirebaseAuth
import FirebaseCore
import GoogleSignIn
import CryptoKit

// MARK: - Nonce helpers
private func randomNonceString(length: Int = 32) -> String {
    var randomBytes = [UInt8](repeating: 0, count: length)
    _ = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)
    let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
    return String(randomBytes.map { charset[Int($0) % charset.count] })
}

private func sha256(_ input: String) -> String {
    SHA256.hash(data: Data(input.utf8))
        .compactMap { String(format: "%02x", $0) }
        .joined()
}

struct AuthView: View {
    @SwiftUI.Environment(\.modelContext) private var modelContext: ModelContext
    @SwiftUI.AppStorage("currentUserId") private var currentUserId: String?

    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var currentNonce: String?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.purple.opacity(0.9), .indigo, .black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 32) {
                Spacer()

                VStack(spacing: 16) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.white)
                    Text("JipJipUp")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Turn tiny actions into a resilience superpower.")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                VStack(spacing: 12) {
                    Text("Sign in to sync your progress across devices.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)

                    SignInWithAppleButton(.signIn) { request in
                        let nonce = randomNonceString()
                        currentNonce = nonce
                        request.requestedScopes = [.fullName, .email]
                        request.nonce = sha256(nonce)
                        isProcessing = true
                    } onCompletion: { result in
                        handleAppleSignIn(result)
                    }
                    .signInWithAppleButtonStyle(.white)
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    Button { handleGoogleSignIn() } label: {
                        HStack {
                            Image(systemName: "g.circle.fill")
                            Text("Continue with Google").fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(.white.opacity(0.15))
                        .foregroundStyle(.white)
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.3), lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button("Continue as Guest") { createGuestUser() }
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.6))
                }
                .padding()
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .padding(.horizontal)

                if isProcessing {
                    ProgressView("Signing you in...")
                        .tint(.white).foregroundStyle(.white)
                }
                if let error = errorMessage {
                    Text(error)
                        .font(.footnote).foregroundStyle(.red.opacity(0.9))
                        .multilineTextAlignment(.center).padding(.horizontal)
                }

                Spacer()

                Text("We only use your account to keep your progress in sync.")
                    .font(.caption).foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center).padding(.horizontal).padding(.bottom, 12)
            }
        }
    }

    private func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let token = String(data: tokenData, encoding: .utf8),
                  let nonce = currentNonce else {
                isProcessing = false
                errorMessage = "Failed to get Apple credentials."
                return
            }
            let firebaseCredential = OAuthProvider.appleCredential(
                withIDToken: token,
                rawNonce: nonce,
                fullName: credential.fullName
            )
            Auth.auth().signIn(with: firebaseCredential) { result, error in
                isProcessing = false
                if let error = error { errorMessage = error.localizedDescription; return }
                if let user = result?.user {
                    saveUser(
                        uid: user.uid,
                        name: user.displayName ?? credential.fullName?.givenName ?? "You",
                        provider: "apple"
                    )
                }
            }
        case .failure(let error):
            isProcessing = false
            errorMessage = error.localizedDescription
        }
    }

    private func handleGoogleSignIn() {
        isProcessing = true
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            errorMessage = "Firebase not configured."
            isProcessing = false
            return
        }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else {
            errorMessage = "Cannot find root view controller."
            isProcessing = false
            return
        }
        GIDSignIn.sharedInstance.signIn(withPresenting: rootVC) { result, error in
            isProcessing = false
            if let error = error { errorMessage = error.localizedDescription; return }
            guard let user = result?.user, let idToken = user.idToken?.tokenString else {
                errorMessage = "Failed to get Google credentials."
                return
            }
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: user.accessToken.tokenString
            )
            Auth.auth().signIn(with: credential) { result, error in
                if let error = error { errorMessage = error.localizedDescription; return }
                if let firebaseUser = result?.user {
                    saveUser(uid: firebaseUser.uid, name: firebaseUser.displayName ?? "You", provider: "google")
                }
            }
        }
    }

    private func saveUser(uid: String, name: String, provider: String) {
        let user = User(username: name, authProvider: provider, authIdentifier: uid)
        modelContext.insert(user)
        try? modelContext.save()
        currentUserId = user.id.uuidString
    }

    private func createGuestUser() {
        let user = User(username: "Guest")
        modelContext.insert(user)
        try? modelContext.save()
        currentUserId = user.id.uuidString
    }
}
