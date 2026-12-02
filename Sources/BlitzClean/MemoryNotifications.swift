import AppKit
import UserNotifications

extension Notification.Name {
  static let openWorkspace = Notification.Name("BlitzClean.openWorkspace")
  static let openAppRecovery = Notification.Name("BlitzClean.openAppRecovery")
  static let openMemoryRescue = Notification.Name("BlitzClean.openMemoryRescue")
  static let openProjects = Notification.Name("BlitzClean.openProjects")
  static let openStorageReview = Notification.Name("BlitzClean.openStorageReview")
}

@MainActor
final class MemoryNotifications: NSObject, UNUserNotificationCenterDelegate {
  enum Status: Equatable, Sendable {
    case checking
    case requiresInstalledApp
    case requestFailed(String)
    case allowInSettings
    case enableBanners
    case allowed
    case scheduleFailed(String)
    case agentScheduleFailed(String)
    case diskScheduleFailed(String)

    func localized(in language: AppLanguage = L10n.currentLanguage) -> String {
      switch self {
      case .checking:
        L10n.tr("Checking notification permission", language: language)
      case .requiresInstalledApp:
        L10n.tr("Notifications require the installed app", language: language)
      case .requestFailed(let detail):
        L10n.format("Notification request failed: %@", detail, language: language)
      case .allowInSettings:
        L10n.format(
          "Allow %@ in System Settings → Notifications", AppBrand.name, language: language)
      case .enableBanners:
        L10n.tr("Permission granted; enable banners in Notification Settings", language: language)
      case .allowed:
        L10n.tr("Alerts allowed · Focus and macOS settings still apply", language: language)
      case .scheduleFailed(let detail):
        L10n.format("Notification could not be scheduled: %@", detail, language: language)
      case .agentScheduleFailed(let detail):
        L10n.format("Agent notification could not be scheduled: %@", detail, language: language)
      case .diskScheduleFailed(let detail):
        L10n.format("Disk notification could not be scheduled: %@", detail, language: language)
      }
    }
  }

  private(set) var statusKind: Status = .checking
  var status: String { statusKind.localized(in: AppLocalization.shared.language) }
  private(set) var authorized = false

  private struct PermissionSnapshot: Sendable {
    let notDetermined: Bool
    let authorized: Bool
    let alertsEnabled: Bool
  }

  private func permissionSnapshot() async -> PermissionSnapshot {
    await withCheckedContinuation { continuation in
      UNUserNotificationCenter.current().getNotificationSettings { settings in
        continuation.resume(
          returning: PermissionSnapshot(
            notDetermined: settings.authorizationStatus == .notDetermined,
            authorized: settings.authorizationStatus == .authorized
              || settings.authorizationStatus == .provisional,
            alertsEnabled: settings.alertSetting == .enabled))
      }
    }
  }

  private var isAppBundle: Bool {
    AppBrand.isInstalledApp
      && Bundle.main.bundleURL.pathExtension == "app"
  }

  func prepare(requestPermission: Bool) async {
    guard isAppBundle else {
      statusKind = .requiresInstalledApp
      return
    }
    let language = AppLocalization.shared.language
    let center = UNUserNotificationCenter.current()
    center.delegate = self
    let action = UNNotificationAction(
      identifier: "review", title: L10n.tr("Review memory", language: language),
      options: .foreground)
    center.setNotificationCategories([
      UNNotificationCategory(
        identifier: "memory", actions: [action], intentIdentifiers: [], options: []),
      UNNotificationCategory(
        identifier: "storage",
        actions: [
          UNNotificationAction(
            identifier: "review-storage", title: L10n.tr("Review storage", language: language),
            options: .foreground)
        ],
        intentIdentifiers: [], options: []),
    ])
    var settings = await permissionSnapshot()
    if settings.notDetermined && requestPermission {
      do {
        _ = try await center.requestAuthorization(options: [.alert, .sound])
      } catch {
        statusKind = .requestFailed(error.localizedDescription)
        return
      }
      settings = await permissionSnapshot()
    }
    authorized = settings.authorized
    if !authorized {
      statusKind = .allowInSettings
    } else if !settings.alertsEnabled {
      statusKind = .enableBanners
    } else {
      statusKind = .allowed
    }
  }

  struct Alert {
    let risk: MemoryRisk
    let detail: String
    let isTest: Bool
  }

  func send(_ alert: Alert) async -> Bool {
    guard isAppBundle, authorized else { return false }
    let language = AppLocalization.shared.language
    let content = UNMutableNotificationContent()
    content.title =
      alert.isTest
      ? L10n.tr("Test alert", language: language) : L10n.tr(alert.risk.title, language: language)
    content.body = alert.detail
    content.categoryIdentifier = "memory"
    content.sound = .default
    do {
      try await UNUserNotificationCenter.current().add(
        UNNotificationRequest(
          identifier: alert.isTest ? "memory-guard-test" : "memory-guard", content: content,
          trigger: nil)
      )
      return true
    } catch {
      statusKind = .scheduleFailed(error.localizedDescription)
      return false
    }
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .sound, .list])
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if response.actionIdentifier != UNNotificationDismissActionIdentifier {
      let name: Notification.Name =
        switch response.notification.request.content.categoryIdentifier {
        case "storage": .openStorageReview
        case "agents": .openProjects
        default: .openMemoryRescue
        }
      Task { @MainActor in
        NotificationCenter.default.post(name: name, object: nil)
        NSApp.activate(ignoringOtherApps: true)
      }
    }
    completionHandler()
  }

  func sendAgents(_ budget: AgentBudget) async -> Bool {
    guard isAppBundle, authorized else { return false }
    let language = AppLocalization.shared.language
    let content = UNMutableNotificationContent()
    content.title = L10n.tr("No memory left for another agent", language: language)
    content.body = L10n.format(
      "%d agent sessions use %@. The newest one pushes memory to disk and slows every app. Finish or pause one first.",
      budget.sessions, ByteText.compact(budget.memoryBytes), language: language)
    content.categoryIdentifier = "agents"
    content.sound = .default
    do {
      try await UNUserNotificationCenter.current().add(
        UNNotificationRequest(identifier: "agent-guard", content: content, trigger: nil))
      return true
    } catch {
      statusKind = .agentScheduleFailed(error.localizedDescription)
      return false
    }
  }

  func sendDisk(_ assessment: DiskAssessment) async -> Bool {
    guard isAppBundle, authorized else { return false }
    let language = AppLocalization.shared.language
    let content = UNMutableNotificationContent()
    content.title = L10n.tr(assessment.risk.title, language: language)
    content.body = L10n.format(
      "%@. Review storage and memory before starting another build.",
      assessment.localizedDetail(in: language), language: language)
    content.categoryIdentifier = "storage"
    content.sound = .default
    do {
      try await UNUserNotificationCenter.current().add(
        UNNotificationRequest(identifier: "disk-guard", content: content, trigger: nil))
      return true
    } catch {
      statusKind = .diskScheduleFailed(error.localizedDescription)
      return false
    }
  }
}
