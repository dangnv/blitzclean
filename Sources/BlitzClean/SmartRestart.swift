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

  static func restart(app: MemoryApp) async -> Outcome {
    let before = ResourceReading.now()
    if app.bundleIdentifier == chromeBundleID || app.name == "Google Chrome" {
      return await restartUserChrome(app: app, before: before)
    }
    return await restartStandardApp(app: app, before: before)
  }

  private static func restartUserChrome(app: MemoryApp, before: ResourceReading) async -> Outcome {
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
      return Outcome(
        succeeded: false,
        message:
          "No default-profile Google Chrome process was found (automation/custom profiles untouched)."
      )
    case .ambiguous(let pids):
      return Outcome(
        succeeded: false,
        message:
          "Multiple Google Chrome instances (\(pids.count)) are running; restart Chrome manually.")
    }

    let runningChrome = await MainActor.run { NSRunningApplication(processIdentifier: pid) }
    let liveArgv = await Task.detached(priority: .userInitiated) {
      ProcessArguments.read(pid)
    }.value
    guard let runningChrome,
      runningChrome.bundleIdentifier == chromeBundleID,
      runningChrome.bundleURL == app.bundleURL,
      isPrimaryUserChrome(argv: liveArgv, bundlePath: bundlePath, defaultProfileDir: profileDir)
    else {
      return Outcome(
        succeeded: false,
        message: "Google Chrome process identity changed before restart. Try again.")
    }

    _ = kill(pid, SIGTERM)
    for _ in 0..<40 {
      let terminated = await MainActor.run { runningChrome.isTerminated }
      if terminated { break }
      try? await Task.sleep(for: .milliseconds(250))
    }
    let didTerminate = await MainActor.run { runningChrome.isTerminated }
    if !didTerminate {
      return Outcome(
        succeeded: false,
        message:
          "Google Chrome did not finish quitting within 10s (check for open save dialogs).")
    }

    let lockCleanup = clearStaleChromeSingletonLocks(profileDir: profileDir)
    if !lockCleanup.failed.isEmpty {
      return Outcome(
        succeeded: false,
        message:
          "Closed Google Chrome, but could not remove stale lock(s): \(lockCleanup.failed.joined(separator: ", "))."
      )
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
        succeeded: false,
        message: "Closed Google Chrome, but could not relaunch it. Open it from Applications.")
    }
    let after = await ResourceReading.settled()
    return Outcome(
      succeeded: true,
      message: "Restarted Google Chrome safely (automation instances untouched). "
        + MeasuredResult.memory(.init(before: before, after: after)))
  }

  private static func restartStandardApp(app: MemoryApp, before: ResourceReading) async -> Outcome {
    let pid = app.processID
    let runningApp = await MainActor.run { NSRunningApplication(processIdentifier: pid) }
    guard let runningApp,
      runningApp.bundleURL == app.bundleURL,
      runningApp.bundleIdentifier == app.bundleIdentifier,
      runningApp.launchDate == app.launchDate
    else {
      return Outcome(
        succeeded: false,
        message: "\(app.name) process identity changed before restart. Refresh and try again.")
    }
    let sent = await MainActor.run { runningApp.terminate() }
    guard sent else {
      return Outcome(
        succeeded: false, message: "Could not ask \(app.name) to quit.")
    }
    for _ in 0..<40 {
      let terminated = await MainActor.run { runningApp.isTerminated }
      if terminated { break }
      try? await Task.sleep(for: .milliseconds(250))
    }
    let didTerminate = await MainActor.run { runningApp.isTerminated }
    if !didTerminate {
      return Outcome(
        succeeded: false,
        message: "\(app.name) did not finish quitting within 10s (it may have unsaved work).")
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
        message: "Closed \(app.name), but could not relaunch it. Open it from Applications.")
    }
    let after = await ResourceReading.settled()
    return Outcome(
      succeeded: true,
      message: "Restarted \(app.name). "
        + MeasuredResult.memory(.init(before: before, after: after)))
  }
}
