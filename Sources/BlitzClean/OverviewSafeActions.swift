import Foundation
import SwiftUI

/// Pure decision model for "Safe quick actions" on Overview:
/// strictly non-destructive, reversible, or genuinely rebuildable actions runnable right now
/// without sudo.
struct OverviewSafeAction: Identifiable, Equatable {
  enum Kind: Equatable {
    case shutdownSimulators([SimulatorDeviceInfo])
    case cleanCaches([DriveUnit])
    case pruneDocker(UInt64)
    case excludeSpotlight([String])
    case backgroundWorkload(ResourceConsumer)
  }

  let id: String
  let symbol: String
  let title: String
  let detail: String
  let metric: String
  let actionTitle: String
  let actionSymbol: String
  let requiresConfirmation: Bool
  let kind: Kind
}

/// Identifies the most recently triggered Safe Quick Action so status feedback never leaks
/// from an unrelated earlier operation.
enum OverviewSafeTriggeredAction: Equatable {
  case simulators
  case caches
  case docker
  case spotlight
  case background
}

enum OverviewSafeActions {
  static let minimumCacheBytes: UInt64 = 250_000_000
  static let minimumDockerBytes: UInt64 = 200_000_000
  static let minimumBackgroundCPU: Double = 50

  /// Explicit allowlist of `DriveCatalog` units whose contents are genuinely rebuildable caches.
  /// Excludes historical diagnostic logs (`caches.logs`) and scratch temporary data
  /// (`caches.temporary`, `ai.codex.temporary`), which stay in their separate Drive review flows.
  static let rebuildableCacheUnitIDs: Set<String> = [
    "caches.xcode",
    "caches.devicesupport",
    "caches.apps",
    "caches.tools",
    "caches.packages",
    "simulators.caches",
  ]

  struct Input {
    let bootedSimulators: [SimulatorDeviceInfo]
    let driveUnits: [DriveUnit]
    let coveredDriveUnitIDs: Set<String>
    let dockerAvailable: Bool
    let dockerRebuildableBytes: UInt64
    let unexcludedSpotlightDirs: [String]
    let consumers: [ResourceConsumer]
    let backgroundedConsumerIDs: Set<String>
    let runawayConsumerID: String?
    var home: String = FileManager.default.homeDirectoryForCurrentUser.path
  }

  /// Stable sorted PID signature for Simulator-related processes, so process replacement with
  /// unchanged total process count still triggers a simulator refresh.
  static func simulatorProcessSignature(resources: [ResourceProcess]) -> [Int32] {
    resources
      .filter { process in
        let name = process.name.lowercased()
        return name == "launchd_sim" || name == "simulator" || name.contains("coresimulator")
      }
      .map(\.processID)
      .sorted()
  }

  static func statusMessage(
    lastAction: OverviewSafeTriggeredAction?,
    simulatorResult: BlitzStatusMessage?,
    spotlightResult: BlitzStatusMessage?,
    backgroundResult: BlitzStatusMessage?,
    dockerIsCleaning: Bool,
    dockerCleanupResult: TaggedStatusMessage?,
    expectedDockerToken: UUID?,
    driveBusyID: String?,
    driveRemovalResult: TaggedStatusMessage?,
    expectedDriveToken: UUID?
  ) -> BlitzStatusMessage? {
    switch lastAction {
    case .simulators:
      return simulatorResult
    case .spotlight:
      return spotlightResult
    case .background:
      return backgroundResult
    case .docker:
      guard !dockerIsCleaning, let expectedDockerToken,
        let result = dockerCleanupResult, result.token == expectedDockerToken
      else { return nil }
      return result.message
    case .caches:
      guard driveBusyID == nil, let expectedDriveToken,
        let result = driveRemovalResult, result.token == expectedDriveToken
      else { return nil }
      return result.message
    case nil:
      return nil
    }
  }

  static func make(_ input: Input, language: AppLanguage = L10n.currentLanguage)
    -> [OverviewSafeAction]
  {
    var result: [OverviewSafeAction] = []

    if !input.bootedSimulators.isEmpty {
      let names = OverviewProblems.namesWithCounts(
        input.bootedSimulators.map(\.name), language: language)
      result.append(
        OverviewSafeAction(
          id: "safe.simulators",
          symbol: "iphone.gen3",
          title: L10n.tr("Shut down booted iOS Simulators", language: language),
          detail: L10n.format(
            "%@ · Apps, data and iOS runtimes stay untouched.", names, language: language),
          metric: L10n.format("%d booted", input.bootedSimulators.count, language: language),
          actionTitle: L10n.tr("Shut down", language: language),
          actionSymbol: "power",
          requiresConfirmation: false,
          kind: .shutdownSimulators(input.bootedSimulators)))
    }

    let cacheUnits = input.driveUnits
      .filter {
        rebuildableCacheUnitIDs.contains($0.id) && $0.removal == .deleteContents && $0.bytes > 0
          && !input.coveredDriveUnitIDs.contains($0.id)
      }
      .sorted { $0.bytes > $1.bytes }
    let cacheBytes = cacheUnits.reduce(0) { $0 + $1.bytes }
    if cacheBytes >= minimumCacheBytes {
      let topNames = cacheUnits.prefix(3).map { $0.localizedTitle(in: language) }.joined(
        separator: ", ")
      result.append(
        OverviewSafeAction(
          id: "safe.caches",
          symbol: "sparkles",
          title: L10n.tr("Clean rebuildable caches", language: language),
          detail: L10n.format(
            "%@ · Open and recent files are kept.", topNames, language: language),
          metric: L10n.format("Up to %@", ByteText.compact(cacheBytes), language: language),
          actionTitle: L10n.tr("Clean…", language: language),
          actionSymbol: "sparkles",
          requiresConfirmation: true,
          kind: .cleanCaches(cacheUnits)))
    }

    if input.dockerAvailable, input.dockerRebuildableBytes >= minimumDockerBytes {
      result.append(
        OverviewSafeAction(
          id: "safe.docker",
          symbol: "shippingbox",
          title: L10n.tr("Prune Docker build cache & dangling images", language: language),
          detail: L10n.tr(
            "Containers, volumes and tagged images stay untouched.", language: language),
          metric: L10n.format(
            "Up to %@", ByteText.compact(input.dockerRebuildableBytes), language: language),
          actionTitle: L10n.tr("Prune…", language: language),
          actionSymbol: "trash",
          requiresConfirmation: true,
          kind: .pruneDocker(input.dockerRebuildableBytes)))
    }

    if !input.unexcludedSpotlightDirs.isEmpty {
      let home = input.home
      let shortDirs = input.unexcludedSpotlightDirs.prefix(3).map {
        $0.hasPrefix(home) ? "~" + $0.dropFirst(home.count) : $0
      }.joined(separator: ", ")
      result.append(
        OverviewSafeAction(
          id: "safe.spotlight",
          symbol: "magnifyingglass.circle",
          title: L10n.tr("Exclude dev caches from Spotlight", language: language),
          detail: L10n.format(
            "%@ · Stops Spotlight from re-indexing caches.", shortDirs, language: language),
          metric: L10n.format(
            "%d folders", input.unexcludedSpotlightDirs.count, language: language),
          actionTitle: L10n.tr("Exclude", language: language),
          actionSymbol: "eye.slash",
          requiresConfirmation: false,
          kind: .excludeSpotlight(input.unexcludedSpotlightDirs)))
    }

    if let workload = input.consumers
      .filter({
        $0.kind == .workload && !$0.isPaused
          && !input.backgroundedConsumerIDs.contains($0.id)
          && $0.id != input.runawayConsumerID
          && $0.cpuPercent >= minimumBackgroundCPU
      })
      .max(by: { $0.cpuPercent < $1.cpuPercent })
    {
      result.append(
        OverviewSafeAction(
          id: "safe.background",
          symbol: "tortoise",
          title: L10n.format("Run %@ in background", workload.name, language: language),
          detail: L10n.tr(
            "Lowers CPU priority so your apps stay responsive · reversible anytime.",
            language: language),
          metric: "\(Int(workload.cpuPercent.rounded()))% CPU",
          actionTitle: L10n.tr("Background", language: language),
          actionSymbol: "tortoise",
          requiresConfirmation: false,
          kind: .backgroundWorkload(workload)))
    }

    return result
  }
}

/// Owns lightweight probes and execution state for Overview's Safe Quick Actions.
@MainActor
final class OverviewSafeActionsModel: ObservableObject {
  @Published private(set) var bootedSimulators: [SimulatorDeviceInfo] = []
  @Published private(set) var simulatorScanError: String?
  @Published private(set) var unexcludedSpotlightDirs: [String] = []
  @Published private(set) var busyIDs: Set<String> = []
  @Published private(set) var simulatorResult: BlitzStatusMessage?
  @Published private(set) var spotlightResult: BlitzStatusMessage?
  @Published private(set) var backgroundResult: BlitzStatusMessage?

  private let home: String
  private let simulatorService: SimulatorDeviceService
  private(set) var lastSimulatorScanAt: Date?
  private var isScanningSimulators = false
  static let simulatorRefreshInterval: TimeInterval = 60

  init(
    home: String = FileManager.default.homeDirectoryForCurrentUser.path,
    simulatorService: SimulatorDeviceService = SimulatorDeviceService()
  ) {
    self.home = home
    self.simulatorService = simulatorService
  }

  func refresh(resources: [ResourceProcess], force: Bool = false) {
    unexcludedSpotlightDirs = BackgroundLoadRules.unexcludedSpotlightCaches(home: home)
    refreshSimulators(resources: resources, force: force)
  }

  private func refreshSimulators(resources: [ResourceProcess], force: Bool) {
    guard !isScanningSimulators else { return }
    let hasSimulatorProcess = !OverviewSafeActions.simulatorProcessSignature(resources: resources)
      .isEmpty
    if !hasSimulatorProcess, !force {
      if !bootedSimulators.isEmpty { bootedSimulators = [] }
      simulatorScanError = nil
      return
    }
    if !force, let lastSimulatorScanAt,
      Date.now.timeIntervalSince(lastSimulatorScanAt) < Self.simulatorRefreshInterval
    {
      return
    }
    isScanningSimulators = true
    let service = simulatorService
    Task { [weak self] in
      let result: Result<[SimulatorDeviceInfo], Error> = await Task.detached(priority: .utility) {
        do {
          return .success(try service.list().filter { $0.state == "Booted" })
        } catch {
          return .failure(error)
        }
      }.value
      guard let self else { return }
      let activeLanguage = AppLocalization.shared.language
      switch result {
      case .success(let booted):
        self.bootedSimulators = booted
        self.simulatorScanError = nil
        self.lastSimulatorScanAt = .now
      case .failure:
        // Preserve the last known inventory and freshness timestamp so retries stay available.
        self.simulatorScanError = L10n.tr(
          "Could not read Simulator status. Refresh to retry.", language: activeLanguage)
      }
      self.isScanningSimulators = false
    }
  }

  func shutdownSimulators(
    _ devices: [SimulatorDeviceInfo],
    onRefresh: @escaping () -> Void = {}
  ) {
    let actionID = "safe.simulators"
    guard !devices.isEmpty, busyIDs.insert(actionID).inserted else { return }
    simulatorResult = nil
    let service = simulatorService
    let language = AppLocalization.shared.language
    let before = ResourceReading.now()
    Task { [weak self] in
      let outcome = await Task.detached(priority: .userInitiated) {
        var stopped: [String] = []
        var stoppedIDs: Set<String> = []
        var failed = 0
        for device in devices {
          do {
            _ = try service.execute(.init(device: device, action: .shutdown), language: language)
            stopped.append(device.name)
            stoppedIDs.insert(device.id)
          } catch {
            failed += 1
          }
        }
        let listResult: Result<[SimulatorDeviceInfo], Error>
        do {
          listResult = .success(try service.list().filter { $0.state == "Booted" })
        } catch {
          listResult = .failure(error)
        }
        return (
          stopped: stopped, stoppedIDs: stoppedIDs, failed: failed, listResult: listResult
        )
      }.value
      let after = await ResourceReading.settled()
      guard let self else { return }
      let activeLanguage = AppLocalization.shared.language
      switch outcome.listResult {
      case .success(let remaining):
        self.bootedSimulators = remaining
        self.simulatorScanError = nil
        self.lastSimulatorScanAt = .now
      case .failure:
        // Keep unstopped devices visible so the user can retry rather than wiping to empty.
        self.bootedSimulators = self.bootedSimulators.filter { !outcome.stoppedIDs.contains($0.id) }
        self.simulatorScanError = L10n.tr(
          "Could not read Simulator status. Refresh to retry.", language: activeLanguage)
      }
      if outcome.stopped.isEmpty {
        self.simulatorResult = .init(
          text: L10n.tr(
            "Could not shut down booted simulators. Check Simulator or refresh.",
            language: activeLanguage),
          tone: .warning)
      } else {
        let names = outcome.stopped.prefix(2).joined(separator: ", ")
        let memoryNote = MeasuredResult.memory(
          .init(before: before, after: after), language: activeLanguage)
        let headline: String =
          if outcome.failed == 0 {
            outcome.stopped.count == 1
              ? L10n.format("Shut down 1 simulator (%@).", names, language: activeLanguage)
              : L10n.format(
                "Shut down %d simulators (%@).", outcome.stopped.count, names,
                language: activeLanguage)
          } else {
            L10n.format(
              "Shut down %d simulators (%@); %d could not be shut down.",
              outcome.stopped.count, names, outcome.failed, language: activeLanguage)
          }
        self.simulatorResult = .init(
          text: "\(headline) \(memoryNote)",
          tone: outcome.failed == 0 ? .good : .warning)
      }
      self.busyIDs.remove(actionID)
      onRefresh()
    }
  }

  func excludeSpotlight(_ dirs: [String]) {
    let actionID = "safe.spotlight"
    guard !dirs.isEmpty, busyIDs.insert(actionID).inserted else { return }
    spotlightResult = nil
    let activeLanguage = AppLocalization.shared.language
    let result = BackgroundLoadActions.excludeSpotlightCachesResult(
      dirs, home: home, language: activeLanguage)
    unexcludedSpotlightDirs = BackgroundLoadRules.unexcludedSpotlightCaches(home: home)
    spotlightResult = .init(text: result.message, tone: result.succeeded ? .good : .warning)
    busyIDs.remove(actionID)
  }

  func recordBackgroundResult(_ result: BlitzStatusMessage) {
    backgroundResult = result
  }
}

/// Calm, table-styled Overview section showing safe actions the user can run immediately.
struct OverviewSafeActionsView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: OverviewSafeActionsModel
  @ObservedObject var monitor: SystemMonitor
  @ObservedObject var drive: DriveBreakdownModel
  @ObservedObject var docker: DockerStorageModel
  @ObservedObject var processes: DevProcessModel
  let coveredDriveUnitIDs: Set<String>
  let runawayConsumerID: String?
  @Binding var pending: PendingProcessAction?
  @State private var lastAction: OverviewSafeTriggeredAction?
  @State private var lastDockerToken: UUID?
  @State private var lastDriveToken: UUID?

  private var actions: [OverviewSafeAction] {
    OverviewSafeActions.make(
      .init(
        bootedSimulators: model.bootedSimulators,
        driveUnits: drive.breakdown?.units ?? [],
        coveredDriveUnitIDs: coveredDriveUnitIDs,
        dockerAvailable: docker.isInstalled && docker.errorMessage == nil,
        dockerRebuildableBytes: docker.snapshot?.rebuildableBytes ?? 0,
        unexcludedSpotlightDirs: model.unexcludedSpotlightDirs,
        consumers: processes.consumers,
        backgroundedConsumerIDs: processes.backgrounded,
        runawayConsumerID: runawayConsumerID),
      language: localization.language)
  }

  private var statusMessage: BlitzStatusMessage? {
    OverviewSafeActions.statusMessage(
      lastAction: lastAction,
      simulatorResult: model.simulatorResult,
      spotlightResult: model.spotlightResult,
      backgroundResult: model.backgroundResult,
      dockerIsCleaning: docker.isCleaning,
      dockerCleanupResult: docker.lastCleanupResult,
      expectedDockerToken: lastDockerToken,
      driveBusyID: drive.busyID,
      driveRemovalResult: drive.lastRemovalResult,
      expectedDriveToken: lastDriveToken)
  }

  private var simulatorSignature: [Int32] {
    OverviewSafeActions.simulatorProcessSignature(resources: processes.resources)
  }

  var body: some View {
    let items = actions
    Group {
      if !items.isEmpty || statusMessage != nil || model.simulatorScanError != nil {
        VStack(alignment: .leading, spacing: 12) {
          HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(L10n.tr("Safe quick actions")).font(BlitzType.section)
            if !items.isEmpty {
              Text("\(items.count)")
                .font(BlitzType.caption)
                .monospacedDigit()
                .foregroundStyle(BlitzUI.secondaryText)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(BlitzUI.quietFill)
                .clipShape(Capsule())
            }
            Spacer()
            Text(L10n.tr("Safe to run right now · no personal files touched"))
              .font(BlitzType.caption)
              .foregroundStyle(BlitzUI.tertiaryText)
          }

          if let status = statusMessage {
            BlitzStatusLine(text: status.text, tone: status.tone)
          }

          if let scanError = model.simulatorScanError {
            HStack(spacing: 10) {
              BlitzStatusLine(text: scanError, tone: .warning)
              Spacer(minLength: 8)
              Button {
                model.refresh(resources: processes.resources, force: true)
              } label: {
                BlitzActionLabel(title: L10n.tr("Refresh"), symbol: "arrow.clockwise")
              }
              .blitzButton(.secondary)
              .controlSize(.small)
            }
          }

          if !items.isEmpty {
            VStack(spacing: 0) {
              ForEach(items) { action in
                row(action)
                if action.id != items.last?.id {
                  BlitzRowDivider(leading: 54)
                }
              }
            }
            .blitzTable()
          }
        }
      }
    }
    .task {
      model.refresh(resources: processes.resources)
      if docker.isInstalled { docker.refreshIfNeeded() }
      while !Task.isCancelled {
        try? await Task.sleep(for: .seconds(OverviewSafeActionsModel.simulatorRefreshInterval))
        guard !Task.isCancelled else { break }
        model.refresh(resources: processes.resources)
      }
    }
    .onChange(of: simulatorSignature) { _, _ in
      model.refresh(resources: processes.resources, force: true)
    }
  }

  private func isBusy(_ action: OverviewSafeAction) -> Bool {
    if model.busyIDs.contains(action.id) { return true }
    switch action.kind {
    case .cleanCaches: return drive.busyID != nil
    case .pruneDocker: return docker.isCleaning || docker.isRefreshing
    case .shutdownSimulators, .excludeSpotlight, .backgroundWorkload: return false
    }
  }

  private func row(_ action: OverviewSafeAction) -> some View {
    let busy = isBusy(action)
    return HStack(spacing: 12) {
      BlitzIconTile(symbol: action.symbol, tone: .muted, size: 30)
      VStack(alignment: .leading, spacing: 2) {
        Text(action.title).font(BlitzType.rowTitle).lineLimit(1)
        Text(action.detail).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          .lineLimit(2)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      Text(action.metric)
        .font(BlitzType.numeric)
        .monospacedDigit()
        .foregroundStyle(BlitzUI.supportingText)
        .frame(minWidth: 92, alignment: .trailing)
      HStack(spacing: 6) {
        if busy { ProgressView().controlSize(.small) }
        Button {
          trigger(action)
        } label: {
          BlitzActionLabel(title: action.actionTitle, symbol: action.actionSymbol)
        }
        .blitzButton(.secondary)
        .controlSize(.small)
        .disabled(busy)
      }
      .frame(minWidth: 112, alignment: .trailing)
    }
    .blitzRow()
  }

  private func trigger(_ action: OverviewSafeAction) {
    let lang = localization.language
    switch action.kind {
    case .shutdownSimulators(let devices):
      lastAction = .simulators
      model.shutdownSimulators(devices, onRefresh: { monitor.refresh() })
    case .cleanCaches(let units):
      let review = DriveConfirmation(units, language: lang)
      pending = .init(
        title: review.title, message: review.message, confirmTitle: review.confirmTitle,
        confirmSymbol: review.confirmSymbol,
        perform: {
          lastAction = .caches
          lastDriveToken = drive.remove(units)
        })
    case .pruneDocker(let bytes):
      pending = .init(
        title: L10n.tr("Delete dangling Docker images and build cache?", language: lang),
        message: L10n.format(
          "Up to %@ is eligible. Tagged images, containers and database volumes are preserved. Actual free-space gain can differ.",
          ByteText.full(bytes), language: lang),
        confirmTitle: L10n.tr("Delete dangling images and cache", language: lang),
        confirmSymbol: "trash",
        perform: {
          lastAction = .docker
          lastDockerToken = docker.cleanRebuildable()
        })
    case .excludeSpotlight(let dirs):
      lastAction = .spotlight
      model.excludeSpotlight(dirs)
    case .backgroundWorkload(let consumer):
      lastAction = .background
      let result = processes.setBackground(.init(consumer: consumer, background: true))
      model.recordBackgroundResult(result)
    }
  }
}
