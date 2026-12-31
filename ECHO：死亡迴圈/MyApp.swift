import SwiftUI
import SwiftData
import TipKit
#if canImport(FirebaseCore)
import FirebaseCore
#endif
#if canImport(FirebaseAppCheck)
import FirebaseAppCheck
#endif

@main
struct ECHOApp: App {
    @State private var languageManager = LanguageManager.shared

    init() {
        do {
            if UserDefaults.standard.bool(forKey: GameTips.resetRequestedKey) {
                try Tips.resetDatastore()
                UserDefaults.standard.set(false, forKey: GameTips.resetRequestedKey)
            }
            try Tips.configure([.displayFrequency(.immediate)])
        } catch {
            print("TipKit configuration failed: \(error.localizedDescription)")
        }
        #if canImport(FirebaseCore)
        if FirebaseApp.app() == nil {
            #if DEBUG && canImport(FirebaseAppCheck)
            // 模擬器無法使用 App Attest，開發階段改用 Firebase Debug Provider。
            // Token 只會印在本機 Xcode Console，不可寫入原始碼或公開上傳。
            AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
            #endif
            FirebaseApp.configure()
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(languageManager)
                .environment(\.locale, languageManager.locale)
        }
        .modelContainer(for: [PlayerProfile.self, GameRun.self, RoundRecord.self])
    }
}
