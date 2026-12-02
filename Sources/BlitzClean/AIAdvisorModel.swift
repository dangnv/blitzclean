import AppKit
import Foundation

@MainActor
final class AIAdvisorModel: ObservableObject {
  struct ActionOutcome: Equatable {
    let succeeded: Bool
    let message: String
  }

  @Published var config: AIAdvisorConfig = .load()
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
  func staleExecutionReason(for expectedGeneration: Int) -> String? {
    if isDiagnosing {
      return "A new diagnosis is running. Wait for it to finish before executing actions."
    }
    if expectedGeneration != diagnosisGeneration {
      return "This proposal is from an older diagnosis. Review the latest diagnosis first."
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

  func updateProvider(_ provider: AIAdvisorProvider) {
    config.switchProvider(to: provider)
  }

  func saveConfig() {
    config.save()
  }

  func diagnose(
    prompt: String? = nil,
    monitor: SystemMonitor,
    memory: MemoryRescueModel,
    processes: DevProcessModel
  ) {
    guard !isDiagnosing else { return }
    guard executingActionIDs.isEmpty else {
      errorMessage = "Wait for running actions to finish before starting a new diagnosis."
      return
    }
    let trimmed = (prompt ?? question).trimmingCharacters(in: .whitespacesAndNewlines)
    let activePrompt = trimmed.isEmpty ? Self.quickPrompts[0] : trimmed
    question = activePrompt
    config.save()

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

    Task {
      let (findings, booted) = await Task.detached(priority: .userInitiated) {
        let bg = BackgroundLoadScanner.scan(
          .init(
            resources: resources,
            home: FileManager.default.homeDirectoryForCurrentUser.path,
            reports: "/Library/Logs/DiagnosticReports"))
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
          config: currentConfig, snapshot: snapshotText, question: activePrompt)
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
      let before = ResourceReading.now()
      let outcome: ActionOutcome
      switch action.kind {
      case .quitApp:
        if let app = memory.candidates.first(where: {
          $0.app.name.caseInsensitiveCompare(action.target) == .orderedSame
            && $0.app.isTerminationEligible
        })?.app {
          if memory.isActing(on: app) {
            outcome = .init(succeeded: false, message: "\(app.name) is already closing.")
          } else {
            let running = NSRunningApplication(processIdentifier: app.processID)
            await memory.quit(app)
            let terminated = running?.isTerminated ?? true
            if terminated {
              let after = await ResourceReading.settled()
              outcome = .init(
                succeeded: true,
                message: "Quit \(app.name). "
                  + MeasuredResult.memory(.init(before: before, after: after)))
            } else {
              let reason =
                memory.quitMessages[app.id]
                ?? "\(app.name) stayed open (check for unsaved changes)."
              outcome = .init(succeeded: false, message: reason)
            }
          }
        } else {
          outcome = .init(
            succeeded: false,
            message: "\(action.target) is not eligible to quit or is no longer running.")
        }

      case .smartRestart:
        if let app = memory.candidates.first(where: {
          $0.app.name.caseInsensitiveCompare(action.target) == .orderedSame
            && $0.app.isTerminationEligible
        })?.app {
          let res = await SmartRestart.restart(app: app)
          outcome = .init(succeeded: res.succeeded, message: res.message)
        } else {
          outcome = .init(
            succeeded: false,
            message: "\(action.target) is not eligible to restart or is no longer running.")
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
              ?? "\(diagnosed.title) (PID \(pid)) is still running."
            outcome = .init(succeeded: false, message: reason)
          } else {
            let after = await ResourceReading.settled()
            let measured = MeasuredResult.memory(.init(before: before, after: after))
            outcome = .init(
              succeeded: true,
              message: "Stopped \(diagnosed.title) (PID \(pid)). \(measured)")
          }
        } else {
          outcome = .init(
            succeeded: false,
            message:
              "Leftover process \(action.target) changed identity or is no longer in the live leftover list."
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
              ?? "AI session \(thread.displayName) did not finish stopping."
            outcome = .init(succeeded: false, message: reason)
          } else {
            let after = await ResourceReading.settled()
            outcome = .init(
              succeeded: true,
              message: "Stopped AI session \(thread.displayName). "
                + MeasuredResult.memory(.init(before: before, after: after)))
          }
        } else {
          outcome = .init(
            succeeded: false,
            message: "AI session \(action.target) is no longer running.")
        }

      case .stopVM:
        let vmName = action.target
        let msg = await Task.detached(priority: .userInitiated) {
          BackgroundLoadActions.stopMultipassVM(vmName)
        }.value
        let after = await ResourceReading.settled()
        let ok = msg.hasPrefix("Stopped ")
        outcome = .init(
          succeeded: ok,
          message: ok
            ? "\(msg) \(MeasuredResult.memory(.init(before: before, after: after)))" : msg)

      case .shutdownSimulators:
        let devicesToShutDown = bootedSimulators
        guard !devicesToShutDown.isEmpty else {
          outcome = .init(succeeded: false, message: "No booted iOS Simulators were recorded.")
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
            message: "Shut down \(simResult.0.joined(separator: ", ")). "
              + MeasuredResult.memory(.init(before: before, after: after)))
        } else {
          outcome = .init(
            succeeded: false,
            message: simResult.1.joined(separator: " · "))
        }

      case .excludeSpotlightCaches:
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let dirs = BackgroundLoadRules.unexcludedSpotlightCaches(home: home)
        let msg = BackgroundLoadActions.excludeSpotlightCaches(dirs, home: home)
        outcome = .init(succeeded: msg.hasPrefix("Excluded"), message: msg)

      case .turnOffLaunchAgent:
        if let finding = backgroundFindings.first(where: {
          if case .turnOff(let svc) = $0.action {
            return svc.label == action.target || svc.command == action.target
          }
          return false
        }), case .turnOff(let service) = finding.action {
          let msg = BackgroundLoadActions.turnOff(service)
          outcome = .init(succeeded: msg.hasPrefix("Turned off"), message: msg)
        } else {
          outcome = .init(
            succeeded: false,
            message: "LaunchAgent \(action.target) was not found in the current background scan.")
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
