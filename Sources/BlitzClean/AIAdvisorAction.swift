import Foundation

/// Human-in-the-Loop (HITL) action proposed by the AI Advisor.
/// Every action maps strictly to an existing BlitzClean safe executor — never arbitrary shell.
struct AIAdvisorAction: Identifiable, Equatable, Sendable {
  enum Kind: String, Codable, Sendable {
    case quitApp = "quit_app"
    case smartRestart = "smart_restart"
    case stopLeftover = "stop_leftover"
    case stopThread = "stop_thread"
    case stopVM = "stop_vm"
    case shutdownSimulators = "shutdown_simulators"
    case excludeSpotlightCaches = "exclude_spotlight_caches"
    case turnOffLaunchAgent = "turn_off_launch_agent"

    var canonicalButtonTitle: String {
      switch self {
      case .quitApp: "Quit App"
      case .smartRestart: "Smart Restart"
      case .stopLeftover: "Stop Process"
      case .stopThread: "Stop Session"
      case .stopVM: "Stop VM"
      case .shutdownSimulators: "Shutdown Simulators"
      case .excludeSpotlightCaches: "Exclude Caches"
      case .turnOffLaunchAgent: "Turn Off Agent"
      }
    }

    var buttonTitle: String { L10n.tr(canonicalButtonTitle) }

    var symbol: String {
      switch self {
      case .quitApp: "xmark.circle"
      case .smartRestart: "arrow.clockwise.circle"
      case .stopLeftover: "stop.circle"
      case .stopThread: "sparkles"
      case .stopVM: "shippingbox"
      case .shutdownSimulators: "iphone"
      case .excludeSpotlightCaches: "magnifyingglass.circle"
      case .turnOffLaunchAgent: "power.circle"
      }
    }
  }

  enum Risk: String, Codable, Sendable {
    case safe
    case caution
    case critical

    var label: String { L10n.tr(rawValue.uppercased()) }

    var tone: BlitzStatusTone {
      switch self {
      case .safe: .good
      case .caution: .warning
      case .critical: .critical
      }
    }
  }

  let id: String
  let kind: Kind
  let target: String
  let pid: Int32?
  let risk: Risk
  let reason: String

  var title: String {
    switch kind {
    case .shutdownSimulators: L10n.tr("Shut down booted iOS Simulators")
    case .excludeSpotlightCaches: L10n.tr("Exclude dev caches from Spotlight")
    case .stopLeftover:
      pid.map { L10n.format("Stop %@ (PID %d)", target, $0) } ?? L10n.format("Stop %@", target)
    case .quitApp: L10n.format("Quit %@", target)
    case .smartRestart: L10n.format("Smart Restart %@", target)
    case .stopThread: L10n.format("Stop AI session: %@", target)
    case .stopVM: L10n.format("Stop Multipass VM: %@", target)
    case .turnOffLaunchAgent: L10n.format("Turn off LaunchAgent: %@", target)
    }
  }
}

enum AIAdvisorActionParser {
  private static let tagPattern = #"<action\b[^>]*/?>"#
  private static let attrPattern = #"(\w+)\s*=\s*"([^"]*)""#

  /// Extracts `<action .../>` tags from an LLM response and returns cleaned display text + typed actions.
  static func parse(_ text: String) -> (cleanText: String, actions: [AIAdvisorAction]) {
    guard let tagRegex = try? NSRegularExpression(pattern: tagPattern),
      let attrRegex = try? NSRegularExpression(pattern: attrPattern)
    else {
      return (text, [])
    }

    let nsText = text as NSString
    let fullRange = NSRange(location: 0, length: nsText.length)
    let matches = tagRegex.matches(in: text, range: fullRange)
    var actions: [AIAdvisorAction] = []
    var seenIDs = Set<String>()

    for match in matches {
      let tag = nsText.substring(with: match.range)
      let tagNS = tag as NSString
      var attrs: [String: String] = [:]
      for attrMatch in attrRegex.matches(
        in: tag, range: NSRange(location: 0, length: tagNS.length))
      {
        let key = tagNS.substring(with: attrMatch.range(at: 1)).lowercased()
        let val = tagNS.substring(with: attrMatch.range(at: 2))
          .trimmingCharacters(in: .whitespacesAndNewlines)
        attrs[key] = val
      }
      guard let kindRaw = attrs["kind"] ?? attrs["action"],
        let kind = AIAdvisorAction.Kind(rawValue: kindRaw.lowercased())
      else { continue }

      let target = attrs["target"] ?? ""
      let pid = attrs["pid"].flatMap(Int32.init)
      let risk =
        attrs["risk"].flatMap { AIAdvisorAction.Risk(rawValue: $0.lowercased()) }
        ?? .caution
      let reason = attrs["reason"] ?? ""

      switch kind {
      case .stopLeftover:
        guard let pid, pid > 0 else { continue }
      case .quitApp, .smartRestart, .stopThread, .stopVM, .turnOffLaunchAgent:
        guard !target.isEmpty else { continue }
      case .shutdownSimulators, .excludeSpotlightCaches:
        break
      }

      let id = "\(kind.rawValue)-\(pid.map(String.init) ?? target)"
      guard seenIDs.insert(id).inserted else { continue }
      actions.append(
        AIAdvisorAction(
          id: id, kind: kind, target: target.isEmpty ? kind.rawValue : target,
          pid: pid, risk: risk, reason: reason))
    }

    var working = text as NSString
    for match in matches.reversed() {
      working = working.replacingCharacters(in: match.range, with: "") as NSString
    }
    let cleaned = (working as String)
      .replacingOccurrences(of: "\n\n\n", with: "\n\n")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    return (cleaned, actions)
  }
}
