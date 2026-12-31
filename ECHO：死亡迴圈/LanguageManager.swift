import Foundation
import Observation

enum AppLanguage: String, CaseIterable, Identifiable {
    case traditionalChinese = "zh-Hant"
    case japanese = "ja"
    case english = "en"

    var id: String { rawValue }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    var displayName: String {
        switch self {
        case .traditionalChinese:
            "繁體中文"
        case .japanese:
            "日本語"
        case .english:
            "English"
        }
    }
}

@MainActor
@Observable
final class LanguageManager {
    static let shared = LanguageManager()
    static let preferenceKey = "selectedAppLanguage"

    private(set) var selectedLanguage: AppLanguage

    var locale: Locale {
        selectedLanguage.locale
    }

    var currentLanguageName: String {
        selectedLanguage.displayName
    }

    private init(defaults: UserDefaults = .standard) {
        if let savedIdentifier = defaults.string(forKey: Self.preferenceKey),
           let savedLanguage = AppLanguage(rawValue: savedIdentifier) {
            selectedLanguage = savedLanguage
        } else {
            selectedLanguage = Self.systemLanguage
        }
    }

    func cycleLanguage() {
        let languages = AppLanguage.allCases
        guard let index = languages.firstIndex(of: selectedLanguage) else { return }
        setLanguage(languages[(index + 1) % languages.count])
    }

    func setLanguage(_ language: AppLanguage) {
        guard selectedLanguage != language else { return }
        selectedLanguage = language
        UserDefaults.standard.set(language.rawValue, forKey: Self.preferenceKey)
    }

    func localized(_ key: String, table: String? = nil) -> String {
        localizedBundle.localizedString(forKey: key, value: key, table: table)
    }

    func localized(_ key: String, arguments: [CVarArg]) -> String {
        String(
            format: localized(key),
            locale: locale,
            arguments: arguments
        )
    }

    private var localizedBundle: Bundle {
        guard let path = Bundle.main.path(forResource: selectedLanguage.rawValue, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return .main
        }
        return bundle
    }

    private static var systemLanguage: AppLanguage {
        let preferred = Locale.preferredLanguages.first ?? AppLanguage.english.rawValue
        if preferred.hasPrefix("zh-Hant") || preferred.hasPrefix("zh-TW") || preferred.hasPrefix("zh-HK") {
            return .traditionalChinese
        }
        if preferred.hasPrefix("ja") {
            return .japanese
        }
        return .english
    }
}

extension String {
    @MainActor
    var localized: String {
        LanguageManager.shared.localized(self)
    }

    @MainActor
    func localized(_ arguments: CVarArg...) -> String {
        LanguageManager.shared.localized(self, arguments: arguments)
    }
}
