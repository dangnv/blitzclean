import Darwin
import Foundation

/// Runs a short-lived command with a deadline, bounded output, and no inherited terminal.
/// On timeout or overflow, stops the verified command group and bounds the remaining pipe I/O.
enum CommandRunner {
  struct Environment: Sendable {
    let set: [String: String]
    let removed: [String]
    var clearInherited: Bool = false

    static let inherited = Self(set: [:], removed: [])
    static let noninteractive = Self(
      set: ["GIT_OPTIONAL_LOCKS": "0", "GIT_TERMINAL_PROMPT": "0"], removed: [])
  }

  struct Request: Sendable {
    let executable: String
    let arguments: [String]
    let timeout: TimeInterval
    let maximumBytes: Int
    let input: Data?
    let environment: Environment
    var currentDirectory: String? = nil
  }

  enum Ending: Equatable, Sendable {
    case exited(Int32)
    case signaled
    case timedOut
    case outputLimit
    case notStarted
  }

  struct Output: Sendable {
    let ending: Ending
    let data: Data
    let errors: String

    var status: Int32 {
      if case .exited(let status) = ending { return status }
      return -1
    }
    var text: String { String(decoding: data, as: UTF8.self) }
  }

  static func run(_ request: Request) -> Output {
    let process = Process()
    let output = Pipe()
    let errors = Pipe()
    let input = request.input == nil ? nil : Pipe()
    process.executableURL = URL(fileURLWithPath: request.executable)
    process.arguments = request.arguments
    if let dir = request.currentDirectory {
      process.currentDirectoryURL = URL(fileURLWithPath: dir)
    }
    process.standardInput = input ?? FileHandle.nullDevice
    process.standardOutput = output
    process.standardError = errors
    var environment = request.environment.clearInherited ? [:] : ProcessInfo.processInfo.environment
    environment.merge(request.environment.set) { $1 }
    for key in request.environment.removed { environment.removeValue(forKey: key) }
    process.environment = environment
    do { try process.run() } catch {
      return .init(ending: .notStarted, data: Data(), errors: error.localizedDescription)
    }
    let processID = process.processIdentifier
    // Foundation starts tasks in their own group on macOS. Only signal the group when verified,
    // so an inherited group can never include BlitzClean or unrelated callers.
    let group = getpgid(processID) == processID ? processID : nil
    // Foundation's exit observation needs a run loop. Pump it on a dedicated waiter instead
    // of relying on isRunning to change while the caller is polling pipes synchronously.
    let completion = CommandCompletion()
    BlockingThread.start {
      process.waitUntilExit()
      completion.finish()
    }
    let handles = [output.fileHandleForReading, errors.fileHandleForReading]
    let inputHandle = input?.fileHandleForWriting
    for handle in handles + (inputHandle.map { [$0] } ?? []) {
      let fd = handle.fileDescriptor
      _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK)
    }
    if let inputHandle { _ = fcntl(inputHandle.fileDescriptor, F_SETNOSIGPIPE, 1) }
    defer {
      for handle in handles { try? handle.close() }
      try? inputHandle?.close()
    }
    let deadline = ProcessInfo.processInfo.systemUptime + max(0, request.timeout)
    var reason: Ending?
    var stoppedAt: TimeInterval?
    var escalated = false
    var open = [true, true]
    var inputOpen = inputHandle != nil
    var inputOffset = 0
    var data = Data()
    var diagnostics = Data()
    var buffer = [UInt8](repeating: 0, count: 65_536)

    func stop(_ signal: Int32) {
      if let group {
        // Descendants retain the group after the leader exits, including inherited pipe writers.
        kill(-group, signal)
      } else if !completion.isFinished {
        stopTree(.init(root: processID, signal: signal))
      }
    }

    func groupIsAlive() -> Bool {
      guard let group else { return false }
      return kill(-group, 0) == 0 || errno == EPERM
    }

    while !completion.isFinished || open.contains(true) || inputOpen
      || (stoppedAt != nil && !escalated && groupIsAlive())
    {
      let now = ProcessInfo.processInfo.systemUptime
      if reason == nil, now >= deadline { reason = .timedOut }
      if reason != nil, stoppedAt == nil {
        stoppedAt = now
        stop(reason == .outputLimit ? SIGKILL : SIGTERM)
        escalated = reason == .outputLimit
      }
      if let stoppedAt {
        if !escalated, now - stoppedAt >= 1 {
          stop(SIGKILL)
          escalated = true
        }
        // A child can detach from the group and keep a pipe open. Bound I/O independently too.
        if now - stoppedAt >= 2 { break }
      }
      var polls = handles.enumerated().map { index, handle in
        pollfd(fd: open[index] ? handle.fileDescriptor : -1, events: Int16(POLLIN), revents: 0)
      }
      polls.append(
        pollfd(fd: inputOpen ? inputHandle!.fileDescriptor : -1, events: Int16(POLLOUT), revents: 0)
      )
      _ = poll(&polls, nfds_t(polls.count), 10)
      for index in 0..<2 where open[index] && polls[index].revents != 0 {
        let count = Darwin.read(handles[index].fileDescriptor, &buffer, buffer.count)
        if count > 0 {
          if index == 0 {
            if data.count + count > request.maximumBytes {
              if reason == nil { reason = .outputLimit }
            } else if reason == nil {
              data.append(contentsOf: buffer.prefix(count))
            }
          } else {
            diagnostics.append(
              contentsOf: buffer.prefix(min(count, max(0, 65_536 - diagnostics.count))))
          }
        } else if count == 0 || (errno != EAGAIN && errno != EINTR) {
          open[index] = false
        }
      }
      if inputOpen, let inputHandle, let bytes = request.input, polls[2].revents != 0 {
        let count = bytes.withUnsafeBytes { raw -> Int in
          guard let base = raw.baseAddress, inputOffset < raw.count else { return 0 }
          return Darwin.write(
            inputHandle.fileDescriptor, base + inputOffset, min(65_536, raw.count - inputOffset))
        }
        if count > 0 { inputOffset += count }
        if inputOffset == bytes.count || (count < 0 && errno != EAGAIN && errno != EINTR) {
          try? inputHandle.close()
          inputOpen = false
        }
      }
    }
    let ending: Ending =
      reason
      ?? (process.terminationReason == .exit ? .exited(process.terminationStatus) : .signaled)
    return .init(ending: ending, data: data, errors: String(decoding: diagnostics, as: UTF8.self))
  }

  private struct TreeStop {
    let root: Int32
    let signal: Int32
  }

  private static func stopTree(_ request: TreeStop) {
    let tree = LiveProcessTree.read()
    for processID in tree.descendants([request.root]).reversed() where processID > 1 {
      kill(processID, request.signal)
    }
    kill(request.root, request.signal)
  }
}

private final class CommandCompletion: @unchecked Sendable {
  private let lock = NSLock()
  private var finished = false
  var isFinished: Bool { lock.withLock { finished } }
  func finish() { lock.withLock { finished = true } }
}

/// Runs blocking pipe I/O and deadlines on a thread of their own. Queued on global dispatch queues
/// instead, they never started once concurrent callers had blocked every pool thread waiting on
/// their own commands, and those callers then waited forever.
enum BlockingThread {
  static func start(_ work: @escaping @Sendable () -> Void) {
    Thread(block: work).start()
  }
}
