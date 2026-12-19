import Foundation

enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case en = "en"
    case zhHans = "zh-Hans"

    var id: String { rawValue }

    static var systemDefault: AppLanguage {
        let preferred = Locale.preferredLanguages.first ?? "en"
        return preferred.lowercased().hasPrefix("zh") ? .zhHans : .en
    }

    var displayName: String {
        switch self {
        case .en: return "English"
        case .zhHans: return "简体中文"
        }
    }

    var shortBadge: String {
        switch self {
        case .en: return "EN"
        case .zhHans: return "中"
        }
    }

    var toggled: AppLanguage {
        self == .en ? .zhHans : .en
    }
}

struct LText: Codable, Hashable {
    let en: String
    let zh: String

    init(_ en: String, _ zh: String) {
        self.en = en
        self.zh = zh
    }

    func value(_ lang: AppLanguage) -> String {
        lang == .zhHans ? zh : en
    }
}
