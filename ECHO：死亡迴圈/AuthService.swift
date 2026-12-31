import Foundation
import Observation
import FirebaseAuth

/// 集中管理 Firebase Authentication，讓 SwiftUI 畫面不直接依賴 Firebase API。
@MainActor
@Observable
final class AuthService {
    private(set) var userID: String?
    private(set) var email: String?
    private(set) var isWorking = false
    private(set) var errorMessage: String?
    private var listener: AuthStateDidChangeListenerHandle?

    var isAuthenticated: Bool { userID != nil }

    init() {
        listener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.userID = user?.uid
                self?.email = user?.email
            }
        }
    }

    func signIn(email: String, password: String) async {
        await perform {
            _ = try await Auth.auth().signIn(withEmail: email, password: password)
        }
    }

    func register(email: String, password: String) async {
        await perform {
            _ = try await Auth.auth().createUser(withEmail: email, password: password)
        }
    }

    func signOut() {
        do {
            try Auth.auth().signOut()
            errorMessage = nil
        } catch {
            errorMessage = localizedMessage(for: error)
        }
    }

    func clearError() {
        errorMessage = nil
    }

    private func perform(_ operation: () async throws -> Void) async {
        guard !isWorking else { return }
        isWorking = true
        errorMessage = nil
        do {
            try await operation()
        } catch {
            errorMessage = localizedMessage(for: error)
        }
        isWorking = false
    }

    private func localizedMessage(for error: Error) -> String {
        let code = AuthErrorCode(rawValue: (error as NSError).code)
        switch code {
        case .invalidEmail:
            return "電子郵件格式不正確。".localized
        case .weakPassword:
            return "密碼強度不足，請至少輸入 6 個字元。".localized
        case .emailAlreadyInUse:
            return "這個電子郵件已經註冊。".localized
        case .wrongPassword, .invalidCredential:
            return "電子郵件或密碼不正確。".localized
        case .networkError:
            return "網路連線失敗，請稍後再試。".localized
        case .tooManyRequests:
            return "嘗試次數過多，請稍後再試。".localized
        default:
            return error.localizedDescription
        }
    }
}
