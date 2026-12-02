import Foundation

/// What an Overview button does. The view performs it; building problems never touches a model.
enum OverviewFix {
  case freeDisk([DriveUnit])
  case closeIdle([ResourceConsumer])
  case stop(ResourceConsumer)
  case pause(ResourceConsumer)
  case quitAgents([AIThread])
  case open(CleanPage)
  case dismissRestart(RestartReport)
  case stopBuild(BuildBrakeEntry)
  case openDrive
  case openCleanup(StorageCleanupFocus)
}

struct OverviewLink {
  let title: String
  let fix: OverviewFix
}

/// One problem on Overview, said plainly, with the one button that fixes it.
struct OverviewProblem: Identifiable {
  let id: String
  let symbol: String
  /// The problem, such as "Your disk is almost full".
  let title: String
  /// Why it matters and what the button does, in one sentence.
  let detail: String
  /// 2 when the Mac is already struggling, 1 when it soon will, 0 when it is only worth doing.
  let urgency: Int
  let fixTitle: String
  var fixSymbol: String? = nil
  let fix: OverviewFix
  /// What the fix touches, such as "Old iOS simulators (iOS 18.4) · 9 GB"; nil when it is obvious.
  let includes: String?
  /// Smaller follow-ups that need a look first, shown as quiet links.
  let more: [OverviewLink]
}

enum OverviewProblems {
  /// Everything Overview decides from, read once per render.
  struct Input {
    let diskAvailable: UInt64
    let diskTotal: UInt64
    let units: [DriveUnit]
    /// iOS downloads macOS protects; named, never offered.
    let protectedRuntimePaths: Set<String>
    let dependencyBytes: UInt64
    let oldFileBytes: UInt64
    let ramAvailable: UInt64
    let swapBytes: UInt64
    let memory: BlitzStatusTone
    let idle: [ResourceConsumer]
    /// The largest memory user that can be stopped, with its verb (Quit or Stop).
    let largest: (consumer: ResourceConsumer, verb: String)?
    let detachedAgents: [AIThread]
    let agents: AgentBudget
    /// A program pinned at high CPU for minutes.
    let runaway: ResourceConsumer?
    let frozenApps: Int
    /// The last restart nobody dismissed, from the kernel's panic report.
    let restart: RestartReport?
    /// Builds paused so long that memory can no longer release them.
    let stuckBuilds: [BuildBrakeEntry]
  }

  static func make(_ input: Input, language: AppLanguage = .en) -> [OverviewProblem] {
    order(
      [
        restart(input, language: language), stuckBuild(input, language: language),
        disk(input, language: language), memory(input, language: language),
        agents(input, language: language), cpu(input, language: language),
        apps(input, language: language),
      ].compactMap { $0 })
  }

  /// The worst problem first; ties keep the order they were found in (disk, memory, agents, CPU, apps).
  static func order(_ problems: [OverviewProblem]) -> [OverviewProblem] {
    problems.enumerated().sorted {
      $0.element.urgency != $1.element.urgency
        ? $0.element.urgency > $1.element.urgency : $0.offset < $1.offset
    }.map(\.element)
  }

  private static func restart(_ input: Input, language: AppLanguage) -> OverviewProblem? {
    guard let report = input.restart else { return nil }
    let kills =
      report.memoryKills > 0
      ? " "
        + L10n.format(
          "macOS had already closed apps %d times in the hours before.", report.memoryKills,
          language: language) : ""
    let brake =
      BuildBrakePolicy.enabled
      ? " "
        + L10n.tr(
          "The build brake now pauses builds like these before memory runs out.",
          language: language)
      : " "
        + L10n.tr(
          "Turn on \"Pause builds before memory runs out\" in Settings to stop builds like these first.",
          language: language)
    let lead =
      report.memoryRanOut
      ? L10n.format("These held the most memory: %@.", report.summary, language: language)
      : "\(report.reason)."
    return OverviewProblem(
      id: "restart", symbol: "exclamationmark.arrow.triangle.2.circlepath", title: report.title,
      detail: lead + kills + (report.memoryRanOut ? brake : ""),
      urgency: 1, fixTitle: L10n.tr("Got It", language: language), fix: .dismissRestart(report),
      includes: report.memoryRanOut
        ? L10n.format("Kernel: %@", report.reason, language: language) : nil,
      more: [
        .init(
          title: L10n.tr("See what uses memory now", language: language), fix: .open(.memory))
      ])
  }

  private static func stuckBuild(_ input: Input, language: AppLanguage) -> OverviewProblem? {
    guard let entry = input.stuckBuilds.max(by: { $0.process.footprint < $1.process.footprint })
    else { return nil }
    let size = ByteText.compact(entry.process.footprint)
    return OverviewProblem(
      id: "stuck-build", symbol: "pause.circle",
      title: L10n.format(
        "%@ is paused and holds %@", entry.process.label, size, language: language),
      detail: L10n.tr(
        "BlitzClean paused it before memory ran out. Memory is still short, so it can't resume. Stop frees its memory; whatever it was building is lost.",
        language: language),
      urgency: 2, fixTitle: L10n.format("Stop · %@", size, language: language),
      fixSymbol: "stop.fill", fix: .stopBuild(entry), includes: nil,
      more: [
        .init(title: L10n.tr("Resume or stop on Memory", language: language), fix: .open(.memory))
      ])
  }

  static func urgency(_ tone: BlitzStatusTone) -> Int {
    switch tone {
    case .critical: 2
    case .warning: 1
    case .good, .working, .muted: 0
    }
  }

  static func diskTone(_ input: Input) -> BlitzStatusTone {
    diskTone(available: input.diskAvailable, total: input.diskTotal)
  }

  /// The same rule as the menu bar and sidebar: free bytes against the 30 GB reserve, not a percentage.
  static func diskTone(available: UInt64, total: UInt64) -> BlitzStatusTone {
    let tone = BlitzStatusTone.forDisk(DiskCapacityInput(available: available, total: total))
    return tone == .muted ? .good : tone
  }

  /// Rebuildable things deleted together with one confirmation: old listed simulators, caches and the Trash.
  static func safeDiskUnits(_ input: Input) -> [DriveUnit] {
    let runtimes = input.units.filter {
      $0.removal == .simulatorRuntime && !input.protectedRuntimePaths.contains($0.paths.first ?? "")
    }.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    let trash = input.units.filter { $0.removal == .emptyTrash && $0.bytes >= 100_000_000 }
    let cacheUnits = input.units.filter {
      $0.group == .caches && $0.removal == .deleteContents && $0.bytes > 0
    }
    let caches = total(cacheUnits) >= 500_000_000 ? cacheUnits : []
    return Array(runtimes.dropLast()) + caches + trash
  }

  /// Unit IDs already covered by the active Overview disk problem card, so Safe Quick Actions never duplicates them.
  static func diskCoveredUnitIDs(
    diskAvailable: UInt64, diskTotal: UInt64, units: [DriveUnit],
    protectedRuntimePaths: Set<String>
  ) -> Set<String> {
    let tone = diskTone(available: diskAvailable, total: diskTotal)
    let safeInput = Input(
      diskAvailable: diskAvailable, diskTotal: diskTotal, units: units,
      protectedRuntimePaths: protectedRuntimePaths, dependencyBytes: 0, oldFileBytes: 0,
      ramAvailable: 0, swapBytes: 0, memory: .good, idle: [], largest: nil, detachedAgents: [],
      agents: .init(sessions: 0, memoryBytes: 0, room: 0, typicalBytes: 0, mix: []),
      runaway: nil, frozenApps: 0, restart: nil, stuckBuilds: [])
    let safe = safeDiskUnits(safeInput)
    guard tone != .good || total(safe) >= 10_000_000_000 else { return [] }
    return Set(safe.map(\.id))
  }

  private static func disk(_ input: Input, language: AppLanguage) -> OverviewProblem? {
    let tone = diskTone(input)
    let safe = safeDiskUnits(input)
    let safeBytes = total(safe)
    guard tone != .good || safeBytes >= 10_000_000_000 else { return nil }
    let free = ByteText.compact(input.diskAvailable)
    let protected = input.units.filter {
      input.protectedRuntimePaths.contains($0.paths.first ?? "")
    }
    let protectedNote =
      protected.isEmpty
      ? ""
      : " "
        + L10n.format(
          "Old downloads of %@ (%@) stay for now: macOS refused to remove them while the disk was nearly full. Delete them on Storage to try again.",
          protected.map(\.title).joined(
            separator: L10n.tr(" and ", language: language)),
          ByteText.compact(total(protected)), language: language)
    var parts: [String] = []
    let runtimes = safe.filter { $0.removal == .simulatorRuntime }
    if !runtimes.isEmpty {
      parts.append(
        L10n.format(
          "Old iOS simulators (%@) · %@", runtimes.map(\.title).joined(separator: ", "),
          ByteText.compact(total(runtimes)), language: language))
    }
    let caches = safe.filter { $0.group == .caches }
    if !caches.isEmpty {
      parts.append(
        L10n.format(
          "%d cache folders · %@", caches.count, ByteText.compact(total(caches)),
          language: language))
    }
    if let trash = safe.first(where: { $0.removal == .emptyTrash }) {
      parts.append(L10n.format("Trash · %@", ByteText.compact(trash.bytes), language: language))
    }
    var more: [OverviewLink] = []
    if input.dependencyBytes >= 1_000_000_000 {
      more.append(
        .init(
          title: L10n.format(
            "Review unused node_modules · %@", ByteText.compact(input.dependencyBytes),
            language: language),
          fix: .openCleanup(.projects)))
    }
    if input.oldFileBytes >= 500_000_000 {
      more.append(
        .init(
          title: L10n.format(
            "Review old downloads · %@", ByteText.compact(input.oldFileBytes), language: language),
          fix: .openCleanup(.oldFiles)))
    }
    let title =
      switch tone {
      case .critical: L10n.tr("Your disk is almost full", language: language)
      case .warning: L10n.tr("Your disk is getting full", language: language)
      case .good, .working, .muted: L10n.tr("Free up disk space", language: language)
      }
    guard !safe.isEmpty else {
      return OverviewProblem(
        id: "disk", symbol: "internaldrive", title: title,
        detail: L10n.format(
          "%@ left. Nothing can be deleted automatically, so look at what is largest.", free,
          language: language) + protectedNote,
        urgency: urgency(tone),
        fixTitle: L10n.tr("See what fills the disk", language: language),
        fixSymbol: "arrow.right", fix: .openDrive,
        includes: nil, more: more)
    }
    return OverviewProblem(
      id: "disk", symbol: "internaldrive", title: title,
      detail: L10n.format(
        "%@ left. Deleting things apps rebuild by themselves frees up to %@. Your files are not touched.",
        free, ByteText.compact(safeBytes), language: language) + protectedNote,
      urgency: urgency(tone),
      // Caches keep what apps have open or used recently, so their size is an upper bound.
      fixTitle: caches.isEmpty
        ? L10n.format("Free %@", ByteText.compact(safeBytes), language: language)
        : L10n.format("Free up to %@", ByteText.compact(safeBytes), language: language),
      fixSymbol: "sparkles",
      fix: .freeDisk(safe),
      includes: L10n.format(
        "Deletes: %@", parts.joined(separator: "  ·  "), language: language),
      more: more
        + [
          .init(
            title: L10n.tr("See what fills the disk", language: language), fix: .openDrive)
        ])
  }

  private static func memory(_ input: Input, language: AppLanguage) -> OverviewProblem? {
    let idleBytes = input.idle.reduce(0) { $0 + $1.memoryBytes }
    let isShort = input.memory == .warning || input.memory == .critical
    guard isShort || idleBytes >= 2_000_000_000 else { return nil }
    let title =
      switch input.memory {
      case .critical: L10n.tr("Memory is full", language: language)
      case .warning: L10n.tr("Memory is running low", language: language)
      case .good, .working, .muted: L10n.tr("Idle apps hold memory", language: language)
      }
    let state =
      input.swapBytes >= 1_073_741_824
      ? L10n.format(
        "%@ free and %@ pushed to disk, which slows every app.",
        ByteText.compact(input.ramAvailable), ByteText.compact(input.swapBytes), language: language)
      : L10n.format("%@ free.", ByteText.compact(input.ramAvailable), language: language)
    var more: [OverviewLink] = []
    if !input.detachedAgents.isEmpty {
      let bytes = input.detachedAgents.reduce(0) { $0 + $1.memoryBytes }
      more.append(
        .init(
          title: L10n.format(
            "Quit %d AI sessions whose terminal closed · %@", input.detachedAgents.count,
            ByteText.compact(bytes), language: language),
          fix: .quitAgents(input.detachedAgents)))
    }
    let seeMemory = OverviewLink(
      title: L10n.tr("See what uses memory", language: language), fix: .open(.memory))
    if !input.idle.isEmpty {
      return OverviewProblem(
        id: "memory", symbol: "memorychip", title: title,
        detail: state + " "
          + L10n.format(
            "%d apps and sessions have done nothing for 30 minutes.", input.idle.count,
            language: language),
        urgency: urgency(input.memory),
        fixTitle: L10n.format(
          "Close idle · %@", ByteText.compact(idleBytes), language: language),
        fixSymbol: "xmark",
        fix: .closeIdle(input.idle),
        includes: L10n.format(
          "Closes: %@", namesWithCounts(input.idle.map(\.name), language: language),
          language: language),
        more: more + [seeMemory])
    }
    if let largest = input.largest {
      return OverviewProblem(
        id: "memory", symbol: "memorychip", title: title,
        detail: state + " "
          + L10n.format(
            "%@ uses the most: %@.", largest.consumer.name,
            ByteText.compact(largest.consumer.memoryBytes), language: language),
        urgency: urgency(input.memory),
        fixTitle: "\(L10n.tr(largest.verb, language: language)) \(short(largest.consumer.name))",
        fixSymbol: BlitzActionLabel.symbol(largest.verb),
        fix: .stop(largest.consumer), includes: nil, more: more + [seeMemory])
    }
    return OverviewProblem(
      id: "memory", symbol: "memorychip", title: title, detail: state,
      urgency: urgency(input.memory), fixTitle: seeMemory.title, fixSymbol: "arrow.right",
      fix: seeMemory.fix, includes: nil, more: more)
  }

  private static func agents(_ input: Input, language: AppLanguage) -> OverviewProblem? {
    let budget = input.agents
    guard budget.sessions > 0, budget.room == 0 else { return nil }
    return OverviewProblem(
      id: "agents", symbol: "person.2",
      title: L10n.format("%d AI agents are running", budget.sessions, language: language),
      detail: L10n.format(
        "Together they hold %@. This Mac has no room for another one. Finish or pause some before starting more.",
        ByteText.compact(budget.memoryBytes), language: language),
      urgency: 1, fixTitle: L10n.tr("See agents", language: language), fixSymbol: "arrow.right",
      fix: .open(.projects),
      includes: budget.mix.joined(separator: " · "), more: [])
  }

  private static func cpu(_ input: Input, language: AppLanguage) -> OverviewProblem? {
    guard let busy = input.runaway else { return nil }
    return OverviewProblem(
      id: "cpu", symbol: "cpu",
      title: L10n.format("%@ is maxing out the CPU", busy.name, language: language),
      detail: L10n.format(
        "It has used %@ for over 5 minutes. Pausing frees the CPU now and keeps its work; Resume it later.",
        CPUText.cores(busy.cpuPercent, language: language), language: language),
      urgency: 1, fixTitle: L10n.tr("Pause", language: language), fixSymbol: "pause.fill",
      fix: .pause(busy), includes: nil, more: [])
  }

  private static func apps(_ input: Input, language: AppLanguage) -> OverviewProblem? {
    guard input.frozenApps > 0 else { return nil }
    return OverviewProblem(
      id: "apps", symbol: "waveform.path.ecg",
      title: input.frozenApps == 1
        ? L10n.tr("An app is frozen", language: language)
        : L10n.format("%d apps are frozen", input.frozenApps, language: language),
      detail: L10n.tr(
        "Revive tries to wake them without losing their work.", language: language),
      urgency: 2,
      fixTitle: L10n.tr("Revive", language: language), fixSymbol: "waveform.path.ecg",
      fix: .open(.recovery), includes: nil, more: [])
  }

  private static func total(_ units: [DriveUnit]) -> UInt64 { units.reduce(0) { $0 + $1.bytes } }

  private static func short(_ name: String) -> String {
    name.count > 18 ? String(name.prefix(17)) + "…" : name
  }

  /// "blitzreels ×2, easymix ×2, Slack", most frequent first, at most four names.
  static func namesWithCounts(_ names: [String], language: AppLanguage = .en) -> String {
    var order: [String] = []
    var counts: [String: Int] = [:]
    for name in names {
      if counts[name] == nil { order.append(name) }
      counts[name, default: 0] += 1
    }
    let ranked = order.enumerated().sorted {
      counts[$0.element]! != counts[$1.element]!
        ? counts[$0.element]! > counts[$1.element]! : $0.offset < $1.offset
    }.map(\.element)
    let shown = ranked.prefix(4).map { counts[$0]! > 1 ? "\($0) ×\(counts[$0]!)" : $0 }
    return shown.joined(separator: ", ")
      + (ranked.count > 4
        ? L10n.format(" and %d more", ranked.count - 4, language: language) : "")
  }
}
