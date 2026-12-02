import Foundation
import os

/// Supported UI languages. English (`en`) is the canonical primary language and fallback.
/// Adding another language only requires adding a case here and registering a catalog in `L10n`.
enum AppLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
  case en = "en"
  case vi = "vi"

  var id: Self { self }

  var nativeName: String {
    switch self {
    case .en: "English"
    case .vi: "Tiếng Việt"
    }
  }

  /// Explicit `Locale` matching the app language so date, relative-time, and duration formatting
  /// follow the chosen app language even when it differs from the macOS system locale.
  var locale: Locale {
    switch self {
    case .en: Locale(identifier: "en_US")
    case .vi: Locale(identifier: "vi_VN")
    }
  }

  /// Extra response-language instruction appended to AI Advisor prompts for non-English locales.
  var aiResponseInstruction: String? {
    switch self {
    case .en:
      nil
    case .vi:
      "Respond in clear, natural Vietnamese (Tiếng Việt). Keep technical identifiers, PIDs, file paths, and <action .../> tag attributes in exact English format."
    }
  }

  /// Detects the best matching supported language from BCP-47 preferred language identifiers
  /// (e.g. `["vi-VN", "en-US"]` -> `.vi`, `["en-VN", "vi-VN"]` -> `.en`, `["fr-FR"]` -> `.en`).
  static func detect(preferredLanguages: [String] = Locale.preferredLanguages) -> Self {
    for raw in preferredLanguages {
      let primary = primaryLanguageCode(from: raw)
      if let match = Self(rawValue: primary) {
        return match
      }
    }
    return .en
  }

  static func primaryLanguageCode(from identifier: String) -> String {
    let trimmed = identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    let subtag = trimmed.split(whereSeparator: { $0 == "-" || $0 == "_" }).first
    return subtag.map(String.init) ?? trimmed
  }
}

/// User-selectable language mode persisted in `UserDefaults`.
enum AppLanguagePreference: String, CaseIterable, Identifiable, Codable, Sendable {
  case auto = "auto"
  case en = "en"
  case vi = "vi"

  var id: Self { self }

  func resolve(preferredLanguages: [String] = Locale.preferredLanguages) -> AppLanguage {
    switch self {
    case .auto: AppLanguage.detect(preferredLanguages: preferredLanguages)
    case .en: .en
    case .vi: .vi
    }
  }

  func displayTitle(in language: AppLanguage) -> String {
    switch self {
    case .auto: L10n.tr("Auto (System)", language: language)
    case .en: AppLanguage.en.nativeName
    case .vi: AppLanguage.vi.nativeName
    }
  }
}

/// Observable localization controller that updates SwiftUI views live when the language changes.
@MainActor
final class AppLocalization: ObservableObject {
  static let shared = AppLocalization()
  static let storageKey = "app.language"

  private let defaults: UserDefaults
  private let preferredLanguagesProvider: () -> [String]
  private let syncGlobal: Bool
  private var localeTask: Task<Void, Never>?

  @Published var preference: AppLanguagePreference {
    didSet {
      defaults.set(preference.rawValue, forKey: Self.storageKey)
      refreshResolvedLanguage()
    }
  }

  @Published private(set) var language: AppLanguage

  init(
    defaults: UserDefaults = .standard,
    preferredLanguages: @escaping () -> [String] = { Locale.preferredLanguages },
    syncGlobal: Bool = true
  ) {
    self.defaults = defaults
    self.preferredLanguagesProvider = preferredLanguages
    self.syncGlobal = syncGlobal
    let saved =
      defaults.string(forKey: Self.storageKey)
      .flatMap(AppLanguagePreference.init(rawValue:)) ?? .auto
    let resolved = saved.resolve(preferredLanguages: preferredLanguages())
    self.preference = saved
    self.language = resolved
    if syncGlobal {
      L10n.setCurrentLanguage(resolved)
    }
    localeTask = Task { @MainActor [weak self] in
      for await _ in NotificationCenter.default.notifications(
        named: NSLocale.currentLocaleDidChangeNotification)
      {
        guard let self, !Task.isCancelled else { break }
        self.refreshResolvedLanguage()
      }
    }
  }

  deinit {
    localeTask?.cancel()
  }

  func refreshResolvedLanguage() {
    let resolved = preference.resolve(preferredLanguages: preferredLanguagesProvider())
    if resolved != language {
      language = resolved
    }
    if syncGlobal {
      L10n.setCurrentLanguage(resolved)
    }
  }
}

/// Thread-safe translation lookup backed by English canonical keys and per-locale catalogs.
enum L10n {
  private static let activeLanguage = OSAllocatedUnfairLock<AppLanguage>(initialState: .en)

  static var currentLanguage: AppLanguage {
    activeLanguage.withLock { $0 }
  }

  static func setCurrentLanguage(_ language: AppLanguage) {
    activeLanguage.withLock { $0 = language }
  }

  static func catalog(for language: AppLanguage) -> [String: String] {
    switch language {
    case .en: [:]
    case .vi: LocalizationCatalogVI.strings
    }
  }

  /// Translates an English canonical string into `language` (defaulting to the active language).
  static func tr(_ key: String, language: AppLanguage? = nil) -> String {
    let target = language ?? currentLanguage
    guard target != .en else { return key }
    return catalog(for: target)[key] ?? key
  }

  /// Formats a localized template string using `CVarArg` arguments.
  static func format(_ key: String, _ args: CVarArg..., language: AppLanguage? = nil) -> String {
    let template = tr(key, language: language)
    return String(format: template, arguments: args)
  }

  /// Formats a relative date (e.g. "5 minutes ago" / "5 phút trước") in the resolved app language.
  static func relativeDate(
    _ date: Date, relativeTo reference: Date = .now, language: AppLanguage? = nil
  ) -> String {
    let formatter = RelativeDateTimeFormatter()
    formatter.locale = (language ?? currentLanguage).locale
    formatter.dateTimeStyle = .named
    formatter.unitsStyle = .full
    return formatter.localizedString(for: date, relativeTo: reference)
  }

  /// Formats a date using a `Date.FormatStyle` pinned to the resolved app language's locale.
  static func formattedDate(
    _ date: Date, _ style: Date.FormatStyle, language: AppLanguage? = nil
  ) -> String {
    var localized = style
    localized.locale = (language ?? currentLanguage).locale
    return date.formatted(localized)
  }
}
