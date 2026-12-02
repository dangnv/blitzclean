import AppKit
import Darwin
import Foundation

/// Restarts long-running GUI/Electron/Chromium apps cleanly to reclaim leaked memory.
/// For Google Chrome, positively identifies the user's primary default-profile browser
/// process from real argv (never touching headless/Playwright/custom-profile instances),
/// unlinks stale `Singleton*` symlinks only when their owning PID has exited, and
/// relaunches with `open -n -a` so macOS does not focus an automation instance instead.
enum SmartRestart {
  struct Outcome: Equatable, Sendable {
    let succeeded: Bool
    let message: String
  }

  enum ChromeMatch: Equatable, Sendable {
    case unique(Int32)
    case none
    case ambiguous([Int32])
  }

  struct LockCleanupResult: Equatable, Sendable {
    let removed: [String]
    let skippedNonSymlinks: [String]
    let failed: [String]
    let skippedAlivePID: Bool
  }

  static let chromeBundleID = "com.google.Chrome"

  static func defaultChromeProfileDir(home: String = NSHomeDirectory()) -> String {
    home + "/Library/Application Support/Google/Chrome"
  }

  /// Evaluates real argv tokens to positively identify a primary default-profile Google Chrome
  /// browser process (rejecting helper processes, automation/remote-debugging flags, and non-default profiles).
  static func isPrimaryUserChrome(
    argv: [String],
    bundlePath: String = "/Applications/Google Chrome.app",
    defaultProfileDir: String = defaultChromeProfileDir()
  ) -> Bool {
    guard let executable = argv.first,
      executable == bundlePath + "/Contents/MacOS/Google Chrome"
    else { return false }

    var index = 1
    while index < argv.count {
      let arg = argv[index]
      if arg == "--enable-automation"
        || arg == "--headless"
        || arg.hasPrefix("--headless=")
        || arg.hasPrefix("--type=")
        || arg == "--remote-debugging-pipe"
        || arg == "--remote-debugging-port"
        || arg.hasPrefix("--remote-debugging-port=")
        || arg == "--remote-allow-origins"
        || arg.hasPrefix("--remote-allow-origins=")
        || arg == "--test-type"
        || arg.hasPrefix("--test-type=")
        || arg == "--no-first-run"
        || arg == "--use-mock-keychain"
      {
        return false
      }
      if arg == "--user-data-dir" {
        guard index + 1 < argv.count else { return false }
        let dir = URL(fileURLWithPath: argv[index + 1]).standardizedFileURL.path
        let expected = URL(fileURLWithPath: defaultProfileDir).standardizedFileURL.path
        if dir != expected { return false }
        index += 2
        continue
      }
      if arg.hasPrefix("--user-data-dir=") {
        let raw = String(arg.dropFirst("--user-data-dir=".count))
        let dir = URL(fileURLWithPath: raw).standardizedFileURL.path
        let expected = URL(fileURLWithPath: defaultProfileDir).standardizedFileURL.path
        if dir != expected { return false }
      }
      index += 1
    }
    return true
  }

  /// Parses the trailing PID from a Chrome `SingletonLock` symlink target such as
  /// `Dangs-MacBook-Pro-M1.local-1183`.
  static func singletonLockPID(fromTarget target: String) -> Int32? {
    guard let dash = target.lastIndex(of: "-") else { return nil }
    let tail = target[target.index(after: dash)...]
    guard !tail.isEmpty, let pid = Int32(tail), pid > 0 else { return nil }
    return pid
  }

  /// Checks with `lstat` (without following symlinks) that `path` is a symbolic link.
  static func isSymbolicLink(atPath path: String) -> Bool {
    var st = stat()
    guard lstat(path, &st) == 0 else { return false }
    return (st.st_mode & S_IFMT) == S_IFLNK
  }

  /// Removes Chrome's `SingletonLock`, `SingletonCookie`, and `SingletonSocket` symlinks
  /// only when `SingletonLock` is a symlink whose recorded PID is dead, and only unlinks
  /// entries verified to be symlinks via `lstat` + POSIX `unlink` (never regular files/dirs).
  static func clearStaleChromeSingletonLocks(
    profileDir: String,
    isPIDAlive: (Int32) -> Bool = { pid in kill(pid, 0) == 0 || errno == EPERM },
    unlinkEntry: (String) -> Int32 = { Darwin.unlink($0) }
  ) -> LockCleanupResult {
    let lockPath = profileDir + "/SingletonLock"
    guard isSymbolicLink(atPath: lockPath),
      let target = try? FileManager.default.destinationOfSymbolicLink(atPath: lockPath),
      let pid = singletonLockPID(fromTarget: target)
    else {
      return LockCleanupResult(
        removed: [], skippedNonSymlinks: [], failed: [], skippedAlivePID: false)
    }
    guard !isPIDAlive(pid) else {
      return LockCleanupResult(
        removed: [], skippedNonSymlinks: [], failed: [], skippedAlivePID: true)
    }

    var removed: [String] = []
    var skippedNonSymlinks: [String] = []
    var failed: [String] = []
    for name in ["SingletonLock", "SingletonCookie", "SingletonSocket"] {
      let path = profileDir + "/" + name
      var st = stat()
      guard lstat(path, &st) == 0 else { continue }
      guard (st.st_mode & S_IFMT) == S_IFLNK else {
        skippedNonSymlinks.append(name)
        continue
      }
      if unlinkEntry(path) == 0 {
        removed.append(name)
      } else {
        failed.append(name)
      }
    }
    return LockCleanupResult(
      removed: removed, skippedNonSymlinks: skippedNonSymlinks, failed: failed,
      skippedAlivePID: false)
  }

  /// Finds the unique primary user Google Chrome main process using native process argv.
  static func matchUserChrome(
    bundlePath: String = "/Applications/Google Chrome.app",
    defaultProfileDir: String = defaultChromeProfileDir(),
    candidates: [(pid: Int32, argv: [String])]
  ) -> ChromeMatch {
    let matched = candidates.compactMap { candidate -> Int32? in
      isPrimaryUserChrome(
        argv: candidate.argv, bundlePath: bundlePath, defaultProfileDir: defaultProfileDir)
        ? candidate.pid : nil
    }
    switch matched.count {
    case 0: return .none
    case 1: return .unique(matched[0])
    default: return .ambiguous(matched)
    }
  }

  private static func liveUserChromeMatch(
    bundlePath: String, defaultProfileDir: String
  ) -> ChromeMatch {
    let pids = NSWorkspace.shared.runningApplications
      .filter { $0.bundleIdentifier == chromeBundleID }
      .map(\.processIdentifier)
    let candidates = pids.map { (pid: $0, argv: ProcessArguments.read($0)) }
    return matchUserChrome(
      bundlePath: bundlePath, defaultProfileDir: defaultProfileDir, candidates: candidates)
  }

  enum Event: Equatable, Sendable {
    case chromeNotFound
    case chromeAmbiguous(Int)
    case chromeIdentityChanged
    case chromeQuitTimedOut
    case chromeLockCleanupFailed([String])
    case chromeRelaunchFailed
    case chromeRestarted(before: ResourceReading, after: ResourceReading)
    case appIdentityChanged(String)
    case appQuitRequestFailed(String)
    case appQuitTimedOut(String)
    case appRelaunchFailed(String)
    case appRestarted(name: String, before: ResourceReading, after: ResourceReading)
  }

  static func formatMessage(_ event: Event, language: AppLanguage = .en) -> String {
    switch event {
    case .chromeNotFound:
      L10n.tr(
        "No default-profile Google Chrome process was found (automation/custom profiles untouched).",
        language: language)
    case .chromeAmbiguous(let count):
      L10n.format(
        "Multiple Google Chrome instances (%d) are running; restart Chrome manually.", count,
        language: language)
    case .chromeIdentityChanged:
      L10n.tr(
        "Google Chrome process identity changed before restart. Try again.", language: language)
    case .chromeQuitTimedOut:
      L10n.tr(
        "Google Chrome did not finish quitting within 10s (check for open save dialogs).",
        language: language)
    case .chromeLockCleanupFailed(let failed):
      L10n.format(
        "Closed Google Chrome, but could not remove stale lock(s): %@.",
        failed.joined(separator: ", "), language: language)
    case .chromeRelaunchFailed:
      L10n.tr(
        "Closed Google Chrome, but could not relaunch it. Open it from Applications.",
        language: language)
    case .chromeRestarted(let before, let after):
      L10n.tr(
        "Restarted Google Chrome safely (automation instances untouched).", language: language)
        + " " + MeasuredResult.memory(.init(before: before, after: after), language: language)
    case .appIdentityChanged(let name):
      L10n.format(
        "%@ process identity changed before restart. Refresh and try again.", name,
        language: language)
    case .appQuitRequestFailed(let name):
      L10n.format("Could not ask %@ to quit.", name, language: language)
    case .appQuitTimedOut(let name):
      L10n.format(
        "%@ did not finish quitting within 10s (it may have unsaved work).", name,
        language: language)
    case .appRelaunchFailed(let name):
      L10n.format(
        "Closed %@, but could not relaunch it. Open it from Applications.", name, language: language
      )
    case .appRestarted(let name, let before, let after):
      L10n.format("Restarted %@.", name, language: language) + " "
        + MeasuredResult.memory(.init(before: before, after: after), language: language)
    }
  }

  static func restart(app: MemoryApp, language: AppLanguage = L10n.currentLanguage) async -> Outcome
  {
    let before = ResourceReading.now()
    if app.bundleIdentifier == chromeBundleID || app.name == "Google Chrome" {
      return await restartUserChrome(app: app, before: before, language: language)
    }
    return await restartStandardApp(app: app, before: before, language: language)
  }

  private static func restartUserChrome(
    app: MemoryApp, before: ResourceReading, language: AppLanguage
  ) async -> Outcome {
    let bundlePath = app.bundleURL.path
    let profileDir = defaultChromeProfileDir()
    let match = await MainActor.run {
      liveUserChromeMatch(bundlePath: bundlePath, defaultProfileDir: profileDir)
    }
    let pid: Int32
    switch match {
    case .unique(let found):
      pid = found
    case .none:
      return Outcome(succeeded: false, message: formatMessage(.chromeNotFound, language: language))
    case .ambiguous(let pids):
      return Outcome(
        succeeded: false, message: formatMessage(.chromeAmbiguous(pids.count), language: language))
    }

    let runningChrome = await MainActor.run { NSRunningApplication(processIdentifier: pid) }
    let nativeIdentity = DevProcessIdentity.read(pid)
    let liveArgv = await Task.detached(priority: .userInitiated) {
      ProcessArguments.read(pid)
    }.value
    guard let runningChrome,
      matchesReviewedApp(app, current: descriptor(runningChrome)),
      let nativeIdentity,
      runningChrome.bundleIdentifier == chromeBundleID,
      runningChrome.bundleURL == app.bundleURL,
      isPrimaryUserChrome(argv: liveArgv, bundlePath: bundlePath, defaultProfileDir: profileDir)
    else {
      return Outcome(
        succeeded: false, message: formatMessage(.chromeIdentityChanged, language: language))
    }

    guard ProcessSignal.send(.init(expected: nativeIdentity, signal: SIGTERM)).wasSent else {
      return Outcome(
        succeeded: false, message: formatMessage(.chromeIdentityChanged, language: language))
    }
    for _ in 0..<40 {
      let terminated = await MainActor.run { runningChrome.isTerminated }
      if terminated { break }
      try? await Task.sleep(for: .milliseconds(250))
    }
    let didTerminate = await MainActor.run { runningChrome.isTerminated }
    if !didTerminate {
      return Outcome(
        succeeded: false, message: formatMessage(.chromeQuitTimedOut, language: language))
    }

    let lockCleanup = clearStaleChromeSingletonLocks(profileDir: profileDir)
    if !lockCleanup.failed.isEmpty {
      return Outcome(
        succeeded: false,
        message: formatMessage(.chromeLockCleanupFailed(lockCleanup.failed), language: language))
    }

    let launched = await Task.detached(priority: .userInitiated) {
      CommandRunner.run(
        .init(
          executable: "/usr/bin/open", arguments: ["-n", "-a", bundlePath], timeout: 10,
          maximumBytes: 16_384, input: nil, environment: .inherited)
      ).status == 0
    }.value

    guard launched else {
      return Outcome(
        succeeded: false, message: formatMessage(.chromeRelaunchFailed, language: language))
    }
    let after = await ResourceReading.settled()
    return Outcome(
      succeeded: true,
      message: formatMessage(.chromeRestarted(before: before, after: after), language: language))
  }

  private static func restartStandardApp(
    app: MemoryApp, before: ResourceReading, language: AppLanguage
  ) async -> Outcome {
    let pid = app.processID
    let runningApp = await MainActor.run { NSRunningApplication(processIdentifier: pid) }
    guard let runningApp,
      matchesReviewedApp(app, current: descriptor(runningApp))
    else {
      return Outcome(
        succeeded: false,
        message: formatMessage(.appIdentityChanged(app.name), language: language))
    }
    let sent = await MainActor.run {
      matchesReviewedApp(app, current: descriptor(runningApp)) && runningApp.terminate()
    }
    guard sent else {
      return Outcome(
        succeeded: false,
        message: formatMessage(.appQuitRequestFailed(app.name), language: language))
    }
    for _ in 0..<40 {
      let terminated = await MainActor.run { runningApp.isTerminated }
      if terminated { break }
      try? await Task.sleep(for: .milliseconds(250))
    }
    let didTerminate = await MainActor.run { runningApp.isTerminated }
    if !didTerminate {
      return Outcome(
        succeeded: false, message: formatMessage(.appQuitTimedOut(app.name), language: language))
    }

    let bundlePath = app.bundleURL.path
    let launched = await Task.detached(priority: .userInitiated) {
      CommandRunner.run(
        .init(
          executable: "/usr/bin/open", arguments: ["-a", bundlePath], timeout: 10,
          maximumBytes: 16_384, input: nil, environment: .inherited)
      ).status == 0
    }.value

    guard launched else {
      return Outcome(
        succeeded: false,
        message: formatMessage(.appRelaunchFailed(app.name), language: language))
    }
    let after = await ResourceReading.settled()
    return Outcome(
      succeeded: true,
      message: formatMessage(
        .appRestarted(name: app.name, before: before, after: after), language: language))
  }

  static func matchesReviewedApp(_ expected: MemoryApp, current: MemoryAppDescriptor?) -> Bool {
    guard let current, let launched = current.launchDate,
      expected.launchDate == launched,
      current.processID == expected.processID,
      current.bundleIdentifier == expected.bundleIdentifier,
      current.bundleURL == expected.bundleURL,
      expected.isTerminationEligible
    else { return false }
    return true
  }

  private static func descriptor(_ app: NSRunningApplication) -> MemoryAppDescriptor? {
    guard !app.isTerminated, let bundleURL = app.bundleURL else { return nil }
    return .init(
      processID: app.processIdentifier, name: app.localizedName ?? "",
      bundleIdentifier: app.bundleIdentifier,
      bundleURL: bundleURL, protectionReason: nil, isActive: app.isActive,
      launchDate: app.launchDate)
  }
}
