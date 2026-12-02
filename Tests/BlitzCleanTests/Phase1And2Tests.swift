import Darwin
import Foundation
import Testing

@testable import BlitzClean

@Suite("Phase 1 & 2: Dev-aware gaps and AI Advisor")
struct Phase1And2Tests {
  @Test("AIThreads recognizes Antigravity and Gemini CLI first-class")
  func aiThreadsAntigravityAndGemini() {
    let records = [
      RawProcessRecord(
        processID: 1001, parentProcessID: 1, userID: 501, cpuPercent: 12.0,
        residentKilobytes: 400_000, elapsed: "01:00:00", terminal: nil,
        arguments:
          "/Applications/Antigravity.app/Contents/Resources/bin/language_server --override_ide_name antigravity"
      ),
      RawProcessRecord(
        processID: 1002, parentProcessID: 1, userID: 501, cpuPercent: 2.0,
        residentKilobytes: 120_000, elapsed: "00:10:00", terminal: "ttys001",
        arguments: "/opt/homebrew/bin/gemini -p hello"),
    ]
    let threads = AIThreadGrouping.threads(
      AIThreadInput(
        records: records,
        directories: [1001: "/Users/test/git/app", 1002: "/Users/test/git/cli"],
        footprints: [1001: 400 * 1_024 * 1_024, 1002: 120 * 1_024 * 1_024],
        startTimes: [1001: 1_700_000_000, 1002: 1_700_000_010],
        home: "/Users/test"))

    #expect(threads.contains { $0.tool == .antigravity && $0.processIDs.contains(1001) })
    #expect(threads.contains { $0.tool == .geminiCLI && $0.processIDs.contains(1002) })
  }

  @Test("Multipass VM name extraction, validation, and root-owned QEMU discovery")
  func multipassVMNameParsingAndRootDiscovery() {
    let args =
      "/Library/Application Support/com.canonical.multipass/bin/qemu-system-aarch64 -drive file=/var/root/Library/Application Support/multipassd/qemu/vault/instances/philedu-local-staging-arm/cloud-init-config.iso"
    #expect(BackgroundLoadParser.multipassVMName(args) == "philedu-local-staging-arm")
    #expect(BackgroundLoadParser.multipassVMName("/usr/bin/qemu-system-aarch64 -m 4096") == nil)
    #expect(!BackgroundLoadParser.isValidVMName("../evil"))
    #expect(!BackgroundLoadParser.isValidVMName("vm;rm -rf /"))
    #expect(!BackgroundLoadParser.isValidVMName("--all"))
    #expect(!BackgroundLoadParser.isValidVMName("-flag"))

    // Root-owned QEMU VM absent from current-UID resources must still be discovered via ps rows.
    let psSample = """
      44235 8388608 \(args)
      99999 10240 /usr/bin/sleep 60
      """
    let rows = BackgroundLoadScanner.parseAllProcesses(psSample)
    let vmFindings = BackgroundLoadScanner.multipassVMFindings(
      fromAllProcesses: rows, excludingPIDs: [],
      footprintLookup: { $0 == 44235 ? 16 * 1_024 * 1_024 * 1_024 : nil })
    #expect(vmFindings.count == 1)
    #expect(vmFindings[0].title == "Multipass VM · philedu-local-staging-arm")
    #expect(vmFindings[0].action == .stopVM("philedu-local-staging-arm"))
    #expect(vmFindings[0].bytes == 16 * 1_024 * 1_024 * 1_024)
  }

  @Test("BackgroundLoadActions.turnOff handles failed bootout, timeout, nonzero and malformed list")
  func turnOffVerificationEdges() throws {
    func runCase(
      bootoutEnding: CommandRunner.Ending,
      bootoutErrors: String = "",
      listEnding: CommandRunner.Ending,
      listText: String
    ) throws -> String {
      let tmpDir = FileManager.default.temporaryDirectory
        .appendingPathComponent("blitzclean-launch-\(UUID().uuidString)")
      defer { try? FileManager.default.removeItem(at: tmpDir) }
      try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
      let plistPath = tmpDir.appendingPathComponent("com.example.test.plist").path
      try Data("plist".utf8).write(to: URL(fileURLWithPath: plistPath))

      let service = LaunchService(
        label: "com.example.test", plist: plistPath, command: "exampled",
        keepAlive: true, runAtLoad: true, interval: nil, calendar: false)

      return BackgroundLoadActions.turnOff(service) { req in
        if req.arguments.first == "bootout" {
          return .init(ending: bootoutEnding, data: Data(), errors: bootoutErrors)
        }
        return .init(ending: listEnding, data: Data(listText.utf8), errors: "")
      }
    }

    let failedBootout = try runCase(
      bootoutEnding: .exited(5), bootoutErrors: "Input/output error",
      listEnding: .exited(0), listText: "PID\tStatus\tLabel\n1234\t0\tcom.example.test\n")
    #expect(failedBootout.contains("Disabled exampled for future logins"))
    #expect(failedBootout.contains("Input/output error"))

    let timedOutList = try runCase(
      bootoutEnding: .exited(0), listEnding: .timedOut, listText: "")
    #expect(timedOutList.contains("could not verify"))
    #expect(timedOutList.contains("timed out"))

    let nonzeroList = try runCase(
      bootoutEnding: .exited(0), listEnding: .exited(113), listText: "")
    #expect(nonzeroList.contains("could not verify"))
    #expect(nonzeroList.contains("exited 113"))

    let malformedList = try runCase(
      bootoutEnding: .exited(0), listEnding: .exited(0), listText: "corrupted output")
    #expect(malformedList.contains("could not verify"))
    #expect(malformedList.contains("malformed"))
  }

  @Test("Local CLI environment clears inherited secrets and enforces tool-disabled Claude args")
  func localCLIEnvironmentAndArguments() throws {
    let env = AIAdvisorClient.localCLIEnvironment(
      home: "/Users/test",
      inheritedEnv: [
        "PATH": "/usr/bin:/bin",
        "SECRET_API_TOKEN": "should-not-leak",
        "CLAUDE_CONFIG_DIR": "/tmp/custom",
        "USER": "test",
      ])
    #expect(env.clearInherited)
    #expect(env.set["SECRET_API_TOKEN"] == nil)
    #expect(env.set["CLAUDE_CONFIG_DIR"] == nil)
    #expect(env.set["CLAUDE_CODE_DISABLE_AUTO_MEMORY"] == "1")
    #expect(env.set["CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC"] == "1")
    #expect(
      (env.set["PATH"] ?? "").hasPrefix(
        "/opt/homebrew/bin:/usr/local/bin:/Users/test/.local/bin:/usr/bin:/bin"))

    // Verify CommandRunner actually enforces clearInherited and isolated currentDirectory.
    let isolatedDir = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-cli-iso-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: isolatedDir) }
    try FileManager.default.createDirectory(at: isolatedDir, withIntermediateDirectories: true)

    let out = CommandRunner.run(
      .init(
        executable: "/bin/sh",
        arguments: [
          "-c",
          "pwd; printf 'SECRET=%s;MEM=%s' \"${SECRET_API_TOKEN:-unset}\" \"${CLAUDE_CODE_DISABLE_AUTO_MEMORY:-unset}\"",
        ],
        timeout: 5, maximumBytes: 4096, input: nil, environment: env,
        currentDirectory: isolatedDir.path))
    #expect(out.status == 0)
    #expect(out.text.contains("SECRET=unset"))
    #expect(out.text.contains("MEM=1"))
    #expect(out.text.contains(isolatedDir.lastPathComponent))

    let claudeArgs = AIAdvisorClient.cliArguments(
      for: .claude, prompt: "hello", systemPrompt: "sys", isolatedDirectory: isolatedDir.path)
    #expect(claudeArgs.contains("--tools"))
    #expect(claudeArgs.contains(""))
    #expect(claudeArgs.contains("--strict-mcp-config"))
    #expect(claudeArgs.contains("--setting-sources"))
    #expect(claudeArgs.contains("--disable-slash-commands"))
    #expect(claudeArgs.contains("--no-session-persistence"))
    #expect(claudeArgs.contains("--system-prompt"))
    #expect(claudeArgs.contains("sys"))
  }

  @Test("Local CLI capability check fails closed on unsupported version, missing flags, or timeout")
  func localCLICapabilityValidationFailsClosed() throws {
    let env = AIAdvisorClient.localCLIEnvironment(home: "/Users/test", inheritedEnv: [:])
    let fullHelp = AIAdvisorClient.requiredClaudeFlags.joined(separator: "\n")

    // Older CLI version (< 2.1.0) -> must fail closed before sending telemetry.
    #expect(throws: AIAdvisorError.self) {
      try AIAdvisorClient.validateCLICapabilities(
        for: .claude, executable: "/fake/claude", environment: env
      ) { req in
        if req.arguments == ["--version"] {
          return .init(ending: .exited(0), data: Data("1.9.9 (Claude Code)\n".utf8), errors: "")
        }
        return .init(ending: .exited(0), data: Data(fullHelp.utf8), errors: "")
      }
    }

    // Missing required isolation flag -> must throw unsupportedCLI before any telemetry is sent.
    #expect(throws: AIAdvisorError.self) {
      try AIAdvisorClient.validateCLICapabilities(
        for: .claude, executable: "/fake/claude", environment: env
      ) { req in
        if req.arguments == ["--version"] {
          return .init(ending: .exited(0), data: Data("2.1.330 (Claude Code)\n".utf8), errors: "")
        }
        return .init(
          ending: .exited(0),
          data: Data("--tools --strict-mcp-config --setting-sources".utf8), errors: "")
      }
    }

    // Non-zero exit or timeout -> must throw unsupportedCLI.
    #expect(throws: AIAdvisorError.self) {
      try AIAdvisorClient.validateCLICapabilities(
        for: .claude, executable: "/fake/claude", environment: env
      ) { _ in
        .init(ending: .timedOut, data: Data(), errors: "")
      }
    }

    // Verified version + all required flags present -> passes validation.
    try AIAdvisorClient.validateCLICapabilities(
      for: .claude, executable: "/fake/claude", environment: env
    ) { req in
      if req.arguments == ["--version"] {
        return .init(ending: .exited(0), data: Data("2.1.330 (Claude Code)\n".utf8), errors: "")
      }
      return .init(ending: .exited(0), data: Data(fullHelp.utf8), errors: "")
    }
  }

  @Test(
    "Controlled loopback capture verifies Claude CLI excludes user CLAUDE.md, memory, plugins and tools"
  )
  func localCLISentinelExclusionOnLoopbackEndpoint() throws {
    guard let claudePath = AIAdvisorCLITool.executablePath(for: .claude) else { return }

    // Create isolated fake HOME with sentinel CLAUDE.md, auto-memory, and plugin settings.
    let fakeHome = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-fake-home-\(UUID().uuidString)")
    let isolatedDir = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-iso-cwd-\(UUID().uuidString)")
    defer {
      try? FileManager.default.removeItem(at: fakeHome)
      try? FileManager.default.removeItem(at: isolatedDir)
    }
    let claudeDir = fakeHome.appendingPathComponent(".claude")
    let memoryDir = claudeDir.appendingPathComponent("projects/test/memory")
    try FileManager.default.createDirectory(at: memoryDir, withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: isolatedDir, withIntermediateDirectories: true)
    try Data("SENTINEL_CLAUDE_MD_999\n".utf8).write(
      to: claudeDir.appendingPathComponent("CLAUDE.md"))
    try Data("SENTINEL_MEMORY_888\n".utf8).write(
      to: memoryDir.appendingPathComponent("MEMORY.md"))
    try Data("{\"enabledPlugins\":{\"SENTINEL_PLUGIN_777\":true}}\n".utf8).write(
      to: claudeDir.appendingPathComponent("settings.json"))

    // Start a minimal loopback capture server using POSIX sockets on 127.0.0.1:0.
    let serverFD = socket(AF_INET, SOCK_STREAM, 0)
    try #require(serverFD >= 0)
    defer { close(serverFD) }

    var addr = sockaddr_in()
    addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    addr.sin_family = sa_family_t(AF_INET)
    addr.sin_addr.s_addr = inet_addr("127.0.0.1")
    addr.sin_port = 0
    let bindOK = withUnsafePointer(to: &addr) {
      $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
        bind(serverFD, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) == 0
      }
    }
    try #require(bindOK)
    try #require(listen(serverFD, 4) == 0)

    var boundAddr = sockaddr_in()
    var addrLen = socklen_t(MemoryLayout<sockaddr_in>.size)
    _ = withUnsafeMutablePointer(to: &boundAddr) {
      $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
        getsockname(serverFD, $0, &addrLen)
      }
    }
    let port = Int(UInt16(bigEndian: boundAddr.sin_port))

    final class CapturedRequests: @unchecked Sendable {
      private let lock = NSLock()
      private var bodies: [String] = []
      func append(_ body: String) {
        lock.lock()
        bodies.append(body)
        lock.unlock()
      }
      func clear() {
        lock.lock()
        bodies.removeAll()
        lock.unlock()
      }
      func all() -> [String] {
        lock.lock()
        defer { lock.unlock() }
        return bodies
      }
    }
    let captured = CapturedRequests()

    let serverQueue = DispatchQueue(label: "blitzclean.test.loopback")
    serverQueue.async {
      for _ in 0..<8 {
        let clientFD = accept(serverFD, nil, nil)
        if clientFD < 0 { break }
        var noSigPipe: Int32 = 1
        setsockopt(
          clientFD, SOL_SOCKET, SO_NOSIGPIPE, &noSigPipe, socklen_t(MemoryLayout<Int32>.size))
        var raw = Data()
        var buf = [UInt8](repeating: 0, count: 8192)
        var contentLength: Int?
        var headerEnd: Int?
        while true {
          let n = read(clientFD, &buf, buf.count)
          if n <= 0 { break }
          raw.append(buf, count: n)
          if headerEnd == nil, let range = raw.range(of: Data("\r\n\r\n".utf8)) {
            headerEnd = range.upperBound
            let headerStr = String(decoding: raw[..<range.lowerBound], as: UTF8.self)
            for line in headerStr.split(separator: "\r\n") {
              if line.lowercased().hasPrefix("content-length:") {
                contentLength = Int(
                  line.dropFirst("content-length:".count).trimmingCharacters(in: .whitespaces))
              }
            }
          }
          if let hEnd = headerEnd, let cLen = contentLength, raw.count >= hEnd + cLen {
            break
          }
        }
        if let hEnd = headerEnd {
          let body = String(decoding: raw[hEnd...], as: UTF8.self)
          if !body.isEmpty { captured.append(body) }
        }
        let jsonBody =
          "{\"id\":\"msg_test\",\"type\":\"message\",\"role\":\"assistant\",\"model\":\"claude-test\",\"content\":[{\"type\":\"text\",\"text\":\"OK_CAPTURED\"}],\"stop_reason\":\"end_turn\",\"usage\":{\"input_tokens\":5,\"output_tokens\":2}}"
        let httpResp =
          "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: \(jsonBody.utf8.count)\r\nConnection: close\r\n\r\n\(jsonBody)"
        _ = httpResp.withCString { ptr in write(clientFD, ptr, strlen(ptr)) }
        close(clientFD)
      }
    }

    var env = AIAdvisorClient.localCLIEnvironment(home: fakeHome.path, inheritedEnv: [:])
    var envMap = env.set
    envMap["ANTHROPIC_API_KEY"] = "test-loopback-only-0000"
    envMap["ANTHROPIC_BASE_URL"] = "http://127.0.0.1:\(port)"
    env = CommandRunner.Environment(set: envMap, removed: [], clearInherited: true)

    try AIAdvisorClient.validateCLICapabilities(
      for: .claude, executable: claudePath, environment: env)

    // 1. Positive control (without isolation flags): confirm Claude CLI discovers fakeHome CLAUDE.md.
    let unisolatedEnv = CommandRunner.Environment(
      set: [
        "PATH": envMap["PATH"] ?? "/opt/homebrew/bin:/usr/bin:/bin",
        "HOME": fakeHome.path,
        "TERM": "dumb",
        "ANTHROPIC_API_KEY": "test-loopback-only-0000",
        "ANTHROPIC_BASE_URL": "http://127.0.0.1:\(port)",
      ], removed: [], clearInherited: true)
    let controlResult = CommandRunner.run(
      .init(
        executable: claudePath, arguments: ["-p", "CONTROL_PROBE", "--output-format", "text"],
        timeout: 25, maximumBytes: 128 * 1_024, input: nil, environment: unisolatedEnv,
        currentDirectory: isolatedDir.path))
    #expect(controlResult.status == 0)
    let controlBodies = captured.all()
    #expect(controlBodies.contains { $0.contains("SENTINEL_CLAUDE_MD_999") })

    // 2. Production isolated invocation: verify empty tools and zero sentinel leakage.
    captured.clear()
    let args = AIAdvisorClient.cliArguments(
      for: .claude, prompt: "DIAGNOSE_SNAPSHOT_PAYLOAD", systemPrompt: "BLITZ_SYS_ONLY",
      isolatedDirectory: isolatedDir.path)
    let result = CommandRunner.run(
      .init(
        executable: claudePath, arguments: args, timeout: 25,
        maximumBytes: 128 * 1_024, input: nil, environment: env,
        currentDirectory: isolatedDir.path))
    #expect(result.status == 0)

    let bodies = captured.all()
    #expect(!bodies.isEmpty)
    for body in bodies {
      #expect(body.contains("DIAGNOSE_SNAPSHOT_PAYLOAD"))
      #expect(body.contains("\"tools\":[]"))
      #expect(!body.contains("SENTINEL_CLAUDE_MD_999"))
      #expect(!body.contains("SENTINEL_MEMORY_888"))
      #expect(!body.contains("SENTINEL_PLUGIN_777"))
    }
  }

  @Test("AIAdvisorConfig persists baseURL and model per provider without touching system Keychain")
  func aiAdvisorConfigPerProvider() throws {
    let suiteName = "blitzclean-advisor-test-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suiteName))
    defer { defaults.removePersistentDomain(forName: suiteName) }

    var keyStore: [String: String] = [:]
    let readKey: (String) -> String? = { keyStore[$0] }
    let writeKey: (String, String) -> Void = { value, account in
      if value.isEmpty { keyStore.removeValue(forKey: account) } else { keyStore[account] = value }
    }

    var cfg = try AIAdvisorConfig.load(defaults: defaults, readKey: readKey)
    #expect(cfg.provider == .localCLI)
    try cfg.switchProvider(to: .openAI, defaults: defaults, readKey: readKey, writeKey: writeKey)
    cfg.baseURL = "https://custom.openai.example/v1"
    cfg.model = "custom-gpt"
    cfg.apiKey = "test-key-openai"
    try cfg.save(defaults: defaults, writeKey: writeKey)

    try cfg.switchProvider(to: .anthropic, defaults: defaults, readKey: readKey, writeKey: writeKey)
    #expect(cfg.baseURL == AIAdvisorProvider.anthropic.defaultBaseURL)
    #expect(cfg.model == AIAdvisorProvider.anthropic.defaultModel)
    #expect(cfg.apiKey.isEmpty)

    try cfg.switchProvider(to: .openAI, defaults: defaults, readKey: readKey, writeKey: writeKey)
    #expect(cfg.baseURL == "https://custom.openai.example/v1")
    #expect(cfg.model == "custom-gpt")
    #expect(cfg.apiKey == "test-key-openai")
  }

  @Test("Spotlight cache exclusion only marks allowlisted cache dirs")
  func spotlightCacheExclusion() throws {
    let tmpHome = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-spotlight-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmpHome) }

    let gradleDir = tmpHome.appendingPathComponent(".gradle")
    let outsideDir = tmpHome.appendingPathComponent("Documents")
    try FileManager.default.createDirectory(at: gradleDir, withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: outsideDir, withIntermediateDirectories: true)

    let unexcluded = BackgroundLoadRules.unexcludedSpotlightCaches(home: tmpHome.path)
    #expect(unexcluded == [gradleDir.path])

    let msg = BackgroundLoadActions.excludeSpotlightCaches(
      [gradleDir.path, outsideDir.path], home: tmpHome.path)
    #expect(msg.contains("~/.gradle"))
    #expect(FileManager.default.fileExists(atPath: gradleDir.path + "/.metadata_never_index"))
    #expect(!FileManager.default.fileExists(atPath: outsideDir.path + "/.metadata_never_index"))
    #expect(BackgroundLoadRules.unexcludedSpotlightCaches(home: tmpHome.path).isEmpty)
  }

  @Test("SmartRestart rejects remote-debugging automation and reports structured lock cleanup")
  func smartRestartChromeSafety() throws {
    let chromeExe = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    let defaultProfile = "/Users/test/Library/Application Support/Google/Chrome"

    // Default-profile automation with --remote-debugging-pipe or --remote-debugging-port must be rejected.
    #expect(
      !SmartRestart.isPrimaryUserChrome(
        argv: [chromeExe, "--remote-debugging-pipe"], defaultProfileDir: defaultProfile))
    #expect(
      !SmartRestart.isPrimaryUserChrome(
        argv: [chromeExe, "--remote-debugging-port=9222", "--user-data-dir=\(defaultProfile)"],
        defaultProfileDir: defaultProfile))
    #expect(
      !SmartRestart.isPrimaryUserChrome(
        argv: [chromeExe, "--test-type"], defaultProfileDir: defaultProfile))

    let unique = SmartRestart.matchUserChrome(
      defaultProfileDir: defaultProfile,
      candidates: [
        (pid: 96474, argv: [chromeExe, "--user-data-dir", "/tmp/playwright-profile"]),
        (pid: 96475, argv: [chromeExe, "--remote-debugging-pipe"]),
        (pid: 29432, argv: [chromeExe]),
      ])
    #expect(unique == .unique(29432))

    let ambiguous = SmartRestart.matchUserChrome(
      defaultProfileDir: defaultProfile,
      candidates: [
        (pid: 29432, argv: [chromeExe]),
        (pid: 29433, argv: [chromeExe, "--user-data-dir=\(defaultProfile)"]),
      ])
    #expect(ambiguous == .ambiguous([29432, 29433]))

    let tmpProfile = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-chrome-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmpProfile) }
    try FileManager.default.createDirectory(at: tmpProfile, withIntermediateDirectories: true)

    let lock = tmpProfile.appendingPathComponent("SingletonLock").path
    let cookieRegularFile = tmpProfile.appendingPathComponent("SingletonCookie").path
    let socketDir = tmpProfile.appendingPathComponent("SingletonSocket").path
    try FileManager.default.createSymbolicLink(
      atPath: lock, withDestinationPath: "MacBook.local-1183")
    try Data("regular".utf8).write(to: URL(fileURLWithPath: cookieRegularFile))
    try FileManager.default.createDirectory(atPath: socketDir, withIntermediateDirectories: true)

    // Alive PID -> skippedAlivePID
    let aliveRes = SmartRestart.clearStaleChromeSingletonLocks(
      profileDir: tmpProfile.path, isPIDAlive: { _ in true })
    #expect(aliveRes.skippedAlivePID)
    #expect(aliveRes.removed.isEmpty)

    // Simulated unlink failure -> surfaced in `failed`
    let failedRes = SmartRestart.clearStaleChromeSingletonLocks(
      profileDir: tmpProfile.path, isPIDAlive: { _ in false }, unlinkEntry: { _ in -1 })
    #expect(failedRes.failed == ["SingletonLock"])
    #expect(failedRes.skippedNonSymlinks == ["SingletonCookie", "SingletonSocket"])

    // Real unlink on dead PID -> removes symlink only, keeps regular file and directory
    let okRes = SmartRestart.clearStaleChromeSingletonLocks(
      profileDir: tmpProfile.path, isPIDAlive: { _ in false })
    #expect(okRes.removed == ["SingletonLock"])
    #expect(okRes.failed.isEmpty)
    #expect(!SmartRestart.isSymbolicLink(atPath: lock))
    #expect(FileManager.default.fileExists(atPath: cookieRegularFile))
    #expect(FileManager.default.fileExists(atPath: socketDir))
  }

  @Test("AIAdvisorModel enforces generation binding and leftover identity on PID reuse")
  @MainActor
  func aiAdvisorModelGenerationAndIdentity() {
    let model = AIAdvisorModel()
    let originalID = DevProcessIdentity(
      process: RecoveryProcess(
        processID: 5555, owner: 501, startSeconds: 1000, startMicroseconds: 0, state: 2),
      executable: "/usr/bin/java")
    let reusedID = DevProcessIdentity(
      process: RecoveryProcess(
        processID: 5555, owner: 501, startSeconds: 2000, startMicroseconds: 0, state: 2),
      executable: "/usr/bin/python3")

    let originalLeftover = LeftoverProcess(
      identity: originalID, executableName: "java", title: "GradleDaemon",
      workingDirectory: nil, memoryBytes: 500_000_000, cpuPercent: 0)
    let reusedLeftover = LeftoverProcess(
      identity: reusedID, executableName: "python3", title: "python3",
      workingDirectory: nil, memoryBytes: 10_000_000, cpuPercent: 0)

    model.applyDiagnosis(
      .init(
        text: "Stop GradleDaemon", snapshot: "snap", actions: [],
        backgroundFindings: [], bootedSimulators: [], leftovers: [originalLeftover]))
    let gen1 = model.diagnosisGeneration
    #expect(gen1 == 1)
    #expect(model.canStartDiagnosis)
    #expect(model.staleExecutionReason(for: gen1) == nil)
    #expect(model.staleExecutionReason(for: gen1 - 1) != nil)
    #expect(model.validatedLeftover(pid: 5555, liveLeftovers: [originalLeftover]) != nil)
    #expect(model.validatedLeftover(pid: 5555, liveLeftovers: [reusedLeftover]) == nil)

    // Busy execution blocks starting a new diagnosis and stale completion cannot overwrite gen2.
    model.markExecuting("stop_leftover-5555")
    #expect(!model.canStartDiagnosis)
    model.applyDiagnosis(
      .init(
        text: "New diagnosis", snapshot: "snap2", actions: [],
        backgroundFindings: [], bootedSimulators: [], leftovers: []))
    #expect(model.diagnosisGeneration == 2)
    model.finishExecution(
      actionID: "stop_leftover-5555", expectedGeneration: gen1,
      outcome: .init(succeeded: true, message: "Old gen1 result"))
    #expect(model.outcomes["stop_leftover-5555"] == nil)
    #expect(model.canStartDiagnosis)
  }

  @Test("AIAdvisorActionParser parses valid HITL actions and rejects invalid or shell tags")
  func aiAdvisorActionParsing() {
    let reply = """
      Your Mac is swapping heavily because of the VM and idle Gradle daemon.

      <action kind="stop_vm" target="philedu-local-staging-arm" risk="caution" reason="Frees 16 GB RAM"/>
      <action kind="stop_leftover" target="GradleDaemon" pid="83692" risk="safe" reason="Idle 3h"/>
      <action kind="shutdown_simulators" risk="safe" reason="Booted iOS simulator idle"/>
      <action kind="shell" target="rm -rf /" risk="safe" reason="Should be ignored"/>
      <action kind="stop_leftover" target="NoPID" risk="safe" reason="Missing PID ignored"/>
      """

    let parsed = AIAdvisorActionParser.parse(reply)
    #expect(!parsed.cleanText.contains("<action"))
    #expect(parsed.cleanText.contains("swapping heavily"))
    #expect(parsed.actions.count == 3)
    #expect(parsed.actions[0].kind == .stopVM)
    #expect(parsed.actions[0].target == "philedu-local-staging-arm")
    #expect(parsed.actions[0].risk == .caution)
    #expect(parsed.actions[1].kind == .stopLeftover)
    #expect(parsed.actions[1].pid == 83692)
    #expect(parsed.actions[2].kind == .shutdownSimulators)
  }

  @Test(
    "AIAdvisorSnapshot omits chat titles, toolKey credentials, and LaunchAgent shell assignments")
  func aiAdvisorSnapshotSanitization() throws {
    var sensitiveThread = AIThread(
      id: "claude-100", tool: .claudeCode, name: "curl https://alice:supersecret@api.example.com",
      directory: "/Users/test/git/secret-proj", terminal: nil, startedAt: nil,
      processIDs: [100], memoryBytes: 500 * 1_024 * 1_024, cpuPercent: 5,
      isPaused: false, isDetached: true)
    sensitiveThread.sessionTitle = "Confidential M&A Discussion"

    let sensitiveConsumer = ResourceConsumer(
      id: "ai:claude-100", kind: .aiSession, name: "Confidential M&A Discussion",
      iconName: "Claude", processIDs: [100], memoryBytes: 500 * 1_024 * 1_024, cpuPercent: 5,
      directory: "/Users/test/git/secret-proj", isPaused: false, threadID: "claude-100")

    // Credential-bearing positional arg flowing through toolKey -> agentTools must NOT enter snapshot.
    let leakedToolKey = BackgroundLoadParser.toolKey("node mcp-server secret_token_xyz123") ?? "mcp"
    let toolFindings = BackgroundLoadRules.agentTools([
      .init(key: leakedToolKey, session: 1, bytes: 150 * 1_024 * 1_024),
      .init(key: leakedToolKey, session: 2, bytes: 150 * 1_024 * 1_024),
      .init(key: leakedToolKey, session: 3, bytes: 150 * 1_024 * 1_024),
    ])
    #expect(toolFindings.count == 1)

    // Shell-assignment LaunchAgent ProgramArguments flowing through LaunchService -> BackgroundLoadRules
    // must export only the opaque label, never `API_SECRET=hunter2`.
    let tmpPlist = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-secret-\(UUID().uuidString).plist")
    defer { try? FileManager.default.removeItem(at: tmpPlist) }
    let plistDict: [String: Any] = [
      "Label": "com.example.secret",
      "ProgramArguments": ["/bin/sh", "-c", "API_SECRET=hunter2 /usr/local/bin/helper"],
      "KeepAlive": true,
      "RunAtLoad": true,
    ]
    let plistData = try PropertyListSerialization.data(
      fromPropertyList: plistDict, format: .xml, options: 0)
    try plistData.write(to: tmpPlist)
    let launchSvc = try #require(LaunchService.read(tmpPlist.path))
    let launchFinding = try #require(
      BackgroundLoadRules.service(
        .init(
          service: launchSvc,
          state: LaunchState(processID: 4321, status: 0),
          memory: 300 * 1_024 * 1_024)))

    let text = AIAdvisorSnapshot.build(
      .init(
        snapshot: SystemSnapshot(
          SystemSnapshotInput(
            diskAvailable: 161 * 1_024 * 1_024 * 1_024,
            diskTotal: 926 * 1_024 * 1_024 * 1_024,
            ramAvailable: 4 * 1_024 * 1_024 * 1_024,
            ramTotal: 32 * 1_024 * 1_024 * 1_024,
            memoryPressure: .warning,
            cpuUsage: 0.72,
            thermalStatus: .nominal,
            updatedAt: .now)),
        sample: nil,
        pressure: PressureAssessment.checking,
        loadAverage: (14.5, 12.1, 10.0),
        coreCount: 10,
        consumers: [sensitiveConsumer],
        threads: [sensitiveThread],
        leftovers: [],
        backgroundFindings: toolFindings + [launchFinding] + [
          BackgroundFinding(
            id: "vm:1", kind: .virtualMachine, title: "Multipass VM · philedu",
            detail: "https://bob:topsecret@host.internal", value: "16 GB",
            bytes: 16 * 1_024 * 1_024 * 1_024, action: .stopVM("philedu"))
        ],
        bootedSimulators: []))

    #expect(text.contains("## System Vitals"))
    #expect(text.contains("Load avg: 14.50, 12.10, 10.00"))
    #expect(text.contains("Multipass VM philedu"))
    #expect(text.contains("Duplicate agent tool servers"))
    #expect(text.contains("label=com.example.secret"))
    #expect(!text.contains("Confidential M&A Discussion"))
    #expect(!text.contains("supersecret"))
    #expect(!text.contains("topsecret"))
    #expect(!text.contains("secret_token_xyz123"))
    #expect(!text.contains("API_SECRET"))
    #expect(!text.contains("hunter2"))
  }
}
