import Foundation

enum AuditCheck: String, CaseIterable, Sendable {
  case resources = "Memory & CPU"
  case caches = "Caches"
  case oldFiles = "Personal files"
  case projects = "Project data"
  case docker = "Docker"
  case apps = "App responsiveness"
}

struct AuditProgress: Equatable {
  private(set) var startedAt: Date?
  private(set) var completedAt: Date?
  private(set) var results: [AuditCheck: [String]] = [:]

  var isRunning: Bool { startedAt != nil && completedAt == nil }
  var pending: [AuditCheck] { AuditCheck.allCases.filter { results[$0] == nil } }
  var warnings: [String] {
    AuditCheck.allCases.flatMap { check in
      (results[check] ?? []).map { "\(check.rawValue): \($0)" }
    }
  }

  func status(for check: AuditCheck, language: AppLanguage = .en) -> String {
    guard startedAt != nil else { return L10n.tr("Not checked", language: language) }
    guard let warnings = results[check] else { return L10n.tr("Checking…", language: language) }
    if warnings.isEmpty { return L10n.tr("Checked", language: language) }
    return check == .docker
      ? L10n.tr("Unavailable", language: language) : L10n.tr("Partly checked", language: language)
  }

  mutating func begin(at date: Date) {
    startedAt = date
    completedAt = nil
    results = [:]
  }

  struct Completion {
    let check: AuditCheck
    let warnings: [String]
    let date: Date
  }

  mutating func finish(_ completion: Completion) {
    guard isRunning, results[completion.check] == nil else { return }
    results[completion.check] = completion.warnings
    if pending.isEmpty { completedAt = completion.date }
  }
}

enum AuditAction: Equatable {
  case cleanCaches, memory, cpu, recovery
  case cleanup(StorageCleanupFocus)
}

struct AuditRecommendation: Identifiable, Equatable {
  let id: String
  let title: String
  let detail: String
  let symbol: String
  let actionTitle: String
  let action: AuditAction
  let priority: Int
  /// Estimated disk space the action can recover; absent for actions that free none.
  let reward: UInt64?
}

struct AuditFindings {
  let progress: AuditProgress
  let cleanup: OverviewCleanupSummary
  let quickBytes: UInt64
  let canClean: Bool
  let pressure: PressureAssessment
  let detachedCount: Int
  let detachedBytes: UInt64
  let recoveryCount: Int
  let personalFiles: PersonalFileFindings

  var recommendations: [AuditRecommendation] {
    recommendations(in: .en)
  }

  func recommendations(in language: AppLanguage) -> [AuditRecommendation] {
    guard progress.startedAt != nil else { return [] }
    var result: [AuditRecommendation] = []
    if progress.results[.resources] != nil {
      if pressure.risk > .normal, pressure.limit != .none {
        let action: AuditAction =
          switch pressure.limit {
          case .disk: .cleanup(.caches)
          case .cpu: .cpu
          default: .memory
          }
        result.append(
          .init(
            id: "pressure", title: L10n.tr(pressure.title, language: language),
            detail: L10n.tr(pressure.action, language: language),
            symbol: "exclamationmark.circle",
            actionTitle: pressure.limit == .disk
              ? L10n.tr("Review storage", language: language)
              : pressure.limit == .cpu
                ? L10n.tr("Review CPU", language: language)
                : L10n.tr("Review memory", language: language),
            action: action, priority: pressure.risk >= .critical ? 0 : 10, reward: nil))
      }
      if detachedCount > 0 {
        result.append(
          .init(
            id: "sessions",
            title: detachedCount == 1
              ? L10n.tr("1 detached AI session", language: language)
              : L10n.format("%d detached AI sessions", detachedCount, language: language),
            detail: L10n.format(
              "Using %@ RAM. Review before quitting; work may still be running.",
              ByteText.full(detachedBytes), language: language),
            symbol: "terminal", actionTitle: L10n.tr("Review sessions", language: language),
            action: .memory, priority: 30,
            reward: nil))
      }
    }
    if progress.results[.apps] != nil, recoveryCount > 0 {
      result.append(
        .init(
          id: "recovery",
          title: recoveryCount == 1
            ? L10n.tr("1 app is stopped or frozen", language: language)
            : L10n.format("%d apps are stopped or frozen", recoveryCount, language: language),
          detail: L10n.tr(
            "Review each app to resume it or check its response.", language: language),
          symbol: "waveform.path.ecg", actionTitle: L10n.tr("Review apps", language: language),
          action: .recovery, priority: 5,
          reward: nil))
    }
    if progress.results[.caches] != nil {
      if quickBytes > 0, canClean {
        result.append(
          .init(
            id: "caches",
            title: L10n.format("%@ of old caches", ByteText.full(quickBytes), language: language),
            detail: L10n.tr(
              "Permanently removes eligible caches. Apps rebuild them when needed.",
              language: language),
            symbol: "archivebox",
            actionTitle: L10n.format("Clean %@", ByteText.full(quickBytes), language: language),
            action: .cleanCaches, priority: 20, reward: quickBytes))
      }
      if let bytes = cleanup.bytesBySource[.reports], bytes > 0 {
        result.append(
          .init(
            id: "reports",
            title: L10n.format(
              "%@ of old diagnostic reports", ByteText.full(bytes), language: language),
            detail: L10n.tr(
              "Review reports older than 30 days before removing them.", language: language),
            symbol: "doc.text", actionTitle: L10n.tr("Review reports", language: language),
            action: .cleanup(.caches),
            priority: 70, reward: bytes))
      }
    }
    let oldFileCount = personalFiles.oldCount
    let oldFileBytes = personalFiles.oldBytes
    let oldFileAge = L10n.tr(personalFiles.oldAge, language: language)
    if progress.results[.oldFiles] != nil, personalFiles.largeBytes > 0 {
      result.append(
        .init(
          id: "large-files",
          title: L10n.format(
            "%@ in large personal files", ByteText.full(personalFiles.largeBytes),
            language: language),
          detail: L10n.format(
            "%@ videos, images, archives and folders. Pick what goes to the Trash.",
            personalFiles.largeCount.formatted(), language: language),
          symbol: "film.stack", actionTitle: L10n.tr("Review files", language: language),
          action: .cleanup(.largeFiles),
          priority: 27, reward: personalFiles.largeBytes))
    }
    if progress.results[.oldFiles] != nil, oldFileCount > 0, oldFileBytes > 0 {
      result.append(
        .init(
          id: "old-files",
          title: L10n.format(
            "%@ of old downloads and screenshots", ByteText.full(oldFileBytes), language: language),
          detail: oldFileCount == 1
            ? L10n.format(
              "1 item unused for %@. They go to the Trash, with Undo.", oldFileAge,
              language: language)
            : L10n.format(
              "%@ items unused for %@. They go to the Trash, with Undo.",
              oldFileCount.formatted(), oldFileAge, language: language),
          symbol: "clock.arrow.circlepath",
          actionTitle: L10n.tr("Review old files", language: language),
          action: .cleanup(.oldFiles), priority: 25, reward: oldFileBytes))
    }
    if progress.results[.docker] != nil, !cleanup.dockerUnavailable,
      let bytes = cleanup.bytesBySource[.docker], bytes > 0
    {
      result.append(
        .init(
          id: "docker",
          title: L10n.format(
            "%@ reclaimable in Docker", ByteText.full(bytes), language: language),
          detail: L10n.tr(
            "Unused images and build cache. Containers and volumes stay protected.",
            language: language),
          symbol: "shippingbox", actionTitle: L10n.tr("Review Docker", language: language),
          action: .cleanup(.docker),
          priority: 40, reward: bytes))
    }
    if progress.results[.projects] != nil {
      let bytes = (cleanup.bytesBySource[.projects] ?? 0) + (cleanup.bytesBySource[.regrown] ?? 0)
      if bytes > 0 {
        result.append(
          .init(
            id: "projects",
            title: L10n.format(
              "%@ of rebuildable project data", ByteText.full(bytes), language: language),
            detail: L10n.tr(
              "Dependencies and folders that grew back. Choose what to remove.", language: language),
            symbol: "folder", actionTitle: L10n.tr("Review projects", language: language),
            action: .cleanup((cleanup.bytesBySource[.regrown] ?? 0) > 0 ? .regrown : .projects),
            priority: 50, reward: bytes))
      } else if progress.results[.projects]?.isEmpty == false {
        result.append(
          .init(
            id: "projects-unchecked",
            title: L10n.tr("Finish checking project data", language: language),
            detail: L10n.tr(
              "Some folders could not be fully checked. Open Storage for a deeper scan.",
              language: language),
            symbol: "folder", actionTitle: L10n.tr("Review projects", language: language),
            action: .cleanup(.projects),
            priority: 50, reward: nil))
      }
      if let bytes = cleanup.bytesBySource[.simulators], bytes > 0 {
        result.append(
          .init(
            id: "simulators",
            title: L10n.format(
              "%@ in shutdown simulators", ByteText.full(bytes), language: language),
            detail: L10n.tr(
              "Deleting a simulated device also removes its apps and data.", language: language),
            symbol: "iphone", actionTitle: L10n.tr("Review devices", language: language),
            action: .cleanup(.simulators),
            priority: 60, reward: bytes))
      }
    }
    return result.sorted { $0.priority == $1.priority ? $0.id < $1.id : $0.priority < $1.priority }
  }
}

struct PersonalFileFindings {
  let oldCount: Int
  let oldBytes: UInt64
  let oldAge: String
  let largeCount: Int
  let largeBytes: UInt64

  static let none = Self(oldCount: 0, oldBytes: 0, oldAge: "", largeCount: 0, largeBytes: 0)
}

struct AuditCleanupResult: Equatable {
  let outcome: QuickCleanResult
  let notes: [String]
  let date: Date
}

@MainActor
final class DashboardAuditModel: ObservableObject {
  typealias Check = @MainActor @Sendable () async -> [String]

  struct Request {
    let checks: [AuditCheck: Check]
  }

  @Published private(set) var progress = AuditProgress()
  @Published private(set) var cleanupResult: AuditCleanupResult?
  private var pendingRecheck: Request?

  func recheck(_ request: Request) {
    if progress.isRunning {
      pendingRecheck = request
    } else {
      start(request)
    }
  }

  func start(_ request: Request) {
    guard !progress.isRunning else { return }
    progress.begin(at: .now)
    Task {
      await withTaskGroup(of: AuditProgress.Completion.self) { group in
        for check in AuditCheck.allCases {
          let run = request.checks[check]
          group.addTask {
            let warnings = await run?() ?? ["This check is unavailable."]
            return .init(check: check, warnings: warnings, date: .now)
          }
        }
        for await completion in group { progress.finish(completion) }
      }
      if let pendingRecheck {
        self.pendingRecheck = nil
        start(pendingRecheck)
      }
    }
  }

  @MainActor struct Models {
    let monitor: SystemMonitor
    let memory: MemoryRescueModel
    let processes: DevProcessModel
    let recovery: AppRecoveryModel
    let caches: QuickCleanModel
    let storage: StorageBreakdownModel
    let docker: DockerStorageModel

    var isMutating: Bool {
      caches.isCleaning || storage.isCleaning || docker.isCleaning
        || !storage.repeats.removing.isEmpty || recovery.isReviving || storage.oldFiles.isTrashing
        || !storage.largeFiles.moving.isEmpty
    }
  }

  func check(_ models: Models) {
    guard !models.isMutating else { return }
    start(request(models))
  }

  private func request(_ models: Models) -> Request {
    return
      .init(checks: [
        .resources: {
          models.monitor.refresh()
          models.memory.refresh()
          models.processes.refresh()
          await Self.wait { models.processes.isRefreshing || models.memory.isRefreshing }
          var warnings = models.processes.statusMessage.map { [$0] } ?? []
          let snapshot = models.monitor.snapshot
          if snapshot.ramTotal == 0 || snapshot.diskTotal == 0 || snapshot.cpuUsage == nil {
            warnings.append("Some resource readings are unavailable.")
          }
          return warnings
        },
        .caches: {
          models.caches.scan()
          await Self.wait { models.caches.isScanning }
          return models.caches.notes
        },
        .oldFiles: {
          models.storage.oldFiles.scan()
          models.storage.largeFiles.scan()
          await models.storage.oldFiles.waitForScan()
          await models.storage.largeFiles.waitForScan()
          var warnings: [String] = []
          let unmeasured = models.storage.oldFiles.unmeasured
          if unmeasured > 0 {
            warnings.append(
              "\(unmeasured) large download folders were not fully checked and are left out.")
          }
          if models.storage.largeFiles.limited {
            warnings.append("Some personal folders were too large to read fully.")
          }
          return warnings
        },
        .projects: {
          let measurements = FolderMeasurementSession(deadline: .now.addingTimeInterval(20))
          models.storage.scanCleanup(measurements)
          models.storage.repeats.check(
            .init(force: true, scope: .overview, measure: measurements.directoryBytes))
          await Self.wait { models.storage.isScanning || models.storage.repeats.isChecking }
          let unknown = models.storage.categories.filter { $0.id == "node-modules" }
            .flatMap(\.items).filter { $0.lastActivityAt == nil }.count
          var warnings: [String] = []
          if unknown > 0 {
            warnings.append(
              "Activity could not be fully checked for \(unknown) project folders; review them individually."
            )
          }
          if measurements.incompleteCount > 0 {
            warnings.append(
              "\(measurements.incompleteCount) folders need a deeper scan in Storage → Cleanup. Their sizes are not included."
            )
          }
          return warnings
        },
        .docker: {
          guard models.docker.isInstalled else { return [] }
          models.docker.refresh()
          await Self.wait { models.docker.isRefreshing }
          return models.docker.errorMessage == nil
            ? [] : ["Docker could not be reached. Open Docker, then check again."]
        },
        .apps: {
          await Self.wait { models.recovery.isScanning }
          let apps = RecoveryAppRoster.merge(
            .init(descriptors: MemoryAppProvider().descriptors(), measured: models.memory.apps))
          await models.recovery.scan(apps, force: true)
          let incomplete = apps.filter {
            let health = models.recovery.check(for: $0)?.health
            return health == nil || health == .unknown
              || (health == .running && !WindowServerHangProbe.isAvailable)
          }
          return incomplete.isEmpty
            ? []
            : ["Responsiveness could not be verified for \(incomplete.count) apps."]
        },
      ])
  }

  func cleanCaches(_ models: Models) {
    guard progress.results[.caches] != nil, !models.isMutating, models.caches.canClean else {
      return
    }
    cleanupResult = nil
    models.caches.cleanAll(history: models.storage.overview)
    Task {
      await Self.wait { models.caches.isCleaning }
      if let result = models.caches.result {
        cleanupResult = .init(outcome: result, notes: models.caches.notes, date: .now)
      }
      models.monitor.refresh()
      if (models.caches.result?.removedCount ?? 0) > 0 { recheck(request(models)) }
    }
  }

  private static func wait(_ isBusy: @MainActor () -> Bool) async {
    while isBusy() { try? await Task.sleep(for: .milliseconds(100)) }
  }
}
