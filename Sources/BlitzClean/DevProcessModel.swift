import AppKit
import Darwin
import Foundation

enum ProcessPriorityProbe {
  enum State: Equatable, Sendable {
    case backgrounded
    case normal
    case exited
    case unavailable
  }

  /// Darwin background QoS scheduling priority (`BASEPRI_BACKGROUND = 4`).
  static let backgroundPriorityCeiling: Int32 = 4

  /// Queries Darwin background priority while distinguishing confirmed exit (`ESRCH`) and
  /// transient read failures from normal priority.
  static func state(of processID: Int32) -> State {
    var info = proc_taskinfo()
    let expected = Int32(MemoryLayout<proc_taskinfo>.size)
    errno = 0
    let actual = proc_pidinfo(processID, PROC_PIDTASKINFO, 0, &info, expected)
    if actual == expected {
      return info.pti_priority <= backgroundPriorityCeiling ? .backgrounded : .normal
    }
    if errno == ESRCH { return .exited }
    if kill(processID, 0) == -1, errno == ESRCH { return .exited }
    return .unavailable
  }

  /// Convenience helper for live checks.
  static func isBackgrounded(_ processID: Int32) -> Bool {
    state(of: processID) == .backgrounded
  }
}

/// Persists validated process identities moved to Darwin background priority and reconciles them
/// against live process identities and kernel priority across refreshes and app restarts.
struct BackgroundedProcessTracker {
  private let storeURL: URL
  private let priorityState: (Int32) -> ProcessPriorityProbe.State
  private let readIdentity: (Int32) -> DevProcessIdentity?
  private(set) var tracked: [Int32: DevProcessIdentity]

  init(
    storeURL: URL = AppData.file("backgrounded-processes.json"),
    priorityState: @escaping (Int32) -> ProcessPriorityProbe.State = ProcessPriorityProbe.state,
    readIdentity: @escaping (Int32) -> DevProcessIdentity? = DevProcessIdentity.read
  ) {
    self.storeURL = storeURL
    self.priorityState = priorityState
    self.readIdentity = readIdentity
    if let data = try? Data(contentsOf: storeURL),
      let list = try? JSONDecoder().decode([DevProcessIdentity].self, from: data)
    {
      tracked = Dictionary(uniqueKeysWithValues: list.map { ($0.process.processID, $0) })
    } else {
      tracked = [:]
    }
  }

  mutating func record(_ identities: [DevProcessIdentity]) {
    guard !identities.isEmpty else { return }
    for identity in identities {
      tracked[identity.process.processID] = identity
    }
    save()
  }

  mutating func remove(processIDs: [Int32]) {
    var changed = false
    for pid in processIDs where tracked.removeValue(forKey: pid) != nil {
      changed = true
    }
    if changed { save() }
  }

  /// Drops only confirmed exited, PID-reused, or normal-priority entries; preserves entries across
  /// transient scan/probe read failures so later successful scans recover the Normal priority action.
  mutating func reconcile(
    consumers: [ResourceConsumer],
    liveIdentities: [Int32: DevProcessIdentity]
  ) -> Set<String> {
    var nextTracked: [Int32: DevProcessIdentity] = [:]
    var activeBackgroundPIDs: Set<Int32> = []
    for (pid, expected) in tracked {
      let live = liveIdentities[pid] ?? readIdentity(pid)
      let prio = priorityState(pid)
      if let live {
        guard expected.matches(live) else { continue }
        switch prio {
        case .backgrounded:
          nextTracked[pid] = live
          activeBackgroundPIDs.insert(pid)
        case .normal, .exited:
          continue
        case .unavailable:
          // Identity still matches; keep persisted record and UI restore state until next clean probe.
          nextTracked[pid] = live
          activeBackgroundPIDs.insert(pid)
        }
      } else {
        switch prio {
        case .exited, .normal:
          continue
        case .backgrounded, .unavailable:
          // Snapshot omitted this PID transiently; preserve record on disk without falsely matching another PID.
          nextTracked[pid] = expected
        }
      }
    }
    if nextTracked != tracked {
      tracked = nextTracked
      save()
    }
    guard !activeBackgroundPIDs.isEmpty else { return [] }
    return Set(
      consumers.compactMap { consumer in
        consumer.processIDs.contains { activeBackgroundPIDs.contains($0) } ? consumer.id : nil
      })
  }

  private func save() {
    let list = tracked.values.sorted { $0.process.processID < $1.process.processID }
    if list.isEmpty {
      try? FileManager.default.removeItem(at: storeURL)
      return
    }
    guard let data = try? JSONEncoder().encode(list) else { return }
    try? FileManager.default.createDirectory(
      at: storeURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? data.write(to: storeURL, options: .atomic)
  }
}

@MainActor
final class DevProcessModel: ObservableObject {
  @Published private(set) var processes: [DevProcess] = []
  @Published private(set) var cpuProcesses: [CPUProcess] = []
  @Published private(set) var resources: [ResourceProcess] = []
  @Published private(set) var workspaceRoots: [Int32: String] = [:]
  @Published private(set) var threads: [AIThread] = []
  @Published private(set) var stoppingThreads: Set<String> = []
  @Published private(set) var threadMessage: String?
  @Published private(set) var stoppingIDs: Set<Int32> = []
  @Published private(set) var consumers: [ResourceConsumer] = []
  @Published private(set) var activity = ConsumerActivity.load()
  /// Consumers with at least one surviving validated process running in Darwin background priority.
  @Published private(set) var backgrounded: Set<String> = []
  private var backgroundTracker = BackgroundedProcessTracker()
  @Published private(set) var actingConsumers: Set<String> = []
  @Published private(set) var consumerMessage: String?

  func setActingConsumer(_ id: String, active: Bool) {
    if active {
      actingConsumers.insert(id)
    } else {
      actingConsumers.remove(id)
    }
  }
  private var identities: [Int32: DevProcessIdentity] = [:]
  @Published private(set) var isRefreshing = false
  /// Set when an action asks for a refresh while one is running; that scan started before the
  /// action, so another runs right after it.
  private var refreshRequested = false
  @Published private(set) var scannedAt: Date?
  @Published private(set) var statusMessage: String?
  @Published private(set) var probes: [Int: PortProbe] = [:]

  @Published private(set) var pressure = PressureAssessment.checking
  @Published private(set) var autoPauseDirectories = Set(
    UserDefaults.standard.stringArray(forKey: ProjectPausePolicy.key) ?? [])
  @Published private(set) var projectTargets: [String: ProjectPauseTarget] = [:]
  @Published private(set) var projectAction: String?
  @Published private(set) var actingProjects: Set<String> = []
  @Published private(set) var projectMessages: [String: String] = [:]
  @Published private(set) var scanDuration: TimeInterval = 0
  @Published private(set) var leftovers: [LeftoverProcess] = []
  @Published private(set) var stoppingLeftovers: Set<Int32> = []
  @Published private(set) var leftoverMessage: String?
  @Published private(set) var hiddenLeftoverNames =
    UserDefaults.standard.stringArray(forKey: LeftoverProcessFinder.hiddenKey) ?? []
  private let sentinel = PressureSentinel()
  /// A server that stopped leaves a dead port on screen until the next scan; with no window open that scan
  /// waits a minute, so a stopped server triggers one sooner, at most every 15 seconds.
  private var lastExitCheck = Date.distantPast
  /// Builds the brake paused before memory ran out.
  @Published private(set) var brakePaused: [BuildBrakeEntry] = []
  private let scanner = DevProcessScanner()
  private let prober = PortProber()
  private var timer: Timer?
  private var probing: Set<Int> = []
  private var portOwners: [Int: Set<Int32>] = [:]

  init() {
    sentinel.start { [weak self] update in
      Task { @MainActor [weak self] in
        guard let self else { return }
        if self.pressure.publishes(.init(next: update.assessment, active: NSApp?.isActive == true))
        {
          self.pressure = update.assessment
        }
        ResourceSnapshotCache.pressure = update.assessment
        if self.brakePaused != update.paused { self.brakePaused = update.paused }
        if let action = update.action {
          self.projectAction = action
          self.refresh()
        }
      }
    }
    startAutoRefresh()
    refresh()
  }

  var summary: DevProcessSummary {
    DevProcessSummary(processes: processes)
  }

  func startAutoRefresh() {
    guard timer == nil else {
      return
    }

    let timer = Timer(timeInterval: 3, repeats: true) { [weak self] _ in
      Task { @MainActor in
        self?.refreshIfStale()
      }
    }
    RunLoop.main.add(timer, forMode: .common)
    self.timer = timer
  }

  func refreshIfStale() {
    guard !isRefreshing else { return }
    if Date.now.timeIntervalSince(lastExitCheck) >= 15,
      processes.contains(where: {
        !$0.listeningPorts.isEmpty && kill($0.processID, 0) != 0 && errno == ESRCH
      })
    {
      lastExitCheck = .now
      refresh()
      return
    }
    let interval =
      autoPauseDirectories.isEmpty
      ? RefreshCadence.interval(.processes) : min(15, RefreshCadence.interval(.processes))
    if let scannedAt, Date().timeIntervalSince(scannedAt) < interval {
      return
    }

    refresh()
  }

  func refresh() {
    guard !isRefreshing else {
      refreshRequested = true
      return
    }

    isRefreshing = true
    let scanner = scanner
    let started = Date.now

    Task { [weak self] in
      let scanned = await Task.detached(priority: .utility) {
        scanner.snapshot()
      }.value

      guard let self else {
        return
      }

      if processes != scanned.processes { processes = scanned.processes }
      if cpuProcesses != scanned.cpuProcesses { cpuProcesses = scanned.cpuProcesses }
      if resources != scanned.resources { resources = scanned.resources }
      if workspaceRoots != scanned.workspaceRoots { workspaceRoots = scanned.workspaceRoots }
      if threads != scanned.threads { threads = scanned.threads }
      if leftovers != scanned.leftovers { leftovers = scanned.leftovers }
      ResourceSnapshotCache.groups = ResourceOwnership.groups(scanned.resources)
      ResourceSnapshotCache.scannedAt = .now
      identities = scanned.identities
      let stopped = Set(
        scanned.identities.values.filter(\.process.stopped).map(\.process.processID))
      let built = ResourceConsumers.build(
        .init(threads: scanned.threads, resources: scanned.resources, stopped: stopped))
      if consumers != built { consumers = built }
      let nextBackgrounded = backgroundTracker.reconcile(
        consumers: built, liveIdentities: scanned.identities)
      if backgrounded != nextBackgrounded { backgrounded = nextBackgrounded }
      var next = activity
      next.record(.init(consumers: built, date: .now))
      if next != activity {
        activity = next
        next.save()
      }
      scannedAt = .now
      isRefreshing = false
      scanDuration = Date.now.timeIntervalSince(started)
      statusMessage = scanned.problems.isEmpty ? nil : scanned.problems.joined(separator: " ")
      updateProjectTargets()
      if pressure.risk < .warning { probeStalePorts() }
      if refreshRequested {
        refreshRequested = false
        refresh()
      }
    }
  }

  private struct ProjectCacheKey: Equatable {
    let scannedAt: Date?
    let preferences: [WorkspacePreference]
  }

  private var projectCache: (key: ProjectCacheKey, projects: [WorkspaceProject])?

  /// Resolved projects for the latest scan, reused until a new scan or preference change.
  func projects(_ preferences: [WorkspacePreference]) -> [WorkspaceProject] {
    let key = ProjectCacheKey(scannedAt: scannedAt, preferences: preferences)
    if let projectCache, projectCache.key == key { return projectCache.projects }
    let projects = WorkspaceCatalog.resolvedProjects(
      .init(
        input: .init(resources: resources, processes: processes, preferences: preferences),
        roots: workspaceRoots))
    projectCache = (key, projects)
    return projects
  }

  func updateProjectTargets() {
    let projects = WorkspaceCatalog.resolvedProjects(
      .init(
        input: .init(
          resources: resources, processes: processes, preferences: WorkspacePreferences.load()),
        roots: workspaceRoots))
    projectTargets = Dictionary(
      projects.compactMap { project in
        ProjectPausePolicy.target(
          .init(
            project: project, identities: identities, excludedIDs: [],
            date: scannedAt ?? .distantPast)
        )
        .map { (project.directory, $0) }
      }, uniquingKeysWith: { first, _ in first })
    updateSentinelTargets()
  }

  private func updateSentinelTargets() {
    let excluded = Set(threads.flatMap(\.processIDs))
    sentinel.update(
      projectTargets.values.compactMap { target in
        guard !actingProjects.contains(target.directory) else { return nil }
        var value = target
        value.identities = target.identities.filter { !excluded.contains($0.process.processID) }
        return value.identities.isEmpty ? nil : value
      })
  }

  struct BrakeRequest {
    let entry: BuildBrakeEntry
    let stop: Bool
  }

  /// Resumes a paused build, or stops it to free the memory it holds.
  func releaseBrake(_ request: BrakeRequest) {
    brakePaused.removeAll { $0 == request.entry }
    sentinel.release(.init(entry: request.entry, signal: request.stop ? SIGTERM : SIGCONT))
    let activeLanguage = AppLocalization.shared.language
    projectAction =
      request.stop
      ? L10n.format(
        "Stopped %@; its %@ is free again.", request.entry.process.label,
        ByteText.compact(request.entry.process.footprint), language: activeLanguage)
      : L10n.format("Resumed %@.", request.entry.process.label, language: activeLanguage)
    refresh()
  }

  struct AutoPauseRequest {
    let directory: String
    let enabled: Bool
  }

  func setAutoPause(_ request: AutoPauseRequest) {
    if request.enabled {
      autoPauseDirectories.insert(request.directory)
    } else {
      autoPauseDirectories.remove(request.directory)
    }
    UserDefaults.standard.set(Array(autoPauseDirectories), forKey: ProjectPausePolicy.key)
    updateProjectTargets()
  }

  func pauseProject(_ target: ProjectPauseTarget) {
    guard actingProjects.insert(target.directory).inserted else { return }
    projectMessages[target.directory] = nil
    updateSentinelTargets()
    Task { [weak self] in
      let result = await Task.detached(priority: .userInitiated) {
        guard target.isPaused || !WorkspacePreferences.isKeptRunning(target.directory) else {
          return WorkloadControl.Result(affected: 0, remaining: 0, retainedBytes: 0, identities: [])
        }
        return await WorkloadControl.execute(
          .init(
            identities: target.identities,
            signal: target.isPaused ? .resume : .pause))
      }.value
      guard let self else { return }
      let activeLanguage = AppLocalization.shared.language
      projectMessages[target.directory] =
        result.completed
        ? (target.isPaused
          ? L10n.format(
            "%@: %d processes resumed.", target.name, result.affected, language: activeLanguage)
          : L10n.format(
            "%@: %d processes suspended; RAM is still held.", target.name, result.affected,
            language: activeLanguage))
        : L10n.format(
          "Action incomplete. %d processes remain; refresh and review.", result.remaining,
          language: activeLanguage)
      actingProjects.remove(target.directory)
      refresh()
    }
  }

  func stopProjectWorkers(_ target: ProjectPauseTarget) {
    guard actingProjects.insert(target.directory).inserted else { return }
    projectAction = nil
    projectMessages[target.directory] = nil
    updateSentinelTargets()
    Task { [weak self] in
      let activeLanguage = AppLocalization.shared.language
      let outcome = await Task.detached(priority: .userInitiated) { () async -> (Bool, String) in
        guard !target.keepRunning, !WorkspacePreferences.isKeptRunning(target.directory) else {
          return (
            false, L10n.tr("This project is set to Keep running.", language: activeLanguage)
          )
        }
        let result = await WorkloadControl.execute(
          .init(identities: target.identities, signal: .quit))
        guard result.affected > 0 else {
          return (
            false,
            L10n.tr(
              "Processes changed or are protected. Refresh to try again.", language: activeLanguage)
          )
        }
        let scan = DevProcessScanner().snapshot()
        let project = WorkspaceCatalog.resolvedProjects(
          .init(
            input: .init(resources: scan.resources, processes: scan.processes, preferences: []),
            roots: scan.workspaceRoots)
        ).first { $0.directory == target.directory }
        let replacement = project.flatMap {
          ProjectPausePolicy.target(
            .init(project: $0, identities: scan.identities, excludedIDs: [], date: .now))
        }
        let remaining = max(result.remaining, replacement?.identities.count ?? 0)
        return remaining == 0
          ? (
            true,
            L10n.format(
              "Stopped %d development processes.", result.affected, language: activeLanguage)
          )
          : (
            false,
            L10n.format(
              "Partially stopped: %d workers remain or restarted.", remaining,
              language: activeLanguage)
          )
      }.value
      guard let self else { return }
      if outcome.0 {
        projectAction = "\(target.name): \(outcome.1)"
      } else {
        projectMessages[target.directory] = outcome.1
      }
      actingProjects.remove(target.directory)
      refresh()
    }
  }

  func probe(_ probeFor: DevProcess) -> PortProbe? {
    probeFor.listeningPorts.lazy.compactMap { port in self.probes[port] }.first { probe in
      probe.kind != .silent
    }
  }

  private func probeStalePorts() {
    var owners: [Int: Set<Int32>] = [:]
    for process in processes {
      for port in process.listeningPorts {
        owners[port, default: []].insert(process.processID)
      }
    }
    let livePorts = Set(owners.keys)
    probes = probes.filter { port, _ in
      livePorts.contains(port) && portOwners[port] == owners[port]
    }
    portOwners = owners
    let stale = livePorts.filter { port in
      guard !probing.contains(port) else {
        return false
      }

      guard let existing = probes[port] else {
        return true
      }

      let maxAge: TimeInterval = existing.kind == .silent ? 15 * 60 : 5 * 60
      return Date().timeIntervalSince(existing.probedAt) > maxAge
    }.sorted()

    guard !stale.isEmpty else {
      return
    }

    probing.formUnion(stale)
    let prober = prober
    let expectedOwners = owners
    Task { [weak self] in
      await withTaskGroup(of: PortProbe.self) { group in
        var nextIndex = 0
        while nextIndex < min(6, stale.count) {
          let port = stale[nextIndex]
          nextIndex += 1
          group.addTask {
            await prober.probe(port: port)
          }
        }

        for await probe in group {
          if self?.portOwners[probe.port] == expectedOwners[probe.port] {
            self?.probes[probe.port] = probe
          }
          self?.probing.remove(probe.port)
          if nextIndex < stale.count {
            let port = stale[nextIndex]
            nextIndex += 1
            group.addTask {
              await prober.probe(port: port)
            }
          }
        }
      }
    }
  }

  func stop(_ request: DevStopRequest) {
    guard !WorkspacePreferences.isKeptRunning(request.process.workingDirectory) else {
      statusMessage = L10n.tr(
        "This project is set to Keep running. Change it in Projects before stopping a process.",
        language: AppLocalization.shared.language)
      return
    }
    guard stoppingIDs.insert(request.process.processID).inserted else { return }
    statusMessage = DevProcessStopper.stop(request)
    Task { [weak self] in
      try? await Task.sleep(for: .milliseconds(800))
      self?.stoppingIDs.remove(request.process.processID)
      self?.refresh()
    }
  }

  /// AI threads by ID; the scanner can report one session twice, so the first wins instead of trapping.
  var threadsByID: [String: AIThread] {
    Dictionary(threads.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
  }

  struct ConsumerSignal {
    let consumer: ResourceConsumer
    let signal: AIThreadSignal
  }

  /// Pauses, resumes or stops an AI session or terminal workload, checking each process's identity first.
  func signal(_ request: ConsumerSignal) {
    let consumer = request.consumer
    if let id = consumer.threadID, let thread = threads.first(where: { $0.id == id }) {
      signalThread(thread, request.signal)
      return
    }
    guard consumer.kind == .workload, actingConsumers.insert(consumer.id).inserted else { return }
    consumerMessage = nil
    let expected = consumer.processIDs.compactMap { identities[$0] }
    let signal = request.signal
    let before = ResourceReading.now()
    Task { [weak self] in
      let result = await Task.detached(priority: .userInitiated) {
        await WorkloadControl.execute(.init(identities: expected, signal: signal))
      }.value
      let after = signal == .quit || signal == .forceQuit ? await ResourceReading.settled() : before
      guard let self else { return }
      let activeLanguage = AppLocalization.shared.language
      let name = consumer.name
      consumerMessage =
        if result.affected == 0 {
          L10n.format(
            "%@ already exited or changed. The list is refreshed.", name, language: activeLanguage)
        } else if result.remaining > 0 {
          signal == .quit || signal == .forceQuit
            ? L10n.format(
              "%@ is still running. Use Force Quit to end it now.", name, language: activeLanguage)
            : L10n.format(
              "%@ has processes that did not respond yet.", name, language: activeLanguage)
        } else {
          switch signal {
          case .pause:
            L10n.format(
              "%@ paused · CPU stopped, %@ still held.", name, ByteText.full(consumer.memoryBytes),
              language: activeLanguage)
          case .resume:
            L10n.format("%@ resumed.", name, language: activeLanguage)
          case .quit, .forceQuit:
            L10n.format("%@ stopped.", name, language: activeLanguage) + " "
              + MeasuredResult.memory(.init(before: before, after: after), language: activeLanguage)
          }
        }
      actingConsumers.remove(consumer.id)
      refresh()
    }
  }

  /// The result of a batch action that spans several consumers, measured by the caller.
  func report(_ text: String) {
    consumerMessage = text
  }

  struct ConsumerPriority {
    let consumer: ResourceConsumer
    let background: Bool
  }

  /// Background priority gives a consumer CPU only when nothing else needs it; it is reversible.
  @discardableResult
  func setBackground(_ request: ConsumerPriority) -> BlitzStatusMessage {
    let activeLanguage = AppLocalization.shared.language
    let consumer = request.consumer
    var changedIdentities: [DevProcessIdentity] = []
    for pid in consumer.processIDs {
      guard let expected = identities[pid], let current = DevProcessIdentity.read(pid),
        expected.matches(current), current.process.owner == getuid(), pid != getpid()
      else { continue }
      if setpriority(PRIO_DARWIN_PROCESS, id_t(pid), request.background ? PRIO_DARWIN_BG : 0) == 0 {
        changedIdentities.append(current)
      }
    }
    guard !changedIdentities.isEmpty else {
      if !request.background {
        backgroundTracker.remove(processIDs: consumer.processIDs)
        backgrounded = backgroundTracker.reconcile(
          consumers: consumers, liveIdentities: identities)
      }
      let text = L10n.format(
        "%@ changed or exited. The list is refreshed.", consumer.name, language: activeLanguage)
      consumerMessage = text
      refresh()
      return .init(text: text, tone: .warning)
    }
    if request.background {
      backgroundTracker.record(changedIdentities)
      backgrounded = backgroundTracker.reconcile(
        consumers: consumers, liveIdentities: identities)
      let text = L10n.format(
        "%@ now runs in the background: it only gets CPU that nothing else needs.",
        consumer.name, language: activeLanguage)
      consumerMessage = text
      return .init(text: text, tone: .good)
    } else {
      backgroundTracker.remove(processIDs: consumer.processIDs)
      backgrounded = backgroundTracker.reconcile(
        consumers: consumers, liveIdentities: identities)
      let text = L10n.format(
        "%@ runs at normal priority again.", consumer.name, language: activeLanguage)
      consumerMessage = text
      return .init(text: text, tone: .good)
    }
  }

  func pauseThread(_ thread: AIThread) {
    signalThread(thread, .pause)
  }

  func resumeThread(_ thread: AIThread) {
    signalThread(thread, .resume)
  }

  func stopThread(_ thread: AIThread, force: Bool) {
    signalThread(thread, force ? .forceQuit : .quit)
  }

  private func signalThread(_ thread: AIThread, _ signal: AIThreadSignal) {
    guard stoppingThreads.insert(thread.id).inserted else { return }
    let request = AIThreadStopRequest(
      thread: thread, expected: identities.filter { thread.processIDs.contains($0.key) },
      force: signal == .forceQuit)
    let label = thread.displayName
    Task { [weak self] in
      let outcome = await Task.detached(priority: .userInitiated) { () async -> String? in
        let result = await WorkloadControl.execute(
          .init(identities: Array(request.expected.values), signal: signal))
        guard result.affected > 0 else { return nil }
        if result.remaining > 0 {
          return signal == .pause
            ? "pause-pending" : signal == .resume ? "resume-pending" : "still-running"
        }
        switch signal {
        case .pause:
          for _ in 0..<8 {
            if AIThreadStopper.paused(request) { return "paused" }
            try? await Task.sleep(for: .milliseconds(50))
          }
          return "pause-pending"
        case .resume:
          for _ in 0..<8 {
            if !AIThreadStopper.paused(request), AIThreadStopper.running(request) {
              return "resumed"
            }
            try? await Task.sleep(for: .milliseconds(50))
          }
          return "resume-pending"
        case .quit, .forceQuit:
          for _ in 0..<12 {
            guard AIThreadStopper.running(request) else { return "quit" }
            try? await Task.sleep(for: .milliseconds(250))
          }
          return "still-running"
        }
      }.value
      guard let self else { return }
      let activeLanguage = AppLocalization.shared.language
      threadMessage =
        switch (signal, outcome) {
        case (_, nil):
          L10n.format(
            "%@ already exited or changed. The list is refreshed.", label,
            language: activeLanguage)
        case (.pause, "paused"):
          L10n.format(
            "%@ paused · CPU stopped, %@ RAM still held. Resume when you want it back.", label,
            ByteText.full(thread.memoryBytes), language: activeLanguage)
        case (.pause, "pause-pending"):
          L10n.format(
            "Pause requested for %@. Some local processes have not stopped yet.", label,
            language: activeLanguage)
        case (.resume, "resumed"):
          L10n.format("%@ resumed", label, language: activeLanguage)
        case (.resume, "resume-pending"):
          L10n.format(
            "Resume requested for %@. Checking the local processes.", label,
            language: activeLanguage)
        case (.forceQuit, "quit"):
          L10n.format(
            "%@ force quit · it was using %@", label, ByteText.full(thread.memoryBytes),
            language: activeLanguage)
        case (.quit, "quit"):
          L10n.format(
            "%@ quit · it was using %@", label, ByteText.full(thread.memoryBytes),
            language: activeLanguage)
        case (.quit, "still-running"), (.forceQuit, "still-running"):
          L10n.format(
            "%@ is still running. Use Force Quit to end it now.", label, language: activeLanguage)
        default: nil
        }
      stoppingThreads.remove(thread.id)
      refresh()
    }
  }

  var visibleLeftovers: [LeftoverProcess] {
    let hidden = Set(hiddenLeftoverNames)
    return leftovers.filter { !hidden.contains($0.executableName) }
  }

  struct LeftoverVisibility {
    let name: String
    let hidden: Bool
  }

  func setLeftoverName(_ input: LeftoverVisibility) {
    let name = input.name
    hiddenLeftoverNames.removeAll { $0 == name }
    if input.hidden { hiddenLeftoverNames.append(name) }
    UserDefaults.standard.set(hiddenLeftoverNames, forKey: LeftoverProcessFinder.hiddenKey)
  }

  func showHiddenLeftovers() {
    hiddenLeftoverNames = []
    UserDefaults.standard.removeObject(forKey: LeftoverProcessFinder.hiddenKey)
  }

  struct LeftoverQuit {
    let targets: [LeftoverProcess]
    let force: Bool
  }

  func quitLeftovers(_ input: LeftoverQuit) {
    let requests = input.targets.compactMap { process -> LeftoverStopRequest? in
      guard !stoppingLeftovers.contains(process.processID) else { return nil }
      return LeftoverStopRequest(process: process, force: input.force)
    }
    guard !requests.isEmpty else { return }
    let ids = requests.map(\.process.processID)
    stoppingLeftovers.formUnion(ids)
    leftoverMessage = nil
    Task { [weak self] in
      let outcome = await Task.detached(priority: .userInitiated) {
        () async -> Result<(signaled: [LeftoverStopRequest], running: Int), CommandReadError> in
        switch LeftoverProcessStopper.signals(requests) {
        case .failure(let error): return .failure(error)
        case .success(let signaled):
          for _ in 0..<12 {
            if !signaled.contains(where: LeftoverProcessStopper.isCurrent) { break }
            try? await Task.sleep(for: .milliseconds(250))
          }
          return .success((signaled, signaled.filter(LeftoverProcessStopper.isCurrent).count))
        }
      }.value
      guard let self else { return }
      let activeLanguage = AppLocalization.shared.language
      switch outcome {
      case .success(let outcome):
        leftoverMessage = Self.localizedLeftoverMessage(
          .init(requested: requests, signaled: outcome.signaled, running: outcome.running),
          language: activeLanguage)
      case .failure(let error):
        leftoverMessage = L10n.format(
          "Nothing was quit. Couldn't read the background jobs macOS manages: %@.", error.reason,
          language: activeLanguage)
      }
      stoppingLeftovers.subtract(ids)
      refresh()
    }
  }

  struct LeftoverOutcome {
    let requested: [LeftoverStopRequest]
    let signaled: [LeftoverStopRequest]
    let running: Int
  }

  nonisolated static func leftoverMessage(_ outcome: LeftoverOutcome) -> String {
    localizedLeftoverMessage(outcome, language: .en)
  }

  nonisolated static func localizedLeftoverMessage(
    _ outcome: LeftoverOutcome, language: AppLanguage
  ) -> String {
    let skipped = outcome.requested.count - outcome.signaled.count
    let ended = outcome.signaled.count - outcome.running
    let force = outcome.requested.first?.force == true
    guard outcome.requested.count > 1 else {
      let title =
        outcome.requested.first?.process.title ?? L10n.tr("The process", language: language)
      if skipped > 0 {
        return L10n.format(
          "%@ was not quit: it exited, changed, or is protected. The list is refreshed.", title,
          language: language)
      }
      if outcome.running > 0 {
        return L10n.format(
          "%@ is still running. Use Force Quit to end it now.", title, language: language)
      }
      if let bytes = outcome.requested.first?.process.memoryBytes {
        return force
          ? L10n.format(
            "%@ force quit · it was using %@", title, ByteText.full(bytes), language: language)
          : L10n.format(
            "%@ quit · it was using %@", title, ByteText.full(bytes), language: language)
      }
      return force
        ? L10n.format("%@ force quit", title, language: language)
        : L10n.format("%@ quit", title, language: language)
    }
    var parts = [
      L10n.format(
        "Quit %d of %d leftover processes", ended, outcome.requested.count, language: language)
    ]
    if outcome.running > 0 {
      parts.append(L10n.format("%d still running", outcome.running, language: language))
    }
    if skipped > 0 {
      parts.append(
        L10n.format("%d exited, changed, or protected", skipped, language: language))
    }
    return parts.joined(separator: " · ")
  }

  func stopRequest(_ process: DevProcess) -> DevStopRequest {
    DevStopRequest(
      process: process, expected: identities[process.processID], force: false)
  }

  func stopProject(_ requests: [DevStopRequest]) {
    guard
      !requests.contains(where: { WorkspacePreferences.isKeptRunning($0.process.workingDirectory) })
    else {
      statusMessage = L10n.tr(
        "This project is set to Keep running. Change it in Projects before stopping servers.",
        language: AppLocalization.shared.language)
      return
    }
    let candidates = requests.filter {
      $0.process.canStopWithProject && !stoppingIDs.contains($0.process.processID)
    }
    guard !candidates.isEmpty else { return }
    stoppingIDs.formUnion(candidates.map { $0.process.processID })
    Task { [weak self] in
      let messages = await Task.detached(priority: .userInitiated) {
        candidates.map { DevProcessStopper.stop($0) }
      }.value
      guard let self else { return }
      statusMessage = messages.joined(separator: " · ")
      try? await Task.sleep(for: .milliseconds(800))
      stoppingIDs.subtract(candidates.map { $0.process.processID })
      refresh()
    }
  }

  func openPort(_ port: Int) {
    guard let url = URL(string: "http://localhost:\(port)") else {
      return
    }

    NSWorkspace.shared.open(url)
  }
}
