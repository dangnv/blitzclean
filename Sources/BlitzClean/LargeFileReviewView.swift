import AppKit
import SwiftUI

struct LargeFileReviewView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: CleanupOverviewModel
  @ObservedObject var monitor: SystemMonitor
  let onCleanup: (StorageCleanupRoute) -> Void
  let onBrowseFolders: () -> Void
  @StateObject private var media = MediaLibraryModel.application
  @State private var duplicateOnly = false
  @State private var showingFilters = false
  @State private var pendingTrash: [ReviewFile] = []
  @State private var pendingExport: [ReviewFile] = []
  @State private var moving = false
  @State private var result: String?
  @State private var visibleCount = 200

  /// Derived lists computed once per render; rows and actions read these instead of refiltering.
  private struct Listing {
    let duplicatePaths: Set<String>
    let visibleFiles: [ReviewFile]
    let selectedFiles: [ReviewFile]
  }

  private var listing: Listing {
    let duplicates = Set(media.duplicates.flatMap { $0.files.map(\.path) })
    let filtered = model.mediaFilter.apply(.init(files: model.files, date: .now))
    return Listing(
      duplicatePaths: duplicates,
      visibleFiles: duplicateOnly ? filtered.filter { duplicates.contains($0.path) } : filtered,
      selectedFiles: media.selected.isEmpty
        ? [] : model.files.filter { media.selected.contains($0.path) })
  }
  private var busy: Bool {
    moving || media.isExporting || media.isFindingDuplicates || model.isScanning
  }
  private var minimumMiB: Int { Int(model.reviewMinimumBytes / (1_024 * 1_024)) }

  var body: some View {
    Group {
      if !pendingExport.isEmpty {
        MediaExportSheet(
          input: .init(
            files: pendingExport, roots: model.reviewRoots, media: media,
            onClose: { pendingExport = [] }))
      } else {
        fileBrowser
      }
    }
  }

  private var fileBrowser: some View {
    let listing = listing
    let visibleFiles = listing.visibleFiles
    let selectedFiles = listing.selectedFiles
    return VStack(spacing: 0) {
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          DriveSourceBrowser(
            model: model, blocked: moving || media.isExporting || media.isFindingDuplicates,
            onBrowseFolders: onBrowseFolders)
          filterControls
          if let error = model.reviewPersistenceError {
            Label(error, systemImage: "exclamationmark.triangle").font(.callout).foregroundStyle(
              BlitzUI.warning)
          }
          scanProgress
          if let status = result ?? media.status ?? model.scanStatus {
            Text(status).font(.system(size: 12)).textSelection(.enabled)
              .frame(maxWidth: .infinity, alignment: .leading).blitzCard(padding: 16)
          }
          HStack {
            Text(L10n.format("%@ files", visibleFiles.count.formatted())).font(BlitzType.section)
              .monospacedDigit()
            Text(filterSummary).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
            Spacer()
            if !media.duplicates.isEmpty {
              Toggle(L10n.tr("Duplicates only"), isOn: $duplicateOnly)
                .toggleStyle(BlitzCheckboxStyle())
                .font(.system(size: 11))
              Button(L10n.tr("Select extra copies")) { media.selectExtraCopies() }
                .controlSize(.small)
                .disabled(busy)
            }
          }
          if visibleFiles.isEmpty, !model.isScanning {
            VStack(spacing: 12) {
              Text(L10n.tr("No files match the current filters.")).font(BlitzType.body)
              Button(L10n.tr("Show all sizes and types")) {
                model.mediaFilter = MediaReviewFilter()
                duplicateOnly = false
                model.configureReview(
                  .init(
                    roots: model.reviewRoots, minimumBytes: 0, maxEntries: 80_000,
                    entireHierarchy: true))
              }.blitzButton(.secondary)
            }.frame(maxWidth: .infinity)
          }
          LazyVStack(spacing: 0) {
            ForEach(visibleFiles.prefix(visibleCount)) { file in
              fileRow((file: file, isDuplicate: listing.duplicatePaths.contains(file.path)))
            }
          }.blitzTable()
          if visibleFiles.count > visibleCount {
            Button(L10n.tr("Show more files")) { visibleCount += 200 }.blitzButton(.quiet)
          }
          if !media.exports.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
              Text(L10n.format("Recent exports · %d", media.exports.count))
                .font(.system(size: 13, weight: .semibold)).padding(.bottom, 6)
              ForEach(media.exports.prefix(10)) { export in
                HStack {
                  VStack(alignment: .leading, spacing: 4) {
                    Text(PathName.last(export.output)).font(
                      .system(size: 12))
                    Text(
                      "\(L10n.tr(export.kind)) · \(ByteText.full(UInt64(export.outputBytes)))"
                    )
                    .font(.system(size: 10)).foregroundStyle(.secondary)
                  }
                  Spacer()
                  Button(L10n.tr("Reveal")) { media.reveal(export) }.controlSize(.small)
                }.padding(.vertical, 6)
              }
            }.font(.system(size: 12))
          }
        }.padding(.horizontal, BlitzUI.pagePadding).padding(.top, 16).padding(.bottom, 24)
      }
      Rectangle().fill(BlitzUI.separator).frame(height: 1)
      HStack(spacing: 10) {
        VStack(alignment: .leading, spacing: 4) {
          Text(L10n.format("%d selected", selectedFiles.count)).font(BlitzType.caption)
            .monospacedDigit()
        }
        Spacer()
        if media.isExporting || media.isFindingDuplicates {
          ProgressView().controlSize(.small)
          Button(L10n.tr("Cancel")) { media.cancel() }
        } else {
          BlitzActionMenu(label: L10n.tr("Media tools"), title: L10n.tr("Media tools")) {
            Button(L10n.tr("Find duplicates")) {
              result = nil
              media.findDuplicates(visibleFiles)
            }.disabled(busy || visibleFiles.isEmpty)
            Button(L10n.tr("Export or join selected files…")) {
              result = nil
              pendingExport = selectedFiles.sorted {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
              }
            }.disabled(busy || selectedFiles.isEmpty || selectedFiles.count > 20)
          }.fixedSize()
          Button(L10n.tr("Move to Trash…"), role: .destructive) { pendingTrash = selectedFiles }
            .blitzButton(.secondary).disabled(busy || selectedFiles.isEmpty)
        }
      }.padding(.horizontal, BlitzUI.pagePadding).padding(.vertical, 12)
        .background(BlitzUI.panelBackground)
    }
    .task { model.refreshIfNeeded() }
    .onChange(of: model.reviewRoots) {
      pendingTrash = []
      pendingExport = []
      media.selected = []
      media.invalidateDuplicates()
      duplicateOnly = false
      result = nil
    }
    .onChange(of: model.scannedAt) { _, _ in
      media.invalidateDuplicates()
      duplicateOnly = false
      media.selected.formIntersection(Set(model.files.map(\.path)))
    }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      if !pendingTrash.isEmpty {
        BlitzConfirmation(
          title: L10n.format("Move %d files to Trash?", pendingTrash.count),
          message: L10n.tr(
            "Files remain recoverable in Finder's Trash. Space is reclaimed only after emptying Trash."
          ),
          confirmTitle: L10n.tr("Move to Trash"),
          confirmSymbol: "trash",
          onConfirm: {
            let files = pendingTrash
            pendingTrash = []
            trash(files)
          }, onCancel: { pendingTrash = [] })
      }
    }
  }

  @ViewBuilder private var scanProgress: some View {
    if let progress = model.driveProgress {
      HStack(spacing: 8) {
        if model.isScanning { ProgressView().controlSize(.small) }
        VStack(alignment: .leading, spacing: 3) {
          let state =
            progress.complete
            ? L10n.tr("scan finished")
            : model.isScanning ? L10n.tr("scanning") : L10n.tr("scan stopped")
          Text(L10n.format("%@ files checked · %@", progress.visited.formatted(), state))
            .font(BlitzType.caption).monospacedDigit()
          if model.isScanning {
            Text(progress.currentPath).font(BlitzType.caption)
              .foregroundStyle(BlitzUI.secondaryText).lineLimit(1).truncationMode(.middle)
          }
        }
        Spacer()
        Text("\(Int(progress.elapsed))s").font(BlitzType.caption).monospacedDigit()
          .foregroundStyle(BlitzUI.secondaryText)
      }
      if progress.unreadable > 0 {
        VStack(alignment: .leading, spacing: 6) {
          HStack {
            Text(L10n.format("%@ locations could not be read", progress.unreadable.formatted()))
              .font(BlitzType.caption).foregroundStyle(BlitzUI.warning)
            Spacer()
          }
          Text(progress.unreadablePaths.prefix(3).joined(separator: " · "))
            .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
            .lineLimit(2).textSelection(.enabled)
        }
      }
      if progress.files.count == 5_000 {
        Text(
          L10n.tr("Showing the 5,000 largest files found. Browse a folder to narrow the results.")
        )
        .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
      }
    } else if model.isScanning {
      ProgressView(L10n.tr("Reading drives…")).controlSize(.small)
    } else if let date = model.scannedAt {
      let formatted = L10n.formattedDate(
        date, Date.FormatStyle(date: .abbreviated, time: .shortened),
        language: localization.language)
      Text(
        model.scanLimited
          ? L10n.format(
            "Saved results from %@. Scan again to update every accessible location.", formatted)
          : L10n.format("Saved results from %@", formatted)
      )
      .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
    }
  }

  private var filterControls: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack(spacing: 12) {
        BlitzSearchField(
          title: L10n.tr("Search file names or paths"), text: $model.mediaFilter.query)
        Button {
          showingFilters.toggle()
        } label: {
          Label(
            showingFilters ? L10n.tr("Hide filters") : L10n.tr("Filters"),
            systemImage: "line.3.horizontal.decrease")
        }
      }
      if showingFilters { fileFilterPanel }
    }
  }

  private var filterSummary: String {
    let size = minimumMiB == 0 ? L10n.tr("Any size") : "\(minimumMiB) MB+"
    return
      "\(L10n.tr(model.mediaFilter.kind.rawValue)) · \(size) · \(L10n.tr(model.mediaFilter.sort.rawValue))"
  }

  private var fileFilterPanel: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text(L10n.tr("File filters")).font(.system(size: 13, weight: .semibold))
        Spacer()
        Button(L10n.tr("Reset filters")) {
          model.mediaFilter = MediaReviewFilter()
          duplicateOnly = false
          model.configureReview(
            .init(
              roots: model.reviewRoots, minimumBytes: 100 * 1_024 * 1_024, maxEntries: 80_000,
              entireHierarchy: true))
        }.disabled(busy)
      }
      kindAndSizeFilters
      dateAndSortFilters
      formatFilter
    }.blitzCard(padding: 16)
  }

  private var kindAndSizeFilters: some View {
    HStack(alignment: .top, spacing: 16) {
      filterField(
        .init(
          title: L10n.tr("Type"),
          content: AnyView(
            BlitzSegmentedPicker(
              title: L10n.tr("File type"), options: ReviewMediaKind.allCases,
              selection: $model.mediaFilter.kind, label: { L10n.tr($0.rawValue) }))))
      filterField(.init(title: L10n.tr("Minimum size"), content: AnyView(minimumSizeFilter)))
    }
  }

  private var minimumSizeFilter: some View {
    BlitzSegmentedPicker(
      title: L10n.tr("Minimum size"), options: [0, 100, 256, 1024],
      selection: Binding<Int>(
        get: { minimumMiB },
        set: {
          model.configureReview(
            .init(
              roots: model.reviewRoots, minimumBytes: UInt64($0) * 1_024 * 1_024,
              maxEntries: 80_000, entireHierarchy: true))
        }), label: { $0 == 0 ? L10n.tr("Any size") : $0 == 1024 ? "1 GB" : "\($0) MB" }
    ).disabled(busy)
  }

  private var dateAndSortFilters: some View {
    HStack(alignment: .top, spacing: 16) {
      filterField(
        .init(
          title: L10n.tr("Modified"),
          content: AnyView(
            BlitzSegmentedPicker(
              title: L10n.tr("Modified"), options: ReviewMediaAge.allCases,
              selection: $model.mediaFilter.age,
              label: {
                $0 == .any
                  ? L10n.tr("Any age")
                  : $0 == .year
                    ? L10n.tr("1+ year") : L10n.format("%d+ days", $0.rawValue)
              }
            ))))
      filterField(
        .init(
          title: L10n.tr("Sort"),
          content: AnyView(
            BlitzSegmentedPicker(
              title: L10n.tr("Sort"), options: ReviewMediaSort.allCases,
              selection: $model.mediaFilter.sort,
              label: {
                switch $0 {
                case .largest: L10n.tr("Largest")
                case .oldest: L10n.tr("Oldest")
                case .newest: L10n.tr("Newest")
                case .name: L10n.tr("Name")
                }
              }))))
    }
  }

  private var formatFilter: some View {
    filterField(
      .init(
        title: L10n.tr("Format"),
        content: AnyView(
          BlitzSegmentedPicker(
            title: L10n.tr("Format"),
            options: [
              "all", "mp4", "mov", "m4v", "mkv", "webm", "png", "jpg", "jpeg", "heic", "gif",
              "tiff", "webp",
            ],
            selection: $model.mediaFilter.format,
            label: { $0 == "all" ? L10n.tr("All") : "." + $0 }))))
  }

  private struct FilterField {
    let title: String
    let content: AnyView
  }

  private func filterField(_ input: FilterField) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(input.title).font(.system(size: 11)).foregroundStyle(.secondary)
      input.content
    }.frame(maxWidth: .infinity, alignment: .leading)
  }

  private func fileRow(_ input: (file: ReviewFile, isDuplicate: Bool)) -> some View {
    let file = input.file
    let guidance = StorageGuidance.read(file.path)
    return VStack(spacing: 0) {
      HStack(spacing: 12) {
        Toggle(
          L10n.format("Select %@", file.name),
          isOn: Binding(
            get: { media.selected.contains(file.path) },
            set: {
              if $0 { media.selected.insert(file.path) } else { media.selected.remove(file.path) }
            })
        )
        .toggleStyle(BlitzCheckboxStyle(showsLabel: false))
        .disabled(busy || !ReviewFileDeletion.canTrashPath(file.path))
        .help(
          ReviewFileDeletion.canTrashPath(file.path)
            ? L10n.tr("Select file") : L10n.tr("System or app file · view only"))
        ApplicationIcon(source: .storage(file.path), size: 30, fallback: "doc")
        VStack(alignment: .leading, spacing: 4) {
          Text(file.name).font(.system(size: 12, weight: .medium)).lineLimit(1).truncationMode(
            .middle)
          Text(file.path).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
            .truncationMode(.middle)
          Text(guidance.localizedCaption(file.path, in: localization.language))
            .font(BlitzType.caption).foregroundStyle(BlitzUI.supportingText).lineLimit(2)
          if input.isDuplicate {
            Text(L10n.tr("Exact duplicate")).font(.system(size: 10)).foregroundStyle(
              BlitzUI.lavender)
          }
        }
        Spacer(minLength: 8)
        VStack(alignment: .trailing, spacing: 4) {
          Text(ByteText.full(file.bytes)).font(.system(size: 12, weight: .medium)).monospacedDigit()
          Text(
            L10n.formattedDate(
              file.modifiedAt, .dateTime.month().day().year(), language: localization.language)
          )
          .font(.system(size: 10)).foregroundStyle(.secondary)
        }.frame(minWidth: 80)
        if let focus = guidance.cleanup {
          Button(L10n.tr("Review cleanup")) { onCleanup(.init(focus: focus, path: file.path)) }
            .blitzButton(.secondary).controlSize(.small)
        } else {
          Button(L10n.tr("Show in Finder")) { Finder.reveal(file.path) }.blitzButton(.secondary)
            .controlSize(.small)
        }
      }.blitzRow()
      BlitzRowDivider(leading: 76)
    }
  }

  private func trash(_ files: [ReviewFile]) {
    let activeLanguage = localization.language
    let selected = Set(files.map(\.path))
    let groups = media.duplicates.filter { $0.files.contains { selected.contains($0.path) } }
    let keepers = groups.compactMap { group in group.files.first { !selected.contains($0.path) } }
    guard groups.count == keepers.count else {
      result = L10n.tr(
        "Keep at least one file from each duplicate group.", language: activeLanguage)
      return
    }
    moving = true
    let roots = model.reviewRoots
    Task {
      let message = await Task.detached(priority: .utility) {
        var moved = 0
        var failures: [String] = []
        for file in files {
          do {
            for keeper in keepers {
              try ReviewFileDeletion.validateIdentity(.init(file: keeper, roots: roots))
            }
            try ReviewFileDeletion.trash(.init(file: file, roots: roots))
            moved += 1
          } catch { failures.append("\(file.name): \(error.localizedDescription)") }
        }
        let summary = L10n.format(
          "Moved %d of %d files to Trash.", moved, files.count, language: activeLanguage)
        return failures.isEmpty
          ? summary : summary + " " + failures.prefix(3).joined(separator: " ")
      }.value
      result = message
      media.selected = []
      media.invalidateDuplicates()
      duplicateOnly = false
      model.synchronize()
      monitor.refresh()
      moving = false
    }
  }
}
