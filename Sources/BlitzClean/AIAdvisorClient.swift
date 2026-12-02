import Foundation

enum AIAdvisorError: LocalizedError, Sendable {
  case missingAPIKey(String)
  case missingCLI(String)
  case unsupportedCLI(String)
  case invalidURL(String)
  case httpError(Int, String)
  case cliTimedOut(String)
  case cliFailed(Int32, String)
  case emptyResponse

  var errorDescription: String? {
    localizedDescription(in: L10n.currentLanguage)
  }

  func localizedDescription(in language: AppLanguage) -> String {
    switch self {
    case .missingAPIKey(let provider):
      L10n.format(
        "Enter an API key for %@ before running diagnosis.", provider, language: language)
    case .missingCLI(let name):
      L10n.format(
        "%@ CLI was not found in /opt/homebrew/bin, /usr/local/bin, or ~/.local/bin.", name,
        language: language)
    case .unsupportedCLI(let detail):
      L10n.format(
        "Installed CLI does not support required isolation flags: %@", detail, language: language)
    case .invalidURL(let raw):
      L10n.format("Invalid API URL: %@", raw, language: language)
    case .httpError(let code, let body):
      L10n.format(
        "API returned HTTP %d: %@", code, String(body.prefix(240)), language: language)
    case .cliTimedOut(let name):
      L10n.format("%@ timed out after 90 seconds.", name, language: language)
    case .cliFailed(let code, let detail):
      L10n.format(
        "CLI exited with status %d: %@", code, String(detail.prefix(240)), language: language)
    case .emptyResponse:
      L10n.tr("The AI provider returned an empty response.", language: language)
    }
  }
}

/// Pure Swift 6, zero-dependency AI client supporting local installed CLIs (zero API key)
/// and BYOK cloud APIs (OpenAI-compatible, Anthropic, Gemini).
enum AIAdvisorClient {
  static let systemPrompt = """
    You are a senior macOS performance engineer embedded inside BlitzClean.
    Analyze the sanitized macOS telemetry snapshot and answer the user concisely.

    Rules:
    1. Identify the real root cause of slowness (swap thrashing, memory pressure, runaway CPU, idle dev daemons, booted simulators, Multipass VMs, Spotlight indexing, or long-uptime Electron/Chrome leaks).
    2. Never invent PIDs, app names, or VM names that are not present in the snapshot.
    3. For every concrete optimization you recommend, emit a structured HITL action tag on its own line:
       <action kind="KIND" target="TARGET" pid="PID" risk="safe|caution|critical" reason="short reason"/>
    4. Allowed KIND values ONLY:
       - quit_app (target = exact app name from snapshot)
       - smart_restart (target = exact app name, e.g. Google Chrome or Zalo)
       - stop_leftover (pid = exact PID from Leftover Processes, target = command name)
       - stop_thread (target = exact AI session id from snapshot)
       - stop_vm (target = exact Multipass VM name from snapshot)
       - shutdown_simulators (no target needed, when booted simulators exist)
       - exclude_spotlight_caches (no target needed, when Spotlight finding exists)
       - turn_off_launch_agent (target = exact LaunchAgent label)
    5. Do NOT emit shell commands or claim you executed anything; the user must confirm each action card in BlitzClean.
    """

  static func effectiveSystemPrompt(for language: AppLanguage) -> String {
    guard let instruction = language.aiResponseInstruction else { return systemPrompt }
    return "\(systemPrompt)\n\nLanguage requirement: \(instruction)"
  }

  static func diagnose(
    config: AIAdvisorConfig,
    snapshot: String,
    question: String,
    language: AppLanguage = L10n.currentLanguage
  ) async throws -> String {
    let resolvedSystemPrompt = effectiveSystemPrompt(for: language)
    let userPrompt = """
      User question: \(question)

      Current macOS snapshot:
      \(snapshot)
      """

    switch config.provider {
    case .localCLI:
      return try await runLocalCLI(
        tool: config.cliTool, userPrompt: userPrompt, systemPrompt: resolvedSystemPrompt)
    case .openAI:
      return try await callOpenAI(
        config: config, userPrompt: userPrompt, systemPrompt: resolvedSystemPrompt)
    case .anthropic:
      return try await callAnthropic(
        config: config, userPrompt: userPrompt, systemPrompt: resolvedSystemPrompt)
    case .gemini:
      return try await callGemini(
        config: config, userPrompt: userPrompt, systemPrompt: resolvedSystemPrompt)
    }
  }

  private static func runLocalCLI(
    tool: AIAdvisorCLITool, userPrompt: String, systemPrompt: String
  ) async throws -> String {
    guard let executable = AIAdvisorCLITool.executablePath(for: tool) else {
      throw AIAdvisorError.missingCLI(tool.title)
    }
    let promptText = """
      IMPORTANT: Do NOT run any tools or shell commands. Answer purely from the telemetry snapshot below.

      \(userPrompt)
      """
    let isolatedDir = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-advisor-\(UUID().uuidString)")
    try FileManager.default.createDirectory(
      at: isolatedDir, withIntermediateDirectories: true,
      attributes: [.posixPermissions: 0o700])
    defer { try? FileManager.default.removeItem(at: isolatedDir) }

    let cliEnv = Self.localCLIEnvironment()
    try await Task.detached(priority: .userInitiated) {
      try Self.validateCLICapabilities(for: tool, executable: executable, environment: cliEnv)
    }.value

    let arguments = Self.cliArguments(
      for: tool, prompt: promptText, systemPrompt: systemPrompt,
      isolatedDirectory: isolatedDir.path)
    let result = await Task.detached(priority: .userInitiated) {
      CommandRunner.run(
        .init(
          executable: executable, arguments: arguments, timeout: 90,
          maximumBytes: 512 * 1_024, input: nil, environment: cliEnv,
          currentDirectory: isolatedDir.path))
    }.value

    if result.ending == .timedOut {
      throw AIAdvisorError.cliTimedOut(tool.title)
    }
    let stdout = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
    let stderr = result.errors.trimmingCharacters(in: .whitespacesAndNewlines)
    guard result.status == 0 else {
      throw AIAdvisorError.cliFailed(result.status, stdout.isEmpty ? stderr : stdout)
    }
    guard !stdout.isEmpty else { throw AIAdvisorError.emptyResponse }
    return stdout
  }

  static let minimumClaudeVersion: (major: Int, minor: Int, patch: Int) = (2, 1, 0)

  static let requiredClaudeFlags: [String] = [
    "--tools",
    "--strict-mcp-config",
    "--setting-sources",
    "--disable-slash-commands",
    "--no-session-persistence",
    "--system-prompt",
  ]

  static func parseSemanticVersion(_ text: String) -> (major: Int, minor: Int, patch: Int)? {
    guard let regex = try? NSRegularExpression(pattern: #"\b(\d+)\.(\d+)\.(\d+)\b"#) else {
      return nil
    }
    let ns = text as NSString
    guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
      let major = Int(ns.substring(with: match.range(at: 1))),
      let minor = Int(ns.substring(with: match.range(at: 2))),
      let patch = Int(ns.substring(with: match.range(at: 3)))
    else { return nil }
    return (major, minor, patch)
  }

  /// Verifies that the installed CLI binary meets the minimum verified version (covering
  /// `CLAUDE_CODE_DISABLE_AUTO_MEMORY` support) and advertises all required isolation flags
  /// before sending any telemetry. Fails closed on failure, timeout, old version, or missing flags.
  static func validateCLICapabilities(
    for tool: AIAdvisorCLITool,
    executable: String,
    environment: CommandRunner.Environment,
    runCommand: (CommandRunner.Request) -> CommandRunner.Output = CommandRunner.run
  ) throws {
    let versionProbe = runCommand(
      .init(
        executable: executable, arguments: ["--version"], timeout: 10,
        maximumBytes: 16 * 1_024, input: nil, environment: environment))
    guard versionProbe.ending == .exited(0),
      let version = parseSemanticVersion(versionProbe.text)
    else {
      throw AIAdvisorError.unsupportedCLI(
        "\(tool.title) --version could not be verified (\(versionProbe.ending)).")
    }
    let minV = minimumClaudeVersion
    if version < minV {
      throw AIAdvisorError.unsupportedCLI(
        "\(tool.title) \(version.major).\(version.minor).\(version.patch) is older than the minimum verified version \(minV.major).\(minV.minor).\(minV.patch)."
      )
    }

    let probe = runCommand(
      .init(
        executable: executable, arguments: ["--help"], timeout: 10,
        maximumBytes: 256 * 1_024, input: nil, environment: environment))
    guard probe.ending == .exited(0) else {
      throw AIAdvisorError.unsupportedCLI("\(tool.title) --help failed (\(probe.ending)).")
    }
    let help = probe.text
    let required: [String] =
      switch tool {
      case .claude: requiredClaudeFlags
      }
    let missing = required.filter { !help.contains($0) }
    guard missing.isEmpty else {
      throw AIAdvisorError.unsupportedCLI(
        "\(tool.title) is missing \(missing.joined(separator: ", ")). Update the CLI or use BYOK API mode."
      )
    }
  }

  /// Builds isolated, strictly tool-disabled and memory-disabled CLI arguments for supported local CLIs.
  static func cliArguments(
    for tool: AIAdvisorCLITool,
    prompt: String,
    systemPrompt: String = systemPrompt,
    isolatedDirectory _: String
  ) -> [String] {
    switch tool {
    case .claude:
      [
        "-p", prompt,
        "--output-format", "text",
        "--tools", "",
        "--strict-mcp-config",
        "--setting-sources", "",
        "--disable-slash-commands",
        "--no-session-persistence",
        "--system-prompt", systemPrompt,
      ]
    }
  }

  /// Builds a minimal, sanitized environment (clearing inherited secrets/hooks and disabling
  /// Claude auto-memory / non-essential traffic) while keeping Homebrew/user bin paths.
  static func localCLIEnvironment(
    home: String = NSHomeDirectory(),
    inheritedEnv: [String: String] = ProcessInfo.processInfo.environment
  ) -> CommandRunner.Environment {
    let prefix = ["/opt/homebrew/bin", "/usr/local/bin", "\(home)/.local/bin"]
    let existing = (inheritedEnv["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin")
      .split(separator: ":").map(String.init)
    var merged: [String] = []
    for entry in prefix + existing where !entry.isEmpty && !merged.contains(entry) {
      merged.append(entry)
    }
    var env: [String: String] = [
      "PATH": merged.joined(separator: ":"),
      "HOME": home,
      "TERM": "dumb",
      "CLAUDE_CODE_DISABLE_AUTO_MEMORY": "1",
      "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1",
    ]
    for key in ["USER", "LOGNAME", "TMPDIR", "LANG", "LC_ALL"] {
      if let value = inheritedEnv[key], !value.isEmpty {
        env[key] = value
      }
    }
    return CommandRunner.Environment(set: env, removed: [], clearInherited: true)
  }

  private static func callOpenAI(
    config: AIAdvisorConfig, userPrompt: String, systemPrompt: String
  ) async throws -> String {
    guard !config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw AIAdvisorError.missingAPIKey(config.provider.rawValue)
    }
    let base = normalizedBase(
      config.baseURL.isEmpty ? config.provider.defaultBaseURL : config.baseURL)
    guard let url = URL(string: "\(base)/chat/completions") else {
      throw AIAdvisorError.invalidURL(base)
    }
    let model = config.model.isEmpty ? config.provider.defaultModel : config.model
    let payload: [String: Any] = [
      "model": model,
      "messages": [
        ["role": "system", "content": systemPrompt],
        ["role": "user", "content": userPrompt],
      ],
      "temperature": 0.2,
    ]
    var request = URLRequest(url: url, timeoutInterval: 60)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
    request.httpBody = try JSONSerialization.data(withJSONObject: payload)

    let (data, response) = try await URLSession.shared.data(for: request)
    let code = (response as? HTTPURLResponse)?.statusCode ?? 0
    guard (200..<300).contains(code) else {
      throw AIAdvisorError.httpError(code, String(decoding: data, as: UTF8.self))
    }
    guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
      let choices = json["choices"] as? [[String: Any]],
      let message = choices.first?["message"] as? [String: Any],
      let content = message["content"] as? String,
      !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    else { throw AIAdvisorError.emptyResponse }
    return content
  }

  private static func callAnthropic(
    config: AIAdvisorConfig, userPrompt: String, systemPrompt: String
  ) async throws -> String {
    guard !config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw AIAdvisorError.missingAPIKey(config.provider.rawValue)
    }
    let base = normalizedBase(
      config.baseURL.isEmpty ? config.provider.defaultBaseURL : config.baseURL)
    guard let url = URL(string: "\(base)/v1/messages") else {
      throw AIAdvisorError.invalidURL(base)
    }
    let model = config.model.isEmpty ? config.provider.defaultModel : config.model
    let payload: [String: Any] = [
      "model": model,
      "max_tokens": 2048,
      "system": systemPrompt,
      "messages": [["role": "user", "content": userPrompt]],
    ]
    var request = URLRequest(url: url, timeoutInterval: 60)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue(config.apiKey, forHTTPHeaderField: "x-api-key")
    request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
    request.httpBody = try JSONSerialization.data(withJSONObject: payload)

    let (data, response) = try await URLSession.shared.data(for: request)
    let code = (response as? HTTPURLResponse)?.statusCode ?? 0
    guard (200..<300).contains(code) else {
      throw AIAdvisorError.httpError(code, String(decoding: data, as: UTF8.self))
    }
    guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
      let blocks = json["content"] as? [[String: Any]]
    else { throw AIAdvisorError.emptyResponse }
    let text = blocks.compactMap { $0["text"] as? String }.joined(separator: "\n")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { throw AIAdvisorError.emptyResponse }
    return text
  }

  private static func callGemini(
    config: AIAdvisorConfig, userPrompt: String, systemPrompt: String
  ) async throws -> String {
    guard !config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw AIAdvisorError.missingAPIKey(config.provider.rawValue)
    }
    let base = normalizedBase(
      config.baseURL.isEmpty ? config.provider.defaultBaseURL : config.baseURL)
    let rawModel = config.model.trimmingCharacters(in: .whitespacesAndNewlines)
    let model = rawModel.isEmpty ? config.provider.defaultModel : rawModel
    guard !model.contains("/"), !model.contains("?"), !model.contains("#"),
      let url = URL(string: "\(base)/models/\(model):generateContent")
    else {
      throw AIAdvisorError.invalidURL("\(base)/models/\(model):generateContent")
    }
    let payload: [String: Any] = [
      "system_instruction": ["parts": [["text": systemPrompt]]],
      "contents": [["parts": [["text": userPrompt]]]],
    ]
    var request = URLRequest(url: url, timeoutInterval: 60)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue(config.apiKey, forHTTPHeaderField: "x-goog-api-key")
    request.httpBody = try JSONSerialization.data(withJSONObject: payload)

    let (data, response) = try await URLSession.shared.data(for: request)
    let code = (response as? HTTPURLResponse)?.statusCode ?? 0
    guard (200..<300).contains(code) else {
      throw AIAdvisorError.httpError(code, String(decoding: data, as: UTF8.self))
    }
    guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
      let candidates = json["candidates"] as? [[String: Any]],
      let content = candidates.first?["content"] as? [String: Any],
      let parts = content["parts"] as? [[String: Any]]
    else { throw AIAdvisorError.emptyResponse }
    let text = parts.compactMap { $0["text"] as? String }.joined(separator: "\n")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { throw AIAdvisorError.emptyResponse }
    return text
  }

  private static func normalizedBase(_ raw: String) -> String {
    var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    while trimmed.hasSuffix("/") { trimmed.removeLast() }
    return trimmed
  }
}
