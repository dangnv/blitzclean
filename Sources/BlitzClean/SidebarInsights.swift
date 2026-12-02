import Foundation

/// One caption under a sidebar page: its live value and, when known, what is using it most.
struct SidebarInsight: Equatable {
  let text: String
  let tone: BlitzStatusTone

  var needsAttention: Bool { tone == .warning || tone == .critical }
}

enum SidebarInsights {
  struct Input {
    let snapshot: SystemSnapshot
    let memoryTone: BlitzStatusTone
    /// The most recent sample's top users; absent until process readings finish.
    let leads: ResourceLeads
    let pressure: PressureAssessment
    let recoveryCount: Int
    let projectProcesses: [DevProcess]
    let leftoverCount: Int
  }

  static func make(_ input: Input, language: AppLanguage? = nil) -> [CleanPage: SidebarInsight] {
    var result: [CleanPage: SidebarInsight] = [:]
    let snapshot = input.snapshot
    if input.pressure.date != .distantPast {
      result[.overview] =
        input.pressure.risk > .normal && input.pressure.limit != .none
        ? .init(
          text: limitText(input.pressure.limit, language: language),
          tone: input.pressure.risk >= .critical ? .critical : .warning)
        : .init(text: L10n.tr("Nothing urgent", language: language), tone: .muted)
    }
    if snapshot.ramTotal > 0 {
      result[.memory] = .init(
        text: joined(
          L10n.format("%@ free", ByteText.compact(snapshot.ramAvailable), language: language),
          input.leads.memory.map { short($0.name) }),
        tone: input.memoryTone)
    }
    if let cpu = snapshot.cpuUsage {
      result[.cpu] = .init(
        text: joined(PercentText.make(cpu), input.leads.cpu.map { short($0.name) }),
        tone: MenuBarTones.cpu(cpu))
    }
    if snapshot.diskTotal > 0 {
      result[.storage] = .init(
        text: L10n.format("%@ free", ByteText.compact(snapshot.diskAvailable), language: language),
        tone: MenuBarTones.disk(snapshot))
    }
    result[.recovery] =
      input.recoveryCount > 0
      ? .init(
        text: L10n.format("%d not responding", input.recoveryCount, language: language),
        tone: .warning)
      : .init(text: L10n.tr("All responding", language: language), tone: .muted)
    if input.leftoverCount > 0 {
      result[.projects] = .init(
        text: L10n.format(
          input.leftoverCount == 1 ? "%d leftover" : "%d leftovers",
          input.leftoverCount, language: language),
        tone: .warning)
    } else {
      let projects = Set(input.projectProcesses.compactMap(\.workingDirectory)).count
      let bytes = input.projectProcesses.reduce(0) { $0 + $1.memoryBytes }
      result[.projects] = .init(
        text: projects == 0
          ? L10n.tr("None running", language: language)
          : L10n.format("%d running · %@", projects, ByteText.compact(bytes), language: language),
        tone: .muted)
    }
    result[.advisor] = .init(text: L10n.tr("On-demand HITL", language: language), tone: .muted)
    return result
  }

  private static func limitText(_ limit: PressureLimit, language: AppLanguage? = nil) -> String {
    switch limit {
    case .memory: L10n.tr("Memory is short", language: language)
    case .disk: L10n.tr("Disk almost full", language: language)
    case .cpu: L10n.tr("CPU is saturated", language: language)
    case .none: L10n.tr("Nothing urgent", language: language)
    }
  }

  static func latestLeads(_ samples: [ResourceSample]) -> ResourceLeads {
    let recent = samples.suffix(3).reversed()
    return ResourceLeads(
      cpu: recent.lazy.compactMap(\.cpuLead).first,
      memory: recent.lazy.compactMap(\.memoryLead).first)
  }

  private static func joined(_ value: String, _ lead: String?) -> String {
    lead.map { "\(value) · \($0)" } ?? value
  }

  private static func short(_ name: String) -> String {
    let trimmed = name.replacingOccurrences(of: "Google ", with: "")
    return trimmed.count > 18 ? String(trimmed.prefix(17)) + "…" : trimmed
  }
}
