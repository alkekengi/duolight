import Foundation

/// The language DuoLight speaks: the system's, or the one chosen for this app.
/// The choice is stored where macOS keeps it too (Language & Region → Applications).
public enum Language {
    public static let supported = Bundle.main.localizations.filter { $0 != "Base" }

    /// nil = same as the system.
    public static var chosen: String? {
        get {
            let own = Bundle.main.bundleIdentifier.flatMap { UserDefaults.standard.persistentDomain(forName: $0) }
            return (own?["AppleLanguages"] as? [String]).map(best)
        }
        set {
            if let newValue { UserDefaults.standard.set([newValue], forKey: "AppleLanguages") }
            else { UserDefaults.standard.removeObject(forKey: "AppleLanguages") }
            reload()
        }
    }

    public nonisolated(unsafe) private(set) static var current = best(preferred)
    nonisolated(unsafe) fileprivate static var bundle = strings(current)

    public static var isRightToLeft: Bool { Locale.Language(identifier: current).characterDirection == .rightToLeft }

    /// Each language in its own words.
    public static func name(_ code: String) -> String {
        // macOS accepts Neapolitan but does not know what it calls itself.
        if code == "nap" { return "Napulitano" }
        let locale = Locale(identifier: code)
        return (locale.localizedString(forIdentifier: code) ?? code).capitalized(with: locale)
    }

    private static var preferred: [String] { UserDefaults.standard.stringArray(forKey: "AppleLanguages") ?? [] }

    private static func best(_ languages: [String]) -> String {
        Bundle.preferredLocalizations(from: supported, forPreferences: languages).first ?? "en"
    }

    private static func strings(_ code: String) -> Bundle {
        Bundle.main.path(forResource: code, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main
    }

    private static func reload() {
        current = best(preferred)
        bundle = strings(current)
    }
}

/// Text in the current language. The key is the English text.
public func L(_ key: String.LocalizationValue) -> String { String(localized: key, bundle: Language.bundle) }
