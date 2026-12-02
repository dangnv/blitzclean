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
  var apiKey: String {
    didSet { if apiKey != oldValue { apiKeyEdited = true } }
  }
  private(set) var apiKeyEdited = false

  private static let providerKey = "aiAdvisor.provider"
  private static let cliToolKey = "aiAdvisor.cliTool"

  private static func baseURLKey(for provider: AIAdvisorProvider) -> String {
    "aiAdvisor.baseURL.\(provider.rawValue)"
  }

  private static func modelKey(for provider: AIAdvisorProvider) -> String {
    "aiAdvisor.model.\(provider.rawValue)"
  }

  static func preferences(defaults: UserDefaults = .standard) -> Self {
    let provider =
      defaults.string(forKey: providerKey).flatMap(AIAdvisorProvider.init(rawValue:)) ?? .localCLI
    let tool =
      defaults.string(forKey: cliToolKey).flatMap(AIAdvisorCLITool.init(rawValue:))
      ?? AIAdvisorCLITool.installedTools().first ?? .claude
    return Self(
      provider: provider, cliTool: tool,
      baseURL: defaults.string(forKey: baseURLKey(for: provider)) ?? provider.defaultBaseURL,
      model: defaults.string(forKey: modelKey(for: provider)) ?? provider.defaultModel, apiKey: "")
  }

  static func load(
    defaults: UserDefaults = .standard,
    readKey: (String) throws -> String? = { try AIAdvisorKeychain.read(account: $0) }
  ) throws -> Self {
    var config = preferences(defaults: defaults)
    try config.reloadAPIKey(readKey: readKey)
    return config
  }

  mutating func reloadAPIKey(readKey: (String) throws -> String?) throws {
    apiKey = provider.requiresAPIKey ? (try readKey(provider.rawValue) ?? "") : ""
    apiKeyEdited = false
  }

  mutating func switchProvider(
    to next: AIAdvisorProvider,
    defaults: UserDefaults = .standard,
    readKey: (String) throws -> String? = { try AIAdvisorKeychain.read(account: $0) },
    writeKey: (String, String) throws -> Void = { try AIAdvisorKeychain.write($0, account: $1) }
  ) throws {
    try save(defaults: defaults, writeKey: writeKey)
    let nextKey = next.requiresAPIKey ? (try readKey(next.rawValue) ?? "") : ""
    provider = next
    baseURL = defaults.string(forKey: Self.baseURLKey(for: next)) ?? next.defaultBaseURL
    model = defaults.string(forKey: Self.modelKey(for: next)) ?? next.defaultModel
    apiKey = nextKey
    apiKeyEdited = false
    defaults.set(next.rawValue, forKey: Self.providerKey)
  }

  mutating func save(
    defaults: UserDefaults = .standard,
    writeKey: (String, String) throws -> Void = { try AIAdvisorKeychain.write($0, account: $1) }
  ) throws {
    if provider.requiresAPIKey, apiKeyEdited {
      try writeKey(apiKey, provider.rawValue)
      apiKeyEdited = false
    }
    defaults.set(provider.rawValue, forKey: Self.providerKey)
    defaults.set(cliTool.rawValue, forKey: Self.cliToolKey)
    if provider.requiresAPIKey {
      defaults.set(baseURL, forKey: Self.baseURLKey(for: provider))
      defaults.set(model, forKey: Self.modelKey(for: provider))
    }
  }
}

/// Stores BYOK API keys in the user's macOS Keychain rather than UserDefaults or plaintext JSON.
enum AIAdvisorKeychain {
  private static let service = "com.blitzreels.BlitzClean.aiAdvisor"

  struct Failure: LocalizedError, Equatable {
    let status: OSStatus
    var errorDescription: String? {
      L10n.format(
        "Could not access the API key in Keychain (error %d). Unlock Keychain and try again.",
        status)
    }
  }

  static func read(account: String) throws -> String? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess else { throw Failure(status: status) }
    guard let data = item as? Data else { throw Failure(status: errSecDecode) }
    guard let value = String(data: data, encoding: .utf8) else {
      throw Failure(status: errSecDecode)
    }
    return value
  }

  static func write(
    _ value: String, account: String,
    update: (CFDictionary, CFDictionary) -> OSStatus = { SecItemUpdate($0, $1) },
    add: (CFDictionary) -> OSStatus = { SecItemAdd($0, nil) },
    delete: (CFDictionary) -> OSStatus = { SecItemDelete($0) }
  ) throws {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]
    if value.isEmpty {
      let status = delete(query as CFDictionary)
      guard status == errSecSuccess || status == errSecItemNotFound else {
        throw Failure(status: status)
      }
      return
    }
    let attributes: [String: Any] = [
      kSecValueData as String: Data(value.utf8),
      kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
    ]
    let status = update(query as CFDictionary, attributes as CFDictionary)
    if status == errSecItemNotFound {
      let added = add(query.merging(attributes) { _, new in new } as CFDictionary)
      guard added == errSecSuccess else { throw Failure(status: added) }
    } else if status != errSecSuccess {
      throw Failure(status: status)
    }
  }
}
