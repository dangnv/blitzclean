import AppKit
import Foundation

@MainActor
final class AIAdvisorModel: ObservableObject {
  struct ActionOutcome: Equatable {
    let succeeded: Bool
    let message: String
  }

  @Published var config: AIAdvisorConfig
  @Published var question: String = ""
  @Published private(set) var isDiagnosing = false
  @Published private(set) var diagnosisGeneration: Int = 0
  @Published private(set) var diagnosisText: String?
  @Published private(set) var lastSnapshot: String?
  @Published private(set) var lastDiagnosedAt: Date?
  @Published private(set) var errorMessage: String?
  @Published private(set) var actions: [AIAdvisorAction] = []
  @Published private(set) var outcomes: [String: ActionOutcome] = [:]
  @Published private(set) var executingActionIDs: Set<String> = []
  @Published private(set) var backgroundFindings: [BackgroundFinding] = []
  @Published private(set) var bootedSimulators: [SimulatorDeviceInfo] = []
  private var diagnosedLeftovers: [Int32: LeftoverProcess] = [:]
  private let defaults: UserDefaults
  private let readKey: (String) throws -> String?
  private let writeKey: (String, String) throws -> Void
  private var keyReadFailed = false

  struct DiagnosisPayload: Sendable {
    let text: String
    let snapshot: String
    let actions: [AIAdvisorAction]
    let backgroundFindings: [BackgroundFinding]
    let bootedSimulators: [SimulatorDeviceInfo]
    let leftovers: [LeftoverProcess]
  }

  /// Atomically publishes a completed diagnosis and advances `diagnosisGeneration`.
  func applyDiagnosis(_ payload: DiagnosisPayload) {
    diagnosisGeneration += 1
    diagnosisText = payload.text
    lastSnapshot = payload.snapshot
    actions = payload.actions
    backgroundFindings = payload.backgroundFindings
    bootedSimulators = payload.bootedSimulators
    diagnosedLeftovers = Dictionary(
      payload.leftovers.map { ($0.processID, $0) }, uniquingKeysWith: { first, _ in first })
    outcomes = [:]
    lastDiagnosedAt = .now
    errorMessage = nil
  }

  /// Whether starting a new diagnosis is allowed right now.
  var canStartDiagnosis: Bool {
    !isDiagnosing && executingActionIDs.isEmpty
  }

  /// Records completion for an executed action only if the originating diagnosis generation is still active.
  func finishExecution(actionID: String, expectedGeneration: Int, outcome: ActionOutcome) {
    executingActionIDs.remove(actionID)
    if diagnosisGeneration == expectedGeneration {
      outcomes[actionID] = outcome
    }
  }

  /// Marks an action busy for testing or execution bookkeeping.
  func markExecuting(_ actionID: String) {
    executingActionIDs.insert(actionID)
  }

  /// Validates that an execution request matches the active diagnosis generation and is not racing a new diagnosis.
  func staleExecutionReason(for expectedGeneration: Int, language: AppLanguage? = nil) -> String? {
    if isDiagnosing {
      return L10n.tr(
        "A new diagnosis is running. Wait for it to finish before executing actions.",
        language: language)
    }
    if expectedGeneration != diagnosisGeneration {
      return L10n.tr(
        "This proposal is from an older diagnosis. Review the latest diagnosis first.",
        language: language)
    }
    return nil
  }

  /// Validates that a diagnosed leftover process still matches its original identity.
  func validatedLeftover(pid: Int32, liveLeftovers: [LeftoverProcess]) -> LeftoverProcess? {
    guard let diagnosed = diagnosedLeftovers[pid],
      let current = liveLeftovers.first(where: { $0.processID == pid }),
      current.identity == diagnosed.identity
    else { return nil }
    return diagnosed
  }

  static let quickPrompts: [String] = [
    "Why is my Mac slow right now? Rank the safest fixes first.",
    "Give me a safe RAM & swap cleanup plan without interrupting active work.",
    "Audit background services, VMs, and idle dev tools I can turn off.",
  ]

  init(
    defaults: UserDefaults = .standard,
    readKey: @escaping (String) throws -> String? = { try AIAdvisorKeychain.read(account: $0) },
    writeKey: @escaping (String, String) throws -> Void = {
      try AIAdvisorKeychain.write($0, account: $1)
    }
  ) {
    self.defaults = defaults
    self.readKey = readKey
    self.writeKey = writeKey
    config = .preferences(defaults: defaults)
    do { config = try .load(defaults: defaults, readKey: readKey) } catch {
      keyReadFailed = true
      errorMessage = error.localizedDescription
    }
  }

  func updateProvider(_ provider: AIAdvisorProvider) {
    do {
      try config.switchProvider(
        to: provider, defaults: defaults, readKey: readKey, writeKey: writeKey)
      keyReadFailed = false
      errorMessage = nil
    } catch { errorMessage = error.localizedDescription }
  }

  @discardableResult
  func saveConfig() -> Bool {
    do {
      if keyReadFailed, config.provider.requiresAPIKey, !config.apiKeyEdited {
        // Retry a locked/unavailable Keychain without discarding unsaved endpoint/model edits.
        try config.reloadAPIKey(readKey: readKey)
      }
      try config.save(defaults: defaults, writeKey: writeKey)
      keyReadFailed = false
      errorMessage = nil
      return true
    } catch {
      errorMessage = error.localizedDescription
      return false
    }
  }

  func diagnose(
    prompt: String? = nil,
    monitor: SystemMonitor,
    memory: MemoryRescueModel,
    processes: DevProcessModel
  ) {
    guard !isDiagnosing else { return }
    guard executingActionIDs.isEmpty else {
      errorMessage = L10n.tr("Wait for running actions to finish before starting a new diagnosis.")
      return
    }
    let trimmed = (prompt ?? question).trimmingCharacters(in: .whitespacesAndNewlines)
    let activePrompt = trimmed.isEmpty ? L10n.tr(Self.quickPrompts[0]) : trimmed
    question = activePrompt
    guard saveConfig() else { return }

    isDiagnosing = true
    errorMessage = nil

    let snapshot = monitor.snapshot
    let sample = memory.sample
    let pressure = processes.pressure
    let consumers = processes.consumers
    let threads = processes.threads
    let leftovers = processes.leftovers
    let resources = processes.resources
    let currentConfig = config
    let activeLanguage = AppLocalization.shared.language

    Task {
      let (findings, booted) = await Task.detached(priority: .userInitiated) {
        let bg = BackgroundLoadScanner.scan(
          .init(
            resources: resources,
            home: FileManager.default.homeDirectoryForCurrentUser.path,
            reports: "/Library/Logs/DiagnosticReports"),
          language: .en)
        let sims = (try? SimulatorDeviceService().list())?.filter { $0.state == "Booted" } ?? []
        return (bg, sims)
      }.value

      let snapshotText = AIAdvisorSnapshot.build(
        .init(
          snapshot: snapshot,
          sample: sample,
          pressure: pressure,
          loadAverage: AIAdvisorSnapshot.currentLoadAverage(),
          coreCount: ProcessInfo.processInfo.activeProcessorCount,
          consumers: consumers,
          threads: threads,
          leftovers: leftovers,
          backgroundFindings: findings,
          bootedSimulators: booted))

      do {
        let reply = try await AIAdvisorClient.diagnose(
          config: currentConfig, snapshot: snapshotText, question: activePrompt,
          language: activeLanguage)
        let parsed = AIAdvisorActionParser.parse(reply)
        self.applyDiagnosis(
          .init(
            text: parsed.cleanText,
            snapshot: snapshotText,
            actions: parsed.actions,
            backgroundFindings: findings,
            bootedSimulators: booted,
            leftovers: leftovers))
      } catch {
        self.errorMessage = error.localizedDescription
      }
      self.isDiagnosing = false
    }
  }

  /// Executes a single user-confirmed HITL action strictly through BlitzClean's safe executors.
  func execute(
    _ action: AIAdvisorAction,
    expectedGeneration: Int,
    memory: MemoryRescueModel,
    processes: DevProcessModel,
    monitor: SystemMonitor
  ) {
    if let staleReason = staleExecutionReason(for: expectedGeneration) {
      outcomes[action.id] = .init(succeeded: false, message: staleReason)
      return
    }
    guard !executingActionIDs.contains(action.id) else { return }
    executingActionIDs.insert(action.id)

    Task {
      let activeLanguage = AppLocalization.shared.language
      let before = ResourceReading.now()
      let outcome: ActionOutcome
      switch action.kind {
      case .quitApp:
        if let app = memory.candidates.first(where: {
          $0.app.name.caseInsensitiveCompare(action.target) == .orderedSame
            && $0.app.isTerminationEligible
        })?.app {
          if memory.isActing(on: app) {
            outcome = .init(
              succeeded: false,
              message: L10n.format("%@ is already closing.", app.name, language: activeLanguage))
          } else {
            let running = NSRunningApplication(processIdentifier: app.processID)
            await memory.quit(app)
            let terminated = running?.isTerminated ?? true
            if terminated {
              let after = await ResourceReading.settled()
              outcome = .init(
                succeeded: true,
                message: L10n.format("Quit %@.", app.name, language: activeLanguage) + " "
                  + MeasuredResult.memory(
                    .init(before: before, after: after), language: activeLanguage))
            } else {
              let reason =
                memory.quitMessages[app.id]
                ?? L10n.format(
                  "%@ stayed open (check for unsaved changes).", app.name,
                  language: activeLanguage)
              outcome = .init(succeeded: false, message: reason)
            }
          }
        } else {
          outcome = .init(
            succeeded: false,
            message: L10n.format(
              "%@ is not eligible to quit or is no longer running.", action.target,
              language: activeLanguage))
        }

      case .smartRestart:
        if let app = memory.candidates.first(where: {
          $0.app.name.caseInsensitiveCompare(action.target) == .orderedSame
            && $0.app.isTerminationEligible
        })?.app {
          let res = await SmartRestart.restart(app: app, language: activeLanguage)
          outcome = .init(succeeded: res.succeeded, message: res.message)
        } else {
          outcome = .init(
            succeeded: false,
            message: L10n.format(
              "%@ is not eligible to restart or is no longer running.", action.target,
              language: activeLanguage))
        }

      case .stopLeftover:
        if let pid = action.pid,
          let diagnosed = validatedLeftover(pid: pid, liveLeftovers: processes.leftovers)
        {
          processes.quitLeftovers(.init(targets: [diagnosed], force: false))
          for _ in 0..<40 where processes.stoppingLeftovers.contains(pid) {
            try? await Task.sleep(for: .milliseconds(250))
          }
          let stillAlive = LeftoverProcessStopper.isCurrent(
            .init(process: diagnosed, force: false))
          if stillAlive {
            let reason =
              processes.leftoverMessage
              ?? L10n.format(
                "%@ (PID %d) is still running.", diagnosed.title, pid, language: activeLanguage)
            outcome = .init(succeeded: false, message: reason)
          } else {
            let after = await ResourceReading.settled()
            let measured = MeasuredResult.memory(
              .init(before: before, after: after), language: activeLanguage)
            outcome = .init(
              succeeded: true,
              message: L10n.format(
                "Stopped %@ (PID %d).", diagnosed.title, pid, language: activeLanguage)
                + " \(measured)")
          }
        } else {
          outcome = .init(
            succeeded: false,
            message: L10n.format(
              "Leftover process %@ changed identity or is no longer in the live leftover list.",
              action.target, language: activeLanguage)
          )
        }

      case .stopThread:
        if let thread = processes.threads.first(where: { $0.id == action.target }) {
          processes.stopThread(thread, force: false)
          for _ in 0..<40 where processes.stoppingThreads.contains(thread.id) {
            try? await Task.sleep(for: .milliseconds(250))
          }
          let stillRunning = thread.processIDs.contains { pid in
            kill(pid, 0) == 0 || errno == EPERM
          }
          if stillRunning {
            let reason =
              processes.threadMessage
              ?? L10n.format(
                "AI session %@ did not finish stopping.", thread.displayName,
                language: activeLanguage)
            outcome = .init(succeeded: false, message: reason)
          } else {
            let after = await ResourceReading.settled()
            outcome = .init(
              succeeded: true,
              message: L10n.format(
                "Stopped AI session %@.", thread.displayName, language: activeLanguage) + " "
                + MeasuredResult.memory(
                  .init(before: before, after: after), language: activeLanguage))
          }
        } else {
          outcome = .init(
            succeeded: false,
            message: L10n.format(
              "AI session %@ is no longer running.", action.target, language: activeLanguage))
        }

      case .stopVM:
        let vmName = action.target
        let result = await Task.detached(priority: .userInitiated) {
          BackgroundLoadActions.stopMultipassVMResult(vmName, language: activeLanguage)
        }.value
        let after = await ResourceReading.settled()
        outcome = .init(
          succeeded: result.succeeded,
          message: result.succeeded
            ? "\(result.message) \(MeasuredResult.memory(.init(before: before, after: after), language: activeLanguage))"
            : result.message)

      case .shutdownSimulators:
        let devicesToShutDown = bootedSimulators
        guard !devicesToShutDown.isEmpty else {
          outcome = .init(
            succeeded: false,
            message: L10n.tr(
              "No booted iOS Simulators were recorded.", language: activeLanguage))
          break
        }
        let simResult = await Task.detached(priority: .userInitiated) {
          let service = SimulatorDeviceService()
          var stopped: [String] = []
          var errors: [String] = []
          for device in devicesToShutDown {
            do {
              _ = try service.execute(.init(device: device, action: .shutdown))
              stopped.append(device.name)
            } catch {
              errors.append("\(device.name): \(error.localizedDescription)")
            }
          }
          return (stopped, errors)
        }.value
        let after = await ResourceReading.settled()
        if simResult.1.isEmpty {
          outcome = .init(
            succeeded: true,
            message: L10n.format(
              "Shut down %@.", simResult.0.joined(separator: ", "), language: activeLanguage)
              + " "
              + MeasuredResult.memory(
                .init(before: before, after: after), language: activeLanguage))
        } else {
          outcome = .init(
            succeeded: false,
            message: simResult.1.joined(separator: " · "))
        }

      case .excludeSpotlightCaches:
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let dirs = BackgroundLoadRules.unexcludedSpotlightCaches(home: home)
        let result = BackgroundLoadActions.excludeSpotlightCachesResult(
          dirs, home: home, language: activeLanguage)
        outcome = .init(succeeded: result.succeeded, message: result.message)

      case .turnOffLaunchAgent:
        if let finding = backgroundFindings.first(where: {
          if case .turnOff(let svc) = $0.action {
            return svc.label == action.target || svc.command == action.target
          }
          return false
        }), case .turnOff(let service) = finding.action {
          let result = await Task.detached(priority: .userInitiated) {
            BackgroundLoadActions.turnOffResult(service, language: activeLanguage)
          }.value
          outcome = .init(succeeded: result.succeeded, message: result.message)
        } else {
          outcome = .init(
            succeeded: false,
            message: L10n.format(
              "LaunchAgent %@ was not found in the current background scan.", action.target,
              language: activeLanguage))
        }
      }

      self.finishExecution(
        actionID: action.id, expectedGeneration: expectedGeneration, outcome: outcome)
      monitor.refresh()
      memory.refresh()
      processes.refresh()
    }
  }
}
