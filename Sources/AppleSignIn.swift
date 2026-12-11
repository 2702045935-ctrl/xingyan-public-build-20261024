import AuthenticationServices
import CryptoKit
import Security
import SwiftUI
import UIKit

@MainActor
final class AppleSignInCoordinator: NSObject, ObservableObject {
    @Published private(set) var busy = false

    private var rawNonce = ""
    private var completion: ((Result<User, Error>) -> Void)?

    func start(completion: @escaping (Result<User, Error>) -> Void) {
        guard !busy else { return }
        self.completion = completion
        busy = true
        rawNonce = Self.randomNonceString()

        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(rawNonce)

        let controller = ASAuthorizationController(
            authorizationRequests: [request]
        )
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }

    private func finish(_ result: Result<User, Error>) {
        busy = false
        rawNonce = ""
        let callback = completion
        completion = nil
        callback?(result)
    }

    private static func randomNonceString(length: Int = 32) -> String {
        let charset = Array(
            "0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._"
        )
        var random = [UInt8](repeating: 0, count: length)
        let status = SecRandomCopyBytes(
            kSecRandomDefault,
            random.count,
            &random
        )
        if status != errSecSuccess {
            return UUID().uuidString.replacingOccurrences(of: "-", with: "")
        }
        return String(random.map { charset[Int($0) % charset.count] })
    }

    private static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}

extension AppleSignInCoordinator: ASAuthorizationControllerDelegate {
    nonisolated func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        Task { @MainActor in
            guard let credential =
                    authorization.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let identityToken = String(data: tokenData, encoding: .utf8) else {
                finish(.failure(APIError.message("Apple 没有返回身份令牌")))
                return
            }
            let fullName = [credential.fullName?.givenName,
                            credential.fullName?.familyName]
                .compactMap { $0 }
                .filter { !$0.isEmpty }
                .joined(separator: " ")
            do {
                let user = try await API.shared.loginWithApple(
                    identityToken: identityToken,
                    rawNonce: rawNonce,
                    fullName: fullName
                )
                finish(.success(user))
            } catch {
                finish(.failure(error))
            }
        }
    }

    nonisolated func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        Task { @MainActor in
            if let authorizationError = error as? ASAuthorizationError,
               authorizationError.code == .canceled {
                finish(.failure(CancellationError()))
            } else {
                finish(.failure(error))
            }
        }
    }
}

extension AppleSignInCoordinator: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(
        for controller: ASAuthorizationController
    ) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        return scenes
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
            ?? scenes.first?.windows.first
            ?? UIWindow()
    }
}
