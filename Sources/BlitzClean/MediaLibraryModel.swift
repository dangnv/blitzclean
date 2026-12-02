import AppKit
import Foundation

@MainActor
final class MediaLibraryModel: ObservableObject {
  static let application = MediaLibraryModel()
  @Published var selected: Set<String> = []
  @Published private(set) var duplicates: [MediaDuplicateGroup] = []
  @Published private(set) var isFindingDuplicates = false
  @Published private(set) var isExporting = false
  @Published private(set) var status: String?
  @Published private(set) var exports: [MediaExportResult] = []
  private var duplicateTask: Task<MediaDuplicateResult, Never>?
  private var exportTask: Task<MediaExportResult, Error>?
  private var generation = UUID()
  private let historyURL = AppData.file("media-exports.json")

  init() {
    if let data = try? Data(contentsOf: historyURL), data.count <= 512 * 1_024,
      let saved = try? JSONDecoder().decode([MediaExportResult].self, from: data)
    {
      exports = Array(saved.prefix(100))
    }
  }

  func findDuplicates(_ files: [ReviewFile]) {
    guard !isFindingDuplicates, !isExporting else { return }
    let language = AppLocalization.shared.language
    isFindingDuplicates = true
    duplicates = []
    status = L10n.tr(
      "Comparing file contents. Large recordings can take up to two minutes.", language: language)
    let token = UUID()
    generation = token
    let worker = Task.detached(priority: .utility) { MediaDuplicateScanner.scan(files) }
    duplicateTask = worker
    Task {
      let result = await worker.value
      guard generation == token else { return }
      let activeLanguage = AppLocalization.shared.language
      duplicates = result.groups
      isFindingDuplicates = false
      duplicateTask = nil
      let summary = L10n.format(
        "%d exact duplicate groups. %d files skipped.", result.groups.count, result.skipped,
        language: activeLanguage)
      status =
        result.limited
        ? summary + " "
          + L10n.tr(
            "Comparison is partial; narrow the folder and try again.", language: activeLanguage)
        : summary
    }
  }

  func invalidateDuplicates() {
    generation = UUID()
    duplicateTask?.cancel()
    duplicateTask = nil
    isFindingDuplicates = false
    duplicates = []
  }

  func cancel() {
    if isFindingDuplicates {
      invalidateDuplicates()
      status = L10n.tr("Duplicate comparison cancelled.", language: AppLocalization.shared.language)
    }
    exportTask?.cancel()
  }

  func selectExtraCopies() {
    selected = Set(duplicates.flatMap { $0.files.dropFirst().map(\.path) })
    status = L10n.tr(
      "Extra copies selected. One file in each group remains unselected. Review before moving to Trash.",
      language: AppLocalization.shared.language)
  }

  func export(_ request: MediaExportRequest) {
    guard !isExporting else { return }
    let language = AppLocalization.shared.language
    isExporting = true
    status = L10n.tr("Exporting and checking playback…", language: language)
    let worker = Task.detached(priority: .utility) { try MediaExportEngine.run(request) }
    exportTask = worker
    Task {
      do {
        let result = try await worker.value
        let activeLanguage = AppLocalization.shared.language
        exports.insert(result, at: 0)
        exports = Array(exports.prefix(100))
        let base = L10n.format(
          "Saved %@. %@ → %@.", PathName.last(result.output),
          ByteText.full(UInt64(result.inputBytes)), ByteText.full(UInt64(result.outputBytes)),
          language: activeLanguage)
        status =
          result.outputBytes >= result.inputBytes
          ? base + " "
            + L10n.tr("Output is larger than the source.", language: activeLanguage)
          : base
        do {
          try FileManager.default.createDirectory(
            at: historyURL.deletingLastPathComponent(), withIntermediateDirectories: true)
          var data = try JSONEncoder().encode(exports)
          while data.count > 512 * 1_024, exports.count > 1 {
            exports.removeLast()
            data = try JSONEncoder().encode(exports)
          }
          try data.write(to: historyURL, options: .atomic)
          try FileManager.default.setAttributes(
            [.posixPermissions: 0o600], ofItemAtPath: historyURL.path)
        } catch {
          status = L10n.format(
            "Export saved, but its history could not be saved. %@", result.output,
            language: activeLanguage)
        }
      } catch { status = error.localizedDescription }
      isExporting = false
      exportTask = nil
    }
  }

  func reveal(_ result: MediaExportResult) {
    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: result.output)])
  }
}
