import Darwin
import Foundation

/// Builds a compact, sanitized system snapshot for AI diagnosis.
/// Never includes environment variables, raw shell arguments, or credentials.
enum AIAdvisorSnapshot {
  struct Input: Sendable {
    let snapshot: SystemSnapshot
    let sample: MemoryGuardSample?
    let pressure: PressureAssessment
    let loadAverage: (Double, Double, Double)
    let coreCount: Int
    let consumers: [ResourceConsumer]
    let threads: [AIThread]
    let leftovers: [LeftoverProcess]
    let backgroundFindings: [BackgroundFinding]
    let bootedSimulators: [SimulatorDeviceInfo]
  }

  static func currentLoadAverage() -> (Double, Double, Double) {
    var loads = [Double](repeating: 0, count: 3)
    guard getloadavg(&loads, 3) == 3 else { return (0, 0, 0) }
    return (loads[0], loads[1], loads[2])
  }

  static func build(_ input: Input) -> String {
    var lines: [String] = []
    let snap = input.snapshot
    let swap = input.sample?.swapUsed ?? 0
    let compressed = input.sample?.compressed ?? 0
    let cpuText = snap.cpuUsage.map { "\(Int(($0 * 100).rounded()))%" } ?? "unknown"

    lines.append("## System Vitals")
    lines.append(
      "- CPU: \(cpuText) | Cores: \(input.coreCount) | Load avg: "
        + String(
          format: "%.2f, %.2f, %.2f",
          input.loadAverage.0, input.loadAverage.1, input.loadAverage.2))
    lines.append(
      "- RAM: \(ByteText.compact(snap.ramUsed)) used / \(ByteText.compact(snap.ramTotal)) total "
        + "(\(ByteText.compact(snap.ramAvailable)) free, \(ByteText.compact(compressed)) compressed, "
        + "\(ByteText.compact(swap)) swap) | Risk: \(input.pressure.risk)")
    lines.append(
      "- Disk: \(ByteText.compact(snap.diskAvailable)) free / \(ByteText.compact(snap.diskTotal)) total"
    )

    let topConsumers = input.consumers.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(15)
    let threadsByID = Dictionary(
      input.threads.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    if !topConsumers.isEmpty {
      lines.append("\n## Top Memory Consumers")
      for c in topConsumers {
        let cpu = c.cpuPercent >= 1 ? String(format: ", %.0f%% CPU", c.cpuPercent) : ""
        let paused = c.isPaused ? " [PAUSED]" : ""
        let label = consumerLabel(c, threadsByID: threadsByID)
        lines.append(
          "- \(label) (\(c.kind)): \(ByteText.compact(c.memoryBytes))\(cpu), "
            + "\(c.processIDs.count) procs\(paused)")
      }
    }

    if !input.threads.isEmpty {
      lines.append("\n## AI Agent Sessions (\(input.threads.count))")
      for t in input.threads.sorted(by: { $0.memoryBytes > $1.memoryBytes }).prefix(12) {
        var flags: [String] = []
        if t.isDetached { flags.append("DETACHED") }
        if t.isPaused { flags.append("PAUSED") }
        let flagText = flags.isEmpty ? "" : " [\(flags.joined(separator: ","))]"
        // Omit conversation titles and argument-derived names to avoid leaking private data.
        lines.append(
          "- id=\(t.id) | \(t.tool.title): "
            + "\(ByteText.compact(t.memoryBytes)), \(Int(t.cpuPercent.rounded()))% CPU\(flagText)")
      }
    }

    if !input.leftovers.isEmpty {
      lines.append("\n## Leftover Processes (\(input.leftovers.count))")
      for l in input.leftovers.sorted(by: { ($0.memoryBytes ?? 0) > ($1.memoryBytes ?? 0) })
        .prefix(10)
      {
        let mem = l.memoryBytes.map(ByteText.compact) ?? "unknown"
        lines.append(
          "- PID \(l.processID) | \(sanitize(l.executableName)): \(mem), "
            + "\(Int(l.cpuPercent.rounded()))% CPU")
      }
    }

    if !input.backgroundFindings.isEmpty {
      lines.append("\n## Background Load Findings")
      for f in input.backgroundFindings.prefix(12) {
        lines.append("- \(backgroundSummary(f))")
      }
    }

    if !input.bootedSimulators.isEmpty {
      lines.append("\n## Booted iOS Simulators (\(input.bootedSimulators.count))")
      for sim in input.bootedSimulators {
        lines.append("- \(sanitize(sim.name)) (\(sanitize(sim.runtime)))")
      }
    }

    return lines.joined(separator: "\n")
  }

  /// Formats a background finding using allowlisted telemetry fields only (never raw toolKey titles).
  private static func backgroundSummary(_ finding: BackgroundFinding) -> String {
    let size = finding.bytes > 0 ? " (\(ByteText.compact(finding.bytes)))" : ""
    switch (finding.kind, finding.action) {
    case (.virtualMachine, .stopVM(let vmName)):
      return "[virtualMachine] Multipass VM \(sanitize(vmName))\(size)"
    case (.virtualMachine, _):
      return "[virtualMachine] Virtual machine\(size)"
    case (.loginService, .turnOff(let svc)):
      return "[loginService] label=\(sanitize(svc.label))\(size)"
    case (.failingJob, .turnOff(let svc)):
      return "[failingJob] label=\(sanitize(svc.label))"
    case (.spotlightIndex, _):
      return "[spotlightIndex] Spotlight indexing dev caches\(size)"
    case (.memoryCleaner, _):
      return "[memoryCleaner] Memory cleaner utility"
    case (.agentTools, _):
      return "[agentTools] Duplicate agent tool servers\(size)"
    case (.diskWriter, _):
      return "[diskWriter] Heavy disk writer\(size)"
    default:
      return "[\(finding.kind)] Background item\(size)"
    }
  }

  /// Returns an allowlisted consumer label that avoids leaking chat titles or raw command URLs.
  private static func consumerLabel(
    _ consumer: ResourceConsumer, threadsByID: [String: AIThread]
  ) -> String {
    switch consumer.kind {
    case .aiSession:
      if let id = consumer.threadID, let thread = threadsByID[id] {
        return "\(thread.tool.title) (\(id))"
      }
      return "AI session"
    case .workload:
      if let dir = consumer.directory {
        return "Project workload (\(PathName.last(dir)))"
      }
      return "Project workload"
    case .app, .system:
      return sanitize(consumer.name)
    }
  }

  /// Strips control characters, redacts URL userinfo credentials, and truncates strings.
  static func sanitize(_ raw: String) -> String {
    var cleaned = raw.replacingOccurrences(of: "\n", with: " ")
      .replacingOccurrences(of: "\r", with: " ")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    if let regex = try? NSRegularExpression(pattern: #"[A-Za-z][A-Za-z0-9+.-]*://[^\s@]+@"#) {
      let range = NSRange(location: 0, length: (cleaned as NSString).length)
      cleaned = regex.stringByReplacingMatches(
        in: cleaned, range: range, withTemplate: "https://<redacted>@")
    }
    return cleaned.count > 120 ? String(cleaned.prefix(117)) + "..." : cleaned
  }
}
