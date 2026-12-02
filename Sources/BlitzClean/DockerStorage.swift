import Foundation

struct DockerStorageCategory: Identifiable, Codable, Equatable, Sendable {
  let id: String
  let name: String
  let totalCount: Int
  let activeCount: Int
  let sizeBytes: UInt64
  let reclaimableBytes: UInt64

  var isProtected: Bool {
    id == "containers" || id == "volumes"
  }
}

struct DockerStorageSnapshot: Codable, Equatable, Sendable {
  let categories: [DockerStorageCategory]
  let updatedAt: Date
  var eligibleImageBytes: UInt64? = nil

  var totalBytes: UInt64 {
    categories.reduce(0) { result, category in
      result + category.sizeBytes
    }
  }

  var rebuildableBytes: UInt64 {
    categories.filter { category in
      category.id == "build-cache"
    }.reduce(0) { result, category in
      result + category.reclaimableBytes
    } + (eligibleImageBytes ?? 0)
  }
}

enum DockerStorageOutcome: Sendable {
  case success(DockerStorageSnapshot)
  case failure(String)
}

enum DockerCleanupOutcome: Sendable {
  case success(String)
  case failure(String)
}

struct DockerStorageService: Sendable {
  struct Configuration: Sendable {
    let executablePath: String?
    let queryTimeout: TimeInterval

    static var system: Self {
      .init(
        executablePath: ["/usr/local/bin/docker", "/opt/homebrew/bin/docker"].first {
          FileManager.default.isExecutableFile(atPath: $0)
        }, queryTimeout: 12)
    }
  }

  private let configuration: Configuration

  init(_ configuration: Configuration = .system) {
    self.configuration = configuration
  }

  var executablePath: String? { configuration.executablePath }

  var isInstalled: Bool {
    executablePath != nil
  }

  func load() throws -> DockerStorageSnapshot {
    let host = try localEndpoint()
    let output = try run(
      DockerCommandRequest(
        arguments: ["--host", host, "system", "df", "--format", "{{json .}}"],
        timeout: configuration.queryTimeout)
    )
    let categories = try DockerStorageParser.categories(output.standardOutput)

    let images = try? run(
      .init(
        arguments: [
          "--host", host, "image", "ls", "--filter", "dangling=true",
          "--format", "{{json .}}",
        ], timeout: configuration.queryTimeout))
    let eligible = images.flatMap { DockerStorageParser.danglingBytes($0.standardOutput) }
    return DockerStorageSnapshot(
      categories: categories, updatedAt: .now,
      eligibleImageBytes: eligible.map {
        min($0, categories.first { $0.id == "images" }?.reclaimableBytes ?? 0)
      })
  }

  func cleanRebuildable() throws -> String {
    let host = try localEndpoint()
    let imageOutput = try run(
      DockerCommandRequest(arguments: ["--host", host, "image", "prune", "--force"], timeout: 600)
    )
    let buildOutput = try run(
      DockerCommandRequest(
        arguments: ["--host", host, "builder", "prune", "--all", "--force"], timeout: 600)
    )

    return [imageOutput.standardOutput, buildOutput.standardOutput]
      .filter { output in !output.isEmpty }
      .joined(separator: "\n")
  }

  func localEndpoint() throws -> String {
    let environment = ProcessInfo.processInfo.environment
    if environment["DOCKER_CONTEXT", default: ""].isEmpty,
      let host = environment["DOCKER_HOST"], !host.isEmpty
    {
      return try DockerLocalEndpoint.validate(host)
    }
    let output = try run(
      .init(arguments: ["context", "inspect"], timeout: configuration.queryTimeout))
    return try DockerLocalEndpoint.parse(output.standardOutput)
  }

  func run(_ request: DockerCommandRequest) throws -> DockerCommandOutput {
    guard let executablePath else {
      throw DockerStorageError.notInstalled
    }

    let result = CommandRunner.run(
      .init(
        executable: executablePath, arguments: request.arguments, timeout: request.timeout,
        maximumBytes: 32 * 1_024 * 1_024, input: nil,
        environment: request.arguments.first == "--host"
          ? .init(
            set: [:],
            removed: [
              "DOCKER_CONTEXT", "DOCKER_HOST", "DOCKER_TLS", "DOCKER_TLS_VERIFY",
              "DOCKER_CERT_PATH",
            ]) : .inherited))
    let output = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
    let errors = result.errors.trimmingCharacters(in: .whitespacesAndNewlines)
    let error = errors.isEmpty ? output : errors
    guard result.status == 0 else {
      if error.isEmpty {
        throw DockerStorageError.noAnswer(result.failure("docker") ?? "")
      }
      throw DockerStorageError.commandFailed(error)
    }

    return DockerCommandOutput(standardOutput: output)
  }
}

enum DockerLocalEndpoint {
  static func validate(_ host: String) throws -> String {
    guard host.hasPrefix("unix:///"), let url = URL(string: host),
      url.scheme == "unix", url.host == nil || url.host == "",
      url.user == nil, url.password == nil, url.query == nil, url.fragment == nil,
      !url.path.isEmpty, url.path != "/"
    else {
      throw DockerStorageError.remoteEndpointUnsupported
    }
    return host
  }

  static func parse(_ output: String) throws -> String {
    struct Context: Decodable {
      struct Endpoint: Decodable {
        let host: String
        enum CodingKeys: String, CodingKey { case host = "Host" }
      }
      let endpoints: [String: Endpoint]
      enum CodingKeys: String, CodingKey { case endpoints = "Endpoints" }
    }
    guard let contexts = try? JSONDecoder().decode([Context].self, from: Data(output.utf8)),
      contexts.count == 1, let host = contexts.first?.endpoints["docker"]?.host
    else { throw DockerStorageError.invalidOutput }
    return try validate(host)
  }
}

struct DockerCommandRequest: Sendable {
  let arguments: [String]
  let timeout: TimeInterval
}

struct DockerCommandOutput: Sendable {
  let standardOutput: String
}

enum DockerStorageError: LocalizedError, Equatable {
  case notInstalled
  case remoteEndpointUnsupported
  case noAnswer(String)
  case commandFailed(String)
  case invalidOutput

  func localizedMessage(in language: AppLanguage = L10n.currentLanguage) -> String {
    switch self {
    case .notInstalled:
      return L10n.tr("Docker CLI is not installed.", language: language)
    case .remoteEndpointUnsupported:
      return L10n.tr(
        "Docker cleanup requires a local Unix socket. Remote contexts are not supported.",
        language: language)
    case .noAnswer(let detail):
      let reason = detail.isEmpty ? L10n.tr("no answer", language: language) : detail
      return L10n.format(
        "Docker did not complete the request (%@). Try again after opening Docker.", reason,
        language: language)
    case .commandFailed(let message):
      if message.isEmpty {
        return L10n.tr("Docker Desktop is not available.", language: language)
      }
      return L10n.format("Docker error: %@", message, language: language)
    case .invalidOutput:
      return L10n.tr("Docker returned an unreadable storage report.", language: language)
    }
  }

  var errorDescription: String? {
    localizedMessage(in: L10n.currentLanguage)
  }
}

enum DockerStorageParser {
  /// Total size of the dangling images in `docker image ls --format '{{json .}}'`; nil when any line is not an
  /// image row, so an unreadable list is never reported as nothing to remove.
  static func danglingBytes(_ output: String) -> UInt64? {
    var seen: Set<String> = []
    var total: UInt64 = 0
    for line in output.split(whereSeparator: \.isNewline) {
      guard let object = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
        let id = object["ID"] as? String, let size = object["Size"] as? String
      else { return nil }
      if seen.insert(id).inserted { total += DockerByteParser.bytes(size) }
    }
    return total
  }
  static func categories(_ output: String) throws -> [DockerStorageCategory] {
    let rows = output.split(whereSeparator: \Character.isNewline)
    let categories = try rows.map { row in
      let data = Data(row.utf8)
      guard let values = try JSONSerialization.jsonObject(with: data) as? [String: Any],
        let type = values["Type"] as? String
      else {
        throw DockerStorageError.invalidOutput
      }

      return DockerStorageCategory(
        id: identifier(type),
        name: displayName(type),
        totalCount: integer(values["TotalCount"]),
        activeCount: integer(values["Active"]),
        sizeBytes: DockerByteParser.bytes(string(values["Size"])),
        reclaimableBytes: DockerByteParser.bytes(string(values["Reclaimable"]))
      )
    }

    guard !categories.isEmpty else {
      throw DockerStorageError.invalidOutput
    }

    let order = ["images", "build-cache", "containers", "volumes"]
    return categories.sorted { left, right in
      (order.firstIndex(of: left.id) ?? order.count)
        < (order.firstIndex(of: right.id) ?? order.count)
    }
  }

  private static func identifier(_ type: String) -> String {
    switch type {
    case "Images":
      return "images"
    case "Containers":
      return "containers"
    case "Local Volumes":
      return "volumes"
    case "Build Cache":
      return "build-cache"
    default:
      return type.lowercased().replacingOccurrences(of: " ", with: "-")
    }
  }

  private static func displayName(_ type: String) -> String {
    type == "Local Volumes" ? "Volumes" : type
  }

  private static func integer(_ value: Any?) -> Int {
    if let value = value as? Int {
      return value
    }

    return Int(string(value)) ?? 0
  }

  private static func string(_ value: Any?) -> String {
    if let value = value as? String {
      return value
    }

    return value.map(String.init(describing:)) ?? ""
  }
}

enum DockerByteParser {
  static func bytes(_ value: String) -> UInt64 {
    let amount = value.split(separator: " ").first.map(String.init) ?? value
    let numberText = amount.prefix { character in
      character.isNumber || character == "." || character == ","
    }.replacingOccurrences(of: ",", with: ".")
    let unit = amount.dropFirst(numberText.count).lowercased()
    guard let number = Double(numberText) else {
      return 0
    }

    let multiplier: Double
    switch unit {
    case "kb":
      multiplier = 1_000
    case "mb":
      multiplier = 1_000_000
    case "gb":
      multiplier = 1_000_000_000
    case "tb":
      multiplier = 1_000_000_000_000
    default:
      multiplier = 1
    }

    return UInt64(max(0, number * multiplier))
  }
}

@MainActor
final class DockerStorageModel: ObservableObject {
  @Published private(set) var snapshot: DockerStorageSnapshot?
  @Published private(set) var isRefreshing = false
  @Published private(set) var isCleaning = false
  @Published private(set) var errorMessage: String?
  @Published private(set) var cleanupMessage: String?
  @Published private(set) var lastCleanupResult: TaggedStatusMessage?

  private let service = DockerStorageService()
  private var didStartRefresh = false

  init() {
    snapshot = DockerStorageCache.load()
  }

  var isInstalled: Bool {
    service.isInstalled
  }

  func refreshIfNeeded() {
    if didStartRefresh, let snapshot, Date.now.timeIntervalSince(snapshot.updatedAt) < 120 {
      return
    }
    refresh()
  }

  nonisolated static func formattedCleanupMessage(
    reclaimed: UInt64, language: AppLanguage = L10n.currentLanguage
  ) -> String {
    L10n.format(
      "Docker reported %@ reclaimed. Containers and volumes were preserved.",
      ByteText.full(reclaimed), language: language)
  }

  func refresh() {
    guard !isRefreshing, !isCleaning else {
      return
    }

    didStartRefresh = true
    isRefreshing = true
    errorMessage = nil
    let service = service

    Task { [weak self] in
      let outcome = await Task.detached(priority: .utility) {
        () -> Result<DockerStorageSnapshot, Error> in
        do {
          return .success(try service.load())
        } catch {
          return .failure(error)
        }
      }.value

      guard let self else {
        return
      }

      isRefreshing = false
      let activeLanguage = AppLocalization.shared.language
      switch outcome {
      case .success(let snapshot):
        self.snapshot = snapshot
        DockerStorageCache.save(snapshot)
      case .failure(let error):
        if let dockerError = error as? DockerStorageError {
          errorMessage = dockerError.localizedMessage(in: activeLanguage)
        } else {
          errorMessage = error.localizedDescription
        }
      }
    }
  }

  @discardableResult
  func cleanRebuildable() -> UUID? {
    guard !isCleaning, !isRefreshing else {
      return nil
    }

    let token = UUID()
    isCleaning = true
    cleanupMessage = nil
    errorMessage = nil
    lastCleanupResult = nil
    let service = service

    Task { [weak self] in
      let outcome = await Task.detached(priority: .utility) { () -> Result<String, Error> in
        do {
          return .success(try service.cleanRebuildable())
        } catch {
          return .failure(error)
        }
      }.value

      guard let self else {
        return
      }

      isCleaning = false
      let activeLanguage = AppLocalization.shared.language
      switch outcome {
      case .success(let output):
        let reclaimed = output.components(separatedBy: "\n").filter {
          $0.hasPrefix("Total reclaimed space:")
        }
        .map {
          DockerByteParser.bytes($0.replacingOccurrences(of: "Total reclaimed space:", with: ""))
        }
        .reduce(0, +)
        let text = Self.formattedCleanupMessage(reclaimed: reclaimed, language: activeLanguage)
        cleanupMessage = text
        lastCleanupResult = .init(token: token, message: .init(text: text, tone: .good))
        refresh()
      case .failure(let error):
        let text: String
        if let dockerError = error as? DockerStorageError {
          text = dockerError.localizedMessage(in: activeLanguage)
        } else {
          text = error.localizedDescription
        }
        errorMessage = text
        lastCleanupResult = .init(token: token, message: .init(text: text, tone: .warning))
      }
    }
    return token
  }
}

enum DockerStorageCache {
  private static let key = "docker-storage-snapshot-v1"

  static func load() -> DockerStorageSnapshot? {
    guard let data = UserDefaults.standard.data(forKey: key) else {
      return nil
    }

    return try? JSONDecoder().decode(DockerStorageSnapshot.self, from: data)
  }

  static func save(_ snapshot: DockerStorageSnapshot) {
    guard let data = try? JSONEncoder().encode(snapshot) else {
      return
    }

    UserDefaults.standard.set(data, forKey: key)
  }
}
