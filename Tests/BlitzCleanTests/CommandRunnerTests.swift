import Darwin
import Foundation
import Testing

@testable import BlitzClean

struct CommandRunnerTests {
  @Test
  func returnsOutputAndStatus() {
    let output = run(
      .init(executable: "/bin/sh", arguments: ["-c", "echo hi; echo oops >&2; exit 3"]))
    #expect(output.ending == .exited(3))
    #expect(output.status == 3)
    #expect(output.text == "hi\n")
    #expect(output.errors == "oops\n")
  }

  @Test
  func stopsCommandsAndTheirChildrenAtTheDeadline() {
    let started = Date.now
    let script = TestProcesses.guardLine + "\nsleep 30 & sleep 30; wait"
    let output = run(.init(executable: "/bin/sh", arguments: ["-c", script], timeout: 0.5))
    #expect(output.ending == .timedOut)
    #expect(output.status == -1)
    #expect(Date.now.timeIntervalSince(started) < 5)
  }

  @Test
  func stopsCommandsThatExceedTheOutputLimit() {
    let yes = TestProcesses.guarded(.init(executable: "/usr/bin/yes", arguments: []))
    let output = run(
      .init(executable: yes.executable, arguments: yes.arguments, maximumBytes: 100_000))
    #expect(output.ending == .outputLimit)
    #expect(output.data.count <= 100_000)
  }

  @Test
  func streamsLargeInputWithoutDeadlock() {
    let input = Data(repeating: UInt8(ascii: "a"), count: 4 * 1_024 * 1_024)
    let output = run(.init(executable: "/bin/cat", arguments: [], input: input))
    #expect(output.ending == .exited(0))
    #expect(output.data == input)
  }

  @Test
  func appliesEnvironmentChanges() {
    let output = run(
      .init(
        executable: "/bin/sh", arguments: ["-c", "echo \"$GIT_TERMINAL_PROMPT-${HOME:-none}\""],
        environment: .init(set: ["GIT_TERMINAL_PROMPT": "0"], removed: ["HOME"])))
    #expect(output.text == "0-none\n")
  }

  @Test
  func reportsMissingExecutables() {
    let output = run(.init(executable: "/nonexistent/tool", arguments: []))
    #expect(output.ending == .notStarted)
    #expect(output.status == -1)
  }

  @Test
  func measuresFoldersEvenWithUnreadableEntries() throws {
    let root = FileManager.default.temporaryDirectory
      .appendingPathComponent("disk-usage-\(UUID().uuidString)")
    try FileManager.default.createDirectory(
      at: root.appendingPathComponent("locked"), withIntermediateDirectories: true)
    defer {
      try? FileManager.default.setAttributes(
        [.posixPermissions: 0o755], ofItemAtPath: root.appendingPathComponent("locked").path)
      try? FileManager.default.removeItem(at: root)
    }
    try Data(repeating: 1, count: 256 * 1_024).write(to: root.appendingPathComponent("data.bin"))
    try FileManager.default.setAttributes(
      [.posixPermissions: 0], ofItemAtPath: root.appendingPathComponent("locked").path)
    let bytes = try #require(DiskUsage.allocatedBytes(.init(path: root.path, timeout: 10)))
    #expect(bytes >= 256 * 1_024)
  }

  @Test(arguments: ["/bin/sleep 2 & exit 0", "/bin/sleep 2 >/dev/null & exit 0"])
  func deadlineIncludesPipesHeldByOrphanedChildren(_ script: String) {
    let started = Date.now
    let output = run(.init(executable: "/bin/sh", arguments: ["-c", script], timeout: 0.1))
    #expect(output.ending == .timedOut)
    #expect(Date.now.timeIntervalSince(started) < 1.5)
  }

  @Test(arguments: [true, false])
  func killsTermIgnoringChildrenEvenAfterTheirParentExits(_ holdsPipes: Bool) throws {
    let redirection = holdsPipes ? "" : " >/dev/null 2>&1"
    let script =
      TestProcesses.guardLine + "\n(trap '' TERM; echo ready >&2; sleep 4)" + redirection
      + " & echo $!; sleep 30"
    let started = Date.now
    let output = run(.init(executable: "/bin/sh", arguments: ["-c", script], timeout: 0.3))
    let pid = try #require(Int32(output.text.trimmingCharacters(in: .whitespacesAndNewlines)))
    let child = TestProcesses.adopt(pid)
    defer { child.stop() }
    if holdsPipes { #expect(output.errors.contains("ready")) }
    #expect(output.ending == .timedOut)
    #expect(Date.now.timeIntervalSince(started) < 3)
    #expect(!child.isRunning)
  }

  @Test @MainActor
  func observesFastExitsWhileTheCallingActorIsBusy() {
    for _ in 0..<20 {
      let started = Date.now
      let output = run(.init(executable: "/bin/echo", arguments: ["done"], timeout: 1))
      #expect(output.ending == .exited(0))
      #expect(output.text == "done\n")
      #expect(Date.now.timeIntervalSince(started) < 1)
    }
  }

  @Test
  func commandThatClosesItsPipesStillHasADeadline() {
    let started = Date.now
    let output = run(
      .init(
        executable: "/bin/sh", arguments: ["-c", "exec >/dev/null 2>&1; sleep 10"], timeout: 0.1))
    #expect(output.ending == .timedOut)
    #expect(Date.now.timeIntervalSince(started) < 3)
  }

  @Test
  func waitingForACommandDoesNotBusySpin() {
    func cpuSeconds() -> Double {
      var usage = rusage()
      getrusage(RUSAGE_SELF, &usage)
      return Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec)
        + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1_000_000
    }
    let before = cpuSeconds()
    let output = run(.init(executable: "/bin/sleep", arguments: ["2"], timeout: 4))
    let cpu = cpuSeconds() - before
    #expect(output.ending == .exited(0))
    #expect(cpu < 0.5, "Waiting used \(cpu) CPU seconds for a two-second sleep")
  }

  private struct Spec {
    let executable: String
    let arguments: [String]
    var timeout: TimeInterval = 10
    var maximumBytes = 16 * 1_024 * 1_024
    var input: Data? = nil
    var environment: CommandRunner.Environment = .inherited
  }

  private func run(_ spec: Spec) -> CommandRunner.Output {
    CommandRunner.run(
      .init(
        executable: spec.executable, arguments: spec.arguments, timeout: spec.timeout,
        maximumBytes: spec.maximumBytes, input: spec.input, environment: spec.environment))
  }
}
