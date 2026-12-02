import Foundation
import Security

enum AIAdvisorProvider: String, CaseIterable, Identifiable, Codable, Sendable {
  case localCLI = "Local CLI"
  case openAI = "OpenAI API"
  case anthropic = "Anthropic"
  case gemini = "Gemini API"

  var id: Self { self }
  var localizedTitle: String { L10n.tr(rawValue) }

  var defaultBaseURL: String {
    switch self {
    case .localCLI: ""
    case .openAI: "https://api.openai.com/v1"
    case .anthropic: "https://api.anthropic.com"
    case .gemini: "https://generativelanguage.googleapis.com/v1beta"
    }
  }

  var defaultModel: String {
    switch self {
    case .localCLI: ""
    case .openAI: "gpt-4.1-mini"
    case .anthropic: "claude-sonnet-4-20250514"
    case .gemini: "gemini-2.5-flash"
    }
  }

  var requiresAPIKey: Bool { self != .localCLI }
}

enum AIAdvisorCLITool: String, CaseIterable, Identifiable, Codable, Sendable {
  case claude = "claude"

  var id: Self { self }

  var title: String {
    switch self {
    case .claude: "Claude CLI"
    }
  }

  static func executablePath(for tool: Self, home: String = NSHomeDirectory()) -> String? {
    let candidates = [
      "/opt/homebrew/bin/\(tool.rawValue)",
      "/usr/local/bin/\(tool.rawValue)",
      "\(home)/.local/bin/\(tool.rawValue)",
    ]
    return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
  }

  static func installedTools(home: String = NSHomeDirectory()) -> [Self] {
    allCases.filter { executablePath(for: $0, home: home) != nil }
  }
}

struct AIAdvisorConfig: Equatable, Sendable {
  var provider: AIAdvisorProvider
  var cliTool: AIAdvisorCLITool
  var baseURL: String
  var model: String
  var apiKey: String

  private static let providerKey = "aiAdvisor.provider"
  private static let cliToolKey = "aiAdvisor.cliTool"

  private static func baseURLKey(for provider: AIAdvisorProvider) -> String {
    "aiAdvisor.baseURL.\(provider.rawValue)"
  }

  private static func modelKey(for provider: AIAdvisorProvider) -> String {
    "aiAdvisor.model.\(provider.rawValue)"
  }

  static func load(
    defaults: UserDefaults = .standard,
    readKey: (String) -> String? = { AIAdvisorKeychain.read(account: $0) }
  ) -> Self {
    let provider =
      defaults.string(forKey: providerKey).flatMap(AIAdvisorProvider.init(rawValue:)) ?? .localCLI
    let installed = AIAdvisorCLITool.installedTools()
    let savedCLI = defaults.string(forKey: cliToolKey).flatMap(AIAdvisorCLITool.init(rawValue:))
    let cliTool = savedCLI ?? installed.first ?? .claude
    let baseURL = defaults.string(forKey: baseURLKey(for: provider)) ?? provider.defaultBaseURL
    let model = defaults.string(forKey: modelKey(for: provider)) ?? provider.defaultModel
    let storedKey = provider.requiresAPIKey ? (readKey(provider.rawValue) ?? "") : ""
    return Self(
      provider: provider, cliTool: cliTool, baseURL: baseURL, model: model, apiKey: storedKey)
  }

  mutating func switchProvider(
    to next: AIAdvisorProvider,
    defaults: UserDefaults = .standard,
    readKey: (String) -> String? = { AIAdvisorKeychain.read(account: $0) },
    writeKey: (String, String) -> Void = { AIAdvisorKeychain.write($0, account: $1) }
  ) {
    save(defaults: defaults, writeKey: writeKey)
    provider = next
    baseURL = defaults.string(forKey: Self.baseURLKey(for: next)) ?? next.defaultBaseURL
    model = defaults.string(forKey: Self.modelKey(for: next)) ?? next.defaultModel
    apiKey = next.requiresAPIKey ? (readKey(next.rawValue) ?? "") : ""
    defaults.set(next.rawValue, forKey: Self.providerKey)
  }

  func save(
    defaults: UserDefaults = .standard,
    writeKey: (String, String) -> Void = { AIAdvisorKeychain.write($0, account: $1) }
  ) {
    defaults.set(provider.rawValue, forKey: Self.providerKey)
    defaults.set(cliTool.rawValue, forKey: Self.cliToolKey)
    if provider.requiresAPIKey {
      defaults.set(baseURL, forKey: Self.baseURLKey(for: provider))
      defaults.set(model, forKey: Self.modelKey(for: provider))
      writeKey(apiKey, provider.rawValue)
    }
  }
}

/// Stores BYOK API keys in the user's macOS Keychain rather than UserDefaults or plaintext JSON.
enum AIAdvisorKeychain {
  private static let service = "com.blitzreels.BlitzClean.aiAdvisor"

  static func read(account: String) -> String? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
      let data = item as? Data
    else { return nil }
    return String(data: data, encoding: .utf8)
  }

  static func write(_ value: String, account: String) {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]
    SecItemDelete(query as CFDictionary)
    guard !value.isEmpty, let data = value.data(using: .utf8) else { return }
    var attributes = query
    attributes[kSecValueData as String] = data
    attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    SecItemAdd(attributes as CFDictionary, nil)
  }
}
