import AppKit
import Darwin
import Foundation

/// Load nobody started on purpose: login services, virtual machines, tool servers every agent session starts
/// again, jobs that keep failing, memory cleaners and apps macOS flagged for heavy disk writes. On October 25
/// these held several GB beside the builds that restarted this Mac, and none of them showed up as a project.
struct BackgroundFinding: Identifiable, Equatable, Sendable {
  enum Kind: Int, Comparable, Sendable {
    case memoryCleaner, virtualMachine, spotlightIndex, loginService, failingJob, agentTools,
      diskWriter

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    var symbol: String {
      switch self {
      case .memoryCleaner: "wand.and.stars"
      case .virtualMachine: "shippingbox"
      case .spotlightIndex: "magnifyingglass.circle"
      case .loginService: "arrow.clockwise.circle"
      case .failingJob: "exclamationmark.arrow.circlepath"
      case .agentTools: "square.stack.3d.up"
      case .diskWriter: "internaldrive"
      }
    }
  }

  enum Action: Equatable, Sendable {
    case turnOff(LaunchService)
    case stopVM(String)
    case excludeSpotlightCaches([String])
    case quit(Int32)
    case reveal(String)
  }

  let id: String
  let kind: Kind
  let title: String
  let detail: String
  let value: String?
  let bytes: UInt64
  let action: Action?
}

struct LaunchService: Equatable, Sendable {
  let label: String
  let plist: String
  let command: String
  let keepAlive: Bool
  let runAtLoad: Bool
  let interval: TimeInterval?
  let calendar: Bool

  static func read(_ path: String) -> Self? {
    guard let data = FileManager.default.contents(atPath: path),
      let plist = try? PropertyListSerialization.propertyList(from: data, format: nil)
        as? [String: Any],
      let label = plist["Label"] as? String
    else { return nil }
    let arguments = plist["ProgramArguments"] as? [String] ?? []
    let program = plist["Program"] as? String
    let keepAlive = (plist["KeepAlive"] as? Bool) ?? (plist["KeepAlive"] is [String: Any])
    return Self(
      label: label, plist: path, command: LaunchService.command(program.map { [$0] } ?? arguments),
      keepAlive: keepAlive, runAtLoad: plist["RunAtLoad"] as? Bool ?? false,
      interval: (plist["StartInterval"] as? Int).map(TimeInterval.init),
      calendar: plist["StartCalendarInterval"] != nil)
  }

  /// The script or binary a person recognizes, past `/bin/zsh -lc` style wrappers.
  static func command(_ arguments: [String]) -> String {
    let shells = Set(["bash", "zsh", "sh"])
    let meaningful = arguments.drop { argument in
      shells.contains(PathName.last(argument)) || argument.hasPrefix("-")
    }
    guard let first = meaningful.first ?? arguments.first else { return "" }
    return URL(fileURLWithPath: first.components(separatedBy: " ").first ?? first)
      .lastPathComponent
  }
}

struct LaunchState: Equatable, Sendable {
  let processID: Int32?
  let status: Int32
}

enum BackgroundLoadParser {
  /// Rows of `launchctl list`: PID or `-`, last exit status, label.
  static func launchStates(_ output: String) -> [String: LaunchState] {
    var states: [String: LaunchState] = [:]
    for line in output.split(separator: "\n").dropFirst() {
      let columns = line.split(separator: "\t", omittingEmptySubsequences: false)
      guard columns.count == 3, let status = Int32(columns[1]) else { continue }
      states[String(columns[2])] = LaunchState(processID: Int32(columns[0]), status: status)
    }
    return states
  }

  struct DiskWrite: Equatable, Sendable {
    let command: String
    let path: String
    let bytes: UInt64
    let seconds: TimeInterval

    /// The app a helper ships in, so Chrome and its helpers count once.
    var owner: String { ResourceOwnership.appName(path) ?? command }
    var isSystem: Bool { ["/System/", "/usr/", "/Library/Apple/"].contains { path.hasPrefix($0) } }
  }

  /// A macOS resource report for dirtied file-backed memory, as written to DiagnosticReports.
  static func diskWrite(_ text: String) -> DiskWrite? {
    guard text.contains("Event:            disk writes") || text.contains("Event: disk writes"),
      let command = value(.init(text: text, key: "Command:")),
      let writes = value(.init(text: text, key: "Writes:"))
    else { return nil }
    let parts = writes.split(separator: " ")
    guard parts.count >= 7, let amount = Double(parts[0]),
      let seconds = Double(parts[parts.firstIndex(of: "over").map { $0 + 1 } ?? 0])
    else { return nil }
    let unit: Double =
      switch parts[1] {
      case "KB": 1_000
      case "MB": 1_000_000
      case "GB": 1_000_000_000
      default: 1
      }
    return DiskWrite(
      command: command, path: value(.init(text: text, key: "Path:")) ?? "",
      bytes: UInt64(amount * unit), seconds: seconds)
  }

  struct ValueInput {
    let text: String
    let key: String
  }

  private static func value(_ input: ValueInput) -> String? {
    for line in input.text.split(separator: "\n", maxSplits: 80) where line.hasPrefix(input.key) {
      return line.dropFirst(input.key.count).trimmingCharacters(in: .whitespaces)
    }
    return nil
  }

  /// Extracts a Multipass VM instance name from QEMU command-line arguments.
  static func multipassVMName(_ arguments: String) -> String? {
    let markers = [
      "/multipassd/qemu/vault/instances/",
      "/multipassd/vault/instances/",
    ]
    for marker in markers {
      guard let range = arguments.range(of: marker) else { continue }
      let tail = arguments[range.upperBound...]
      let name = String(tail.prefix { $0 != "/" && !$0.isWhitespace })
      if isValidVMName(name) { return name }
    }
    return nil
  }

  static func isValidVMName(_ name: String) -> Bool {
    guard let first = name.first, first.isASCII, first.isLetter || first.isNumber,
      name.count <= 64
    else { return false }
    return name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
  }

  /// Names a tool server by what it runs, so copies started by different sessions group together:
  /// launchers and runtimes drop, paths become their last component, URLs their host, versions go.
  static func toolKey(_ command: String) -> String? {
    let launchers = Set([
      "npm", "npx", "exec", "node", "uv", "uvx", "tool", "run", "bun", "bunx", "java",
    ])
    let valued = Set(["-classpath", "-cp", "--header", "-H", "--require", "-r", "--with", "--from"])
    var tokens: [String] = []
    var skipNext = false
    for argument in command.split(separator: " ").map(String.init) {
      if skipNext {
        skipNext = false
        continue
      }
      if argument.hasPrefix("-") {
        if !tokens.isEmpty { break }
        skipNext = valued.contains(argument)
        continue
      }
      let name: String
      if let url = URL(string: argument), url.scheme?.hasPrefix("http") == true, let host = url.host
      {
        name = host
      } else {
        let last = PathName.last(argument)
        let unversioned = last.split(separator: "@").first ?? Substring(last)
        name = String(unversioned.split(separator: ".").first ?? unversioned)
      }
      guard !name.isEmpty, !launchers.contains(name), !name.lowercased().hasPrefix("python")
      else { continue }
      tokens.append(name)
      if tokens.count == 2 { break }
    }
    return tokens.isEmpty ? nil : tokens.joined(separator: " ")
  }
}

enum BackgroundLoadRules {
  static let memoryCleaners = ["Memory Clean", "Memory Cleaner", "iBoostUp", "Memory Diag"]
  static let serviceFloor: UInt64 = 200 * 1_024 * 1_024
  static let toolFloor: UInt64 = 300 * 1_024 * 1_024
  static let diskFloor: UInt64 = 30_000_000_000

  struct ServiceInput {
    let service: LaunchService
    let state: LaunchState?
    let memory: UInt64
  }

  static func service(_ input: ServiceInput, language: AppLanguage = .en) -> BackgroundFinding? {
    let service = input.service
    let id = "launch:\(service.label)"
    if input.state?.processID == nil, let status = input.state?.status, status != 0,
      service.interval != nil || service.calendar || service.keepAlive
    {
      let reason = Self.exitReason(status, language: language)
      let detail =
        if let interval = service.interval {
          L10n.format(
            "Fails every %@ · %@ · %@", Self.duration(interval, language: language), reason,
            service.label, language: language)
        } else {
          L10n.format("Fails · %@ · %@", reason, service.label, language: language)
        }
      return BackgroundFinding(
        id: id, kind: .failingJob, title: service.command,
        detail: detail,
        value: nil, bytes: 0, action: .turnOff(service))
    }
    guard input.state?.processID != nil, service.keepAlive || service.runAtLoad,
      input.memory >= serviceFloor
    else { return nil }
    return BackgroundFinding(
      id: id, kind: .loginService, title: service.command,
      detail: service.keepAlive
        ? L10n.format(
          "Starts at login and restarts when it exits · %@", service.label, language: language)
        : L10n.format("Starts at login · %@", service.label, language: language),
      value: ByteText.compact(input.memory), bytes: input.memory, action: .turnOff(service))
  }

  struct ToolCopy: Equatable, Sendable {
    let key: String
    let session: Int32
    let bytes: UInt64
  }

  /// A tool server is worth naming once three sessions each run their own copy.
  static func agentTools(_ copies: [ToolCopy], language: AppLanguage = .en) -> [BackgroundFinding] {
    Dictionary(grouping: copies, by: \.key).compactMap { key, copies in
      let sessions = Set(copies.map(\.session)).count
      let bytes = copies.reduce(0) { $0 + $1.bytes }
      guard sessions >= 3, bytes >= toolFloor else { return nil }
      return BackgroundFinding(
        id: "tools:\(key)", kind: .agentTools, title: key,
        detail: L10n.format(
          "%d copies, one per agent session · load it only in the repos that use it",
          copies.count, language: language),
        value: ByteText.compact(bytes), bytes: bytes, action: nil)
    }
  }

  struct DiskInput {
    let reports: [(path: String, date: Date, write: BackgroundLoadParser.DiskWrite)]
  }

  static func diskWriters(_ input: DiskInput, language: AppLanguage = .en) -> [BackgroundFinding] {
    Dictionary(
      grouping: input.reports.filter { !$0.write.isSystem }, by: \.write.owner
    ).compactMap { command, reports in
      guard let worst = reports.max(by: { $0.write.bytes < $1.write.bytes }),
        worst.write.bytes >= diskFloor
      else { return nil }
      let times =
        reports.count == 1
        ? L10n.tr("once", language: language)
        : L10n.format("%d times", reports.count, language: language)
      return BackgroundFinding(
        id: "disk:\(command)", kind: .diskWriter, title: command,
        detail: L10n.format(
          "Wrote %@ in %@ · macOS flagged it %@ this week",
          ByteText.compact(worst.write.bytes),
          Self.duration(worst.write.seconds, language: language),
          times, language: language),
        value: ByteText.compact(worst.write.bytes), bytes: worst.write.bytes,
        action: .reveal(worst.path))
    }
  }

  static func duration(_ seconds: TimeInterval, language: AppLanguage = .en) -> String {
    let minutes = Int(seconds / 60)
    if minutes < 1 { return L10n.format("%ds", Int(seconds), language: language) }
    if minutes < 60 { return L10n.format("%d min", minutes, language: language) }
    return L10n.format("%d h", minutes / 60, language: language)
  }

  static func exitReason(_ status: Int32, language: AppLanguage = .en) -> String {
    switch status {
    case 127: L10n.tr("command not found (exit 127)", language: language)
    case 126: L10n.tr("not executable (exit 126)", language: language)
    case let signal where signal < 0:
      L10n.format("killed by signal %d", -signal, language: language)
    default: L10n.format("exit %d", status, language: language)
    }
  }

  static let spotlightCacheSubpaths = [
    ".gradle",
    "Library/Developer/CoreSimulator",
    ".npm",
    ".cache",
  ]

  static func unexcludedSpotlightCaches(home: String) -> [String] {
    let fm = FileManager.default
    return spotlightCacheSubpaths.compactMap { sub in
      let dir = home + "/" + sub
      var isDir: ObjCBool = false
      guard fm.fileExists(atPath: dir, isDirectory: &isDir), isDir.boolValue else { return nil }
      let marker = dir + "/.metadata_never_index"
      return fm.fileExists(atPath: marker) ? nil : dir
    }
  }

  static func spotlightFinding(
    resources: [ResourceProcess], home: String, language: AppLanguage = .en
  ) -> BackgroundFinding? {
    let spotlightNames = Set(["mds", "mds_stores", "mdworker_shared", "mdworker"])
    let workers = resources.filter { spotlightNames.contains($0.name) }
    let cpu = workers.reduce(0.0) { $0 + $1.cpuPercent }
    let bytes = workers.reduce(UInt64(0)) { $0 + ($1.memoryBytes ?? 0) }
    let unexcluded = unexcludedSpotlightCaches(home: home)
    guard !unexcluded.isEmpty, cpu >= 20 || workers.count >= 4 else { return nil }
    let shortNames = unexcluded.map { $0.replacingOccurrences(of: home + "/", with: "~/") }
    return BackgroundFinding(
      id: "spotlight:caches", kind: .spotlightIndex,
      title: L10n.tr("Spotlight indexing dev caches", language: language),
      detail: L10n.format(
        "%d workers (%d%% CPU) · exclude %@", workers.count, Int(cpu.rounded()),
        shortNames.joined(separator: ", "), language: language),
      value: bytes > 0 ? ByteText.compact(bytes) : "\(Int(cpu.rounded()))% CPU",
      bytes: bytes, action: .excludeSpotlightCaches(unexcluded))
  }

  static func ordered(_ findings: [BackgroundFinding]) -> [BackgroundFinding] {
    findings.sorted { left, right in
      left.kind != right.kind ? left.kind < right.kind : left.bytes > right.bytes
    }
  }
}

enum BackgroundLoadScanner {
  struct Input: Sendable {
    let resources: [ResourceProcess]
    let home: String
    let reports: String
  }

  static func scan(_ input: Input, language: AppLanguage = .en) -> [BackgroundFinding] {
    let tree = LiveProcessTree.read()
    func treeBytes(_ root: Int32) -> UInt64 {
      tree.descendants([root]).reduce(0) { $0 + (ProcessFootprint.bytes($1) ?? 0) }
    }
    var findings: [BackgroundFinding] = []

    let states = BackgroundLoadParser.launchStates(
      CommandRunner.run(
        .init(
          executable: "/bin/launchctl", arguments: ["list"], timeout: 5,
          maximumBytes: 2 * 1_024 * 1_024, input: nil, environment: .inherited)
      ).text)
    let agents = input.home + "/Library/LaunchAgents"
    let plists = (try? FileManager.default.contentsOfDirectory(atPath: agents)) ?? []
    for name in plists where name.hasSuffix(".plist") {
      guard let service = LaunchService.read(agents + "/" + name) else { continue }
      let state = states[service.label]
      if let finding = BackgroundLoadRules.service(
        .init(service: service, state: state, memory: state?.processID.map(treeBytes) ?? 0),
        language: language)
      {
        findings.append(finding)
      }
    }

    let psOutput = CommandRunner.run(
      .init(
        executable: "/bin/ps", arguments: ["-axwwo", "pid=,rss=,args="], timeout: 8,
        maximumBytes: 8 * 1_024 * 1_024, input: nil, environment: .inherited)
    ).text
    let allProcesses = Self.parseAllProcesses(psOutput)
    let commands = Dictionary(
      allProcesses.map { ($0.pid, $0.arguments) }, uniquingKeysWith: { a, _ in a })

    var seenVMPIDs = Set<Int32>()
    for resource in input.resources
    where resource.executable.contains("Virtualization.VirtualMachine")
      || resource.name.hasPrefix("qemu-system")
    {
      seenVMPIDs.insert(resource.id)
      let bytes = resource.memoryBytes ?? 0
      let vmName = commands[resource.id].flatMap(BackgroundLoadParser.multipassVMName)
      let title =
        vmName.map { L10n.format("Multipass VM · %@", $0, language: language) }
        ?? L10n.tr("Virtual machine", language: language)
      let detail =
        if let vmName {
          L10n.format(
            "Holds its memory until stopped · multipass stop %@", vmName, language: language)
        } else {
          L10n.format(
            "Holds its memory until stopped · %@", resource.owner, language: language)
        }
      findings.append(
        .init(
          id: "vm:\(resource.id)", kind: .virtualMachine, title: title,
          detail: detail, value: ByteText.compact(bytes), bytes: bytes,
          action: vmName.map { .stopVM($0) }))
    }

    // Multipass QEMU VMs typically run as root, outside current-UID input.resources.
    findings += Self.multipassVMFindings(
      fromAllProcesses: allProcesses, excludingPIDs: seenVMPIDs,
      footprintLookup: { ProcessFootprint.bytes($0) }, language: language)

    if let spotlight = BackgroundLoadRules.spotlightFinding(
      resources: input.resources, home: input.home, language: language)
    {
      findings.append(spotlight)
    }

    for app in NSWorkspace.shared.runningApplications {
      guard let name = app.localizedName,
        BackgroundLoadRules.memoryCleaners.contains(where: { name.hasPrefix($0) })
      else { continue }
      findings.append(
        .init(
          id: "cleaner:\(app.processIdentifier)", kind: .memoryCleaner, title: name,
          detail: L10n.tr(
            "Purging caches makes macOS read files again and does not free the memory builds hold",
            language: language),
          value: nil, bytes: 0, action: .quit(app.processIdentifier)))
    }

    let children = Dictionary(grouping: input.resources, by: \.parentProcessID)
    func subtreeBytes(_ root: ResourceProcess) -> UInt64 {
      (root.memoryBytes ?? 0) + children[root.id, default: []].reduce(0) { $0 + subtreeBytes($1) }
    }
    let agentNames = Set(["claude", "codex"])
    let wrappers = Set(["zsh", "bash", "sh", "login", "caffeinate"])
    var copies: [BackgroundLoadRules.ToolCopy] = []
    for session in input.resources where agentNames.contains(session.name) {
      for tool in children[session.id, default: []]
      where !agentNames.contains(tool.name) && !wrappers.contains(tool.name) {
        guard let key = commands[tool.id].flatMap(BackgroundLoadParser.toolKey) else { continue }
        copies.append(.init(key: key, session: session.id, bytes: subtreeBytes(tool)))
      }
    }
    findings += BackgroundLoadRules.agentTools(copies, language: language)

    let weekAgo = Date.now.addingTimeInterval(-7 * 86_400)
    let files = (try? FileManager.default.contentsOfDirectory(atPath: input.reports)) ?? []
    var reports: [(path: String, date: Date, write: BackgroundLoadParser.DiskWrite)] = []
    for name in files where name.hasSuffix(".diag") {
      let path = input.reports + "/" + name
      guard
        let date = (try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate]
          as? Date, date > weekAgo,
        let handle = FileHandle(forReadingAtPath: path)
      else { continue }
      let head = String(decoding: handle.readData(ofLength: 4_096), as: UTF8.self)
      try? handle.close()
      if let write = BackgroundLoadParser.diskWrite(head) {
        reports.append((path, date, write))
      }
    }
    findings += BackgroundLoadRules.diskWriters(.init(reports: reports), language: language)
    return BackgroundLoadRules.ordered(findings)
  }

  struct ProcessRow: Equatable, Sendable {
    let pid: Int32
    let rssKilobytes: UInt64
    let arguments: String
  }

  static func parseAllProcesses(_ psOutput: String) -> [ProcessRow] {
    var rows: [ProcessRow] = []
    for line in psOutput.split(separator: "\n") {
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      guard !trimmed.isEmpty else { continue }
      let parts = trimmed.split(
        maxSplits: 2, omittingEmptySubsequences: true, whereSeparator: \.isWhitespace)
      guard parts.count == 3, let pid = Int32(parts[0]), let rss = UInt64(parts[1]) else {
        continue
      }
      rows.append(ProcessRow(pid: pid, rssKilobytes: rss, arguments: String(parts[2])))
    }
    return rows
  }

  static func multipassVMFindings(
    fromAllProcesses rows: [ProcessRow],
    excludingPIDs: Set<Int32>,
    footprintLookup: (Int32) -> UInt64?,
    language: AppLanguage = .en
  ) -> [BackgroundFinding] {
    var result: [BackgroundFinding] = []
    for row in rows where !excludingPIDs.contains(row.pid) {
      guard row.arguments.contains("qemu-system"),
        let vmName = BackgroundLoadParser.multipassVMName(row.arguments)
      else { continue }
      let bytes = footprintLookup(row.pid) ?? (row.rssKilobytes * 1_024)
      result.append(
        BackgroundFinding(
          id: "vm:\(row.pid)", kind: .virtualMachine,
          title: L10n.format("Multipass VM · %@", vmName, language: language),
          detail: L10n.format(
            "Holds its memory until stopped · multipass stop %@", vmName, language: language),
          value: ByteText.compact(bytes), bytes: bytes, action: .stopVM(vmName)))
    }
    return result
  }
}

enum BackgroundLoadActions {
  static let disabledFolder = "Disabled by BlitzClean"

  private final class PlistLockTable: @unchecked Sendable {
    private let tableLock = NSLock()
    private var locks: [String: NSLock] = [:]

    func withLock<T>(for path: String, _ body: () -> T) -> T {
      let url = URL(fileURLWithPath: path)
      let canonicalParent = url.deletingLastPathComponent().resolvingSymlinksInPath()
      let key = canonicalParent.appendingPathComponent(url.lastPathComponent).standardizedFileURL
        .path
      tableLock.lock()
      let pathLock: NSLock
      if let existing = locks[key] {
        pathLock = existing
      } else {
        let created = NSLock()
        locks[key] = created
        pathLock = created
      }
      tableLock.unlock()
      pathLock.lock()
      defer { pathLock.unlock() }
      return body()
    }
  }

  private static let plistLocks = PlistLockTable()

  struct ActionResult: Equatable, Sendable {
    let succeeded: Bool
    let message: String
  }

  /// Unloads a login service and moves its plist aside, so it stays off after a restart and moving the
  /// file back turns it on again.
  static func turnOff(
    _ service: LaunchService,
    runCommand: (CommandRunner.Request) -> CommandRunner.Output = CommandRunner.run
  ) -> String {
    turnOffResult(service, language: .en, runCommand: runCommand).message
  }

  static func turnOffResult(
    _ service: LaunchService,
    language: AppLanguage = L10n.currentLanguage,
    runCommand: (CommandRunner.Request) -> CommandRunner.Output = CommandRunner.run
  ) -> ActionResult {
    plistLocks.withLock(for: service.plist) {
      let domain = "gui/\(getuid())/\(service.label)"
      let bootout = runCommand(
        .init(
          executable: "/bin/launchctl", arguments: ["bootout", domain], timeout: 10,
          maximumBytes: 65_536, input: nil, environment: .inherited))
      let listResult = runCommand(
        .init(
          executable: "/bin/launchctl", arguments: ["list"], timeout: 5,
          maximumBytes: 2 * 1_024 * 1_024, input: nil, environment: .inherited))
      let listHeaderValid = listResult.text.hasPrefix("PID\tStatus\tLabel")
      let verifiedList = listResult.ending == .exited(0) && listHeaderValid
      let states = verifiedList ? BackgroundLoadParser.launchStates(listResult.text) : [:]
      let stillLoaded = states[service.label] != nil
      let stillRunning = states[service.label]?.processID != nil
      let bootoutVerified = bootout.ending == .exited(0) && verifiedList && !stillRunning

      let fm = FileManager.default
      let source = URL(fileURLWithPath: service.plist)
      let folder = source.deletingLastPathComponent().appendingPathComponent(disabledFolder)
      let destination = folder.appendingPathComponent(source.lastPathComponent)
      let sourceExists = fm.fileExists(atPath: source.path)
      let destinationExists = fm.fileExists(atPath: destination.path)

      func verificationFailureResult() -> ActionResult {
        if !verifiedList {
          let listReason: String =
            switch listResult.ending {
            case .timedOut: L10n.tr("launchctl list timed out", language: language)
            case .exited(let code) where code != 0:
              L10n.format("launchctl list exited %d", code, language: language)
            default: L10n.tr("launchctl list output was malformed", language: language)
            }
          return .init(
            succeeded: false,
            message: L10n.format(
              "Disabled %@ for future logins (moved to LaunchAgents/%@), but could not verify whether the running instance stopped (%@).",
              service.command, disabledFolder, listReason, language: language))
        }
        let errText = bootout.errors.trimmingCharacters(in: .whitespacesAndNewlines)
        let reason =
          errText.isEmpty
          ? L10n.format("exit %d", bootout.status, language: language) : errText
        return .init(
          succeeded: false,
          message: L10n.format(
            "Disabled %@ for future logins (moved to LaunchAgents/%@), but stopping the running instance failed (%@).",
            service.command, disabledFolder, reason, language: language))
      }

      if !sourceExists, destinationExists {
        if verifiedList, !stillLoaded {
          return .init(
            succeeded: true,
            message: L10n.format(
              "%@ is already turned off. To turn it on again, move it back from LaunchAgents/%@.",
              service.command, disabledFolder, language: language))
        }
        return verificationFailureResult()
      }

      do {
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        if destinationExists {
          _ = try fm.replaceItemAt(destination, withItemAt: source)
        } else {
          try fm.moveItem(at: source, to: destination)
        }
        if bootoutVerified {
          return .init(
            succeeded: true,
            message: L10n.format(
              "Turned off %@. To turn it on again, move it back from LaunchAgents/%@.",
              service.command, disabledFolder, language: language))
        }
        if bootout.ending == .exited(0), !verifiedList {
          return verificationFailureResult()
        }
        let errText = bootout.errors.trimmingCharacters(in: .whitespacesAndNewlines)
        let reason =
          errText.isEmpty
          ? L10n.format("exit %d", bootout.status, language: language) : errText
        return .init(
          succeeded: false,
          message: L10n.format(
            "Disabled %@ for future logins (moved to LaunchAgents/%@), but stopping the running instance failed (%@).",
            service.command, disabledFolder, reason, language: language))
      } catch {
        return .init(
          succeeded: false,
          message: bootoutVerified
            ? L10n.format(
              "Stopped %@, but couldn't move its file: %@", service.command,
              error.localizedDescription, language: language)
            : L10n.format(
              "Could not stop or disable %@: %@", service.command, error.localizedDescription,
              language: language))
      }
    }
  }

  static func multipassBinary() -> String? {
    for path in ["/usr/local/bin/multipass", "/opt/homebrew/bin/multipass"]
    where FileManager.default.isExecutableFile(atPath: path) {
      return path
    }
    return nil
  }

  static func stopMultipassVM(_ name: String) -> String {
    stopMultipassVMResult(name, language: .en).message
  }

  static func stopMultipassVMResult(
    _ name: String, language: AppLanguage = L10n.currentLanguage
  ) -> ActionResult {
    guard BackgroundLoadParser.isValidVMName(name) else {
      return .init(
        succeeded: false, message: L10n.format("Invalid VM name: %@.", name, language: language))
    }
    guard let binary = multipassBinary() else {
      return .init(
        succeeded: false,
        message: L10n.format(
          "Multipass CLI not found. Stop %@ from Multipass directly.", name, language: language))
    }
    let result = CommandRunner.run(
      .init(
        executable: binary, arguments: ["stop", name], timeout: 30,
        maximumBytes: 65_536, input: nil, environment: .inherited))
    if result.status == 0 {
      return .init(
        succeeded: true,
        message: L10n.format("Stopped Multipass VM %@.", name, language: language))
    }
    let stdout = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
    let stderr = result.errors.trimmingCharacters(in: .whitespacesAndNewlines)
    let detail = stdout.isEmpty ? stderr : stdout
    return .init(
      succeeded: false,
      message: detail.isEmpty
        ? L10n.format(
          "Could not stop Multipass VM %@ (exit %d).", name, result.status, language: language)
        : L10n.format("Could not stop %@: %@", name, detail, language: language))
  }

  static func excludeSpotlightCaches(_ dirs: [String], home: String = NSHomeDirectory()) -> String {
    excludeSpotlightCachesResult(dirs, home: home, language: .en).message
  }

  static func excludeSpotlightCachesResult(
    _ dirs: [String], home: String = NSHomeDirectory(), language: AppLanguage = L10n.currentLanguage
  ) -> ActionResult {
    let allowed = Set(BackgroundLoadRules.spotlightCacheSubpaths.map { home + "/" + $0 })
    var marked: [String] = []
    for dir in dirs where allowed.contains(dir) {
      let marker = dir + "/.metadata_never_index"
      if FileManager.default.createFile(atPath: marker, contents: Data()) {
        marked.append(dir.replacingOccurrences(of: home + "/", with: "~/"))
      }
    }
    if marked.isEmpty {
      return .init(
        succeeded: false,
        message: L10n.tr("No eligible cache directories were updated.", language: language))
    }
    return .init(
      succeeded: true,
      message: L10n.format(
        "Excluded from Spotlight: %@.", marked.joined(separator: ", "), language: language))
  }
}

@MainActor
final class BackgroundLoadModel: ObservableObject {
  @Published private(set) var findings: [BackgroundFinding] = []
  @Published private(set) var scannedAt: Date?
  @Published var message: String?
  @Published private(set) var stoppingVMs: Set<String> = []
  @Published private(set) var turningOffServices: Set<String> = []
  private var isScanning = false
  private var pendingScan: (resources: [ResourceProcess], language: AppLanguage)?
  private var requestedLanguage: AppLanguage?
  private let scanner:
    @Sendable (BackgroundLoadScanner.Input, AppLanguage) async -> [BackgroundFinding]
  private let turnOffRunner:
    @Sendable (LaunchService, AppLanguage) async -> BackgroundLoadActions.ActionResult

  init(
    scanner:
      @escaping @Sendable (BackgroundLoadScanner.Input, AppLanguage) async ->
      [BackgroundFinding] = { input, language in
        await Task.detached(priority: .utility) {
          BackgroundLoadScanner.scan(input, language: language)
        }.value
      },
    turnOffRunner:
      @escaping @Sendable (LaunchService, AppLanguage) async ->
      BackgroundLoadActions.ActionResult = { service, language in
        await Task.detached(priority: .userInitiated) {
          BackgroundLoadActions.turnOffResult(service, language: language)
        }.value
      }
  ) {
    self.scanner = scanner
    self.turnOffRunner = turnOffRunner
  }

  func scan(_ resources: [ResourceProcess], language: AppLanguage? = nil) {
    let activeLanguage = language ?? AppLocalization.shared.language
    requestedLanguage = activeLanguage
    pendingScan = (resources, activeLanguage)
    guard !isScanning else { return }
    isScanning = true
    let home = FileManager.default.homeDirectoryForCurrentUser.path
    Task {
      while let current = pendingScan {
        pendingScan = nil
        let input = BackgroundLoadScanner.Input(
          resources: current.resources, home: home,
          reports: "/Library/Logs/DiagnosticReports")
        let result = await scanner(input, current.language)
        if requestedLanguage == current.language {
          if result != self.findings { self.findings = result }
          scannedAt = .now
        }
      }
      isScanning = false
    }
  }

  func perform(_ request: PerformRequest) {
    let activeLanguage = AppLocalization.shared.language
    switch request.action {
    case .turnOff(let service):
      guard !turningOffServices.contains(service.label) else { return }
      turningOffServices.insert(service.label)
      let runner = turnOffRunner
      Task {
        let result = await runner(service, activeLanguage)
        self.turningOffServices.remove(service.label)
        self.message = result.message
        request.onRefresh?()
        self.scan(request.resources, language: AppLocalization.shared.language)
      }
      return
    case .stopVM(let name):
      guard !stoppingVMs.contains(name) else { return }
      stoppingVMs.insert(name)
      Task {
        let result = await Task.detached(priority: .userInitiated) {
          BackgroundLoadActions.stopMultipassVMResult(name, language: activeLanguage)
        }.value
        self.stoppingVMs.remove(name)
        self.message = result.message
        request.onRefresh?()
        self.scan(request.resources, language: AppLocalization.shared.language)
      }
      return
    case .excludeSpotlightCaches(let dirs):
      message =
        BackgroundLoadActions.excludeSpotlightCachesResult(dirs, language: activeLanguage)
        .message
    case .quit(let processID):
      let quit = NSRunningApplication(processIdentifier: processID)?.terminate() == true
      message =
        quit
        ? L10n.format("Quit %@.", request.title, language: activeLanguage)
        : L10n.format(
          "%@ didn't quit. Quit it from its menu.", request.title, language: activeLanguage)
    case .reveal(let path):
      Finder.reveal(path)
      return
    }
    scan(request.resources, language: activeLanguage)
  }

  struct PerformRequest {
    let action: BackgroundFinding.Action
    let title: String
    let resources: [ResourceProcess]
    var onRefresh: (() -> Void)? = nil
  }
}
