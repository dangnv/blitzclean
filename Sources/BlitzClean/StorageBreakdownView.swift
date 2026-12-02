import SwiftUI

struct DeveloperCleanupView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: StorageBreakdownModel
  @State private var ageThreshold = 0
  @State private var dependencyLimit = 20
  @State private var dependencySort = DependencySort.largest
  @State private var dependencyVisibility = DependencyVisibility.canDelete
  @State private var dependencySearch = ""

  /// Every derived list for one render; the filters and sorts run once.
  private struct Listing {
    let all: [StorageItem]
    let matches: [StorageItem]
    let displayed: [StorageItem]
    let generated: [StorageItem]
    let simulatorCache: StorageItem?
    let deletableCount: Int
    let inUseCount: Int
  }

  private var listing: Listing {
    var all: [StorageItem] = []
    var generated: [StorageItem] = []
    var simulatorCache: StorageItem?
    for category in model.categories {
      for item in category.items {
        switch item.cleanupKind {
        case .nodeModules where category.id == "node-modules": all.append(item)
        case .generatedBuildCache where category.id == "node-modules": generated.append(item)
        case .simulatorCache where simulatorCache == nil: simulatorCache = item
        default: break
        }
      }
    }
    let cutoff = Calendar.current.date(byAdding: .day, value: -ageThreshold, to: .now) ?? .now
    let filtered = all.filter { item in
      let matchesVisibility: Bool
      switch dependencyVisibility {
      case .canDelete: matchesVisibility = item.cleanupAvailability?.isReady == true
      case .inUse: matchesVisibility = item.activeProcesses?.isEmpty == false
      case .all: matchesVisibility = true
      }
      let matchesAge = ageThreshold == 0 || (item.lastActivityAt ?? .distantFuture) < cutoff
      let matchesSearch =
        dependencySearch.isEmpty
        || item.name.localizedCaseInsensitiveContains(dependencySearch)
        || item.path.localizedCaseInsensitiveContains(dependencySearch)
      return matchesVisibility && matchesAge && matchesSearch
    }
    let matches =
      switch dependencySort {
      case .largest: filtered.sorted { $0.bytes > $1.bytes }
      case .oldest:
        filtered.sorted {
          ($0.lastActivityAt ?? .distantFuture) < ($1.lastActivityAt ?? .distantFuture)
        }
      }
    return Listing(
      all: all, matches: matches, displayed: Array(matches.prefix(dependencyLimit)),
      generated: generated.sorted { $0.bytes > $1.bytes }, simulatorCache: simulatorCache,
      deletableCount: all.count(where: { $0.cleanupAvailability?.isReady == true }),
      inUseCount: all.count(where: { $0.activeProcesses?.isEmpty == false }))
  }

  var body: some View {
    let listing = listing
    VStack(spacing: 12) {
      BlitzStorageSection(
        title: "Dependencies", symbol: "shippingbox.fill",
        detail: dependencyDetail(listing),
        trailing: listing.all.isEmpty
          ? nil : ByteText.full(listing.all.reduce(0) { $0 + $1.bytes }),
        showsContent: !listing.all.isEmpty
      ) {
        nodeControls(listing)
        if dependencyVisibility != .canDelete { DependencyLegend() }
        if listing.matches.isEmpty {
          BlitzEmptyRow(
            text: model.isScanning
              ? L10n.tr("Scanning dependency folders…")
              : L10n.tr("No dependency folders match these filters"),
            isLoading: model.isScanning)
        } else {
          LazyVStack(spacing: 0) {
            ForEach(listing.displayed) { item in itemRow(item) }
          }
        }
        if listing.matches.count > dependencyLimit {
          Button(
            L10n.format("Show next %d folders", min(20, listing.matches.count - dependencyLimit))
          ) {
            dependencyLimit += 20
          }.blitzButton(.quiet).controlSize(.small)
            .frame(maxWidth: .infinity, alignment: .leading).padding(12)
        }
      }
      .onChange(of: dependencySearch) { _, _ in dependencyLimit = 20 }
      .onChange(of: dependencySort) { _, _ in dependencyLimit = 20 }
      .onChange(of: dependencyVisibility) { _, _ in dependencyLimit = 20 }
      .onChange(of: ageThreshold) { _, _ in dependencyLimit = 20 }

      if !listing.generated.isEmpty {
        BlitzStorageSection(
          title: "Build caches", symbol: "hammer.fill", detail: "npm, Vercel, and Trigger outputs",
          trailing: ByteText.full(listing.generated.reduce(0) { $0 + $1.bytes }),
          showsContent: true
        ) {
          ForEach(listing.generated) { item in itemRow(item) }
        }
      }

      if let simulatorCache = listing.simulatorCache {
        BlitzStorageSection(
          title: "Simulator cache", symbol: "iphone.gen3", detail: "Temporary simulator data",
          trailing: ByteText.full(simulatorCache.bytes),
          showsContent: true
        ) {
          itemRow(simulatorCache)
        }
      }
    }
  }

  private func dependencyDetail(_ listing: Listing) -> String {
    if !listing.all.isEmpty { return L10n.format("%d project folders", listing.all.count) }
    return model.isScanning
      ? L10n.tr("Scanning project folders…") : L10n.tr("No dependency folders found")
  }

  private func itemRow(_ item: StorageItem) -> some View {
    CleanupItemRow(
      item: item,
      isSelected: model.selectedPaths.contains(item.path),
      onSelectionChange: { model.setSelected($0) },
      onStopAndSelect: { model.stopProcessesAndSelect($0) },
      isStoppingProcesses: model.stoppingProcessPath == item.path)
  }

  private func nodeControls(_ listing: Listing) -> some View {
    let selectable = listing.displayed.filter { $0.cleanupAvailability?.isReady == true }
    return VStack(spacing: 9) {
      HStack(spacing: 10) {
        BlitzSegmentedPicker(
          title: L10n.tr("Status"), options: [DependencyVisibility.canDelete, .inUse, .all],
          selection: $dependencyVisibility,
          label: { value in
            switch value {
            case .canDelete: L10n.format("Can delete %d", listing.deletableCount)
            case .inUse: L10n.format("In use %d", listing.inUseCount)
            case .all: L10n.format("All %d", listing.all.count)
            }
          }
        ).frame(width: 330)
        BlitzSearchField(title: L10n.tr("Find a project or path"), text: $dependencySearch)
          .frame(minWidth: 180)
      }
      HStack(alignment: .top, spacing: 12) {
        BlitzSegmentedPicker(
          title: L10n.tr("Age"), options: [0, 7, 30, 90], selection: $ageThreshold,
          label: { $0 == 0 ? L10n.tr("Any age") : L10n.format("%d+ days", $0) })
        BlitzSegmentedPicker(
          title: L10n.tr("Sort"), options: DependencySort.allCases, selection: $dependencySort,
          label: { L10n.tr($0.rawValue) }
        ).frame(width: 200)
      }
      HStack {
        Text(
          L10n.format(
            "%d of %d matches · %@", listing.displayed.count, listing.matches.count,
            ByteText.full(listing.matches.reduce(0) { $0 + $1.bytes }))
        )
        .font(BlitzType.caption).monospacedDigit().foregroundStyle(BlitzUI.secondaryText)
        Spacer()
        Button(L10n.tr("Select visible")) {
          for item in selectable {
            model.setSelected(StorageSelection(path: item.path, isSelected: true))
          }
        }.blitzButton(.quiet).controlSize(.small).disabled(selectable.isEmpty)
        Button(L10n.tr("Clear selection")) { model.clearSelection() }
          .blitzButton(.quiet).controlSize(.small).disabled(model.selectedPaths.isEmpty)
      }
    }
    .padding(.horizontal, 14)
    .padding(.vertical, 10)
    .background(BlitzUI.quietFill)
  }
}

struct DeveloperCleanupActions: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: StorageBreakdownModel
  @State private var showsConfirmation = false

  var body: some View {
    let selected = model.selectedItems
    let bytes = selected.reduce(0) { $0 + $1.bytes }
    VStack(spacing: 0) {
      if !selected.isEmpty || model.isCleaning || model.cleanupMessage != nil {
        StorageActionBar(
          summary: L10n.format("%d selected · %@", selected.count, ByteText.full(bytes)),
          progress: model.isCleaning
            ? L10n.format(
              "Deleting %d of %d", model.cleanupCompletedCount, model.cleanupTotalCount) : nil,
          message: model.cleanupMessage, actionTitle: L10n.tr("Review selected…"),
          emphasis: .accent, isDisabled: selected.isEmpty || model.isCleaning,
          action: { showsConfirmation = true }
        ).padding(.horizontal, BlitzUI.pagePadding).background(BlitzUI.panelBackground)
      }
      if showsConfirmation {
        BlitzConfirmation(
          title: L10n.tr("Delete selected items permanently?"),
          message: L10n.format(
            "%d items, %@. This cannot be undone. Rebuild and activity checks run before deletion; changed or busy items are skipped.",
            selected.count, ByteText.full(bytes))
            + "\n\n" + selected.map(\.path).joined(separator: "\n"),
          confirmTitle: "Delete permanently",
          confirmSymbol: "trash",
          onConfirm: {
            showsConfirmation = false
            model.cleanSelected()
          }, onCancel: { showsConfirmation = false })
      }
    }
  }
}

private struct CleanupItemRow: View {
  @ObservedObject private var localization = AppLocalization.shared
  let item: StorageItem
  let isSelected: Bool
  let onSelectionChange: (StorageSelection) -> Void
  let onStopAndSelect: (StorageItem) -> Void
  let isStoppingProcesses: Bool
  @State private var showsProcesses = false

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 12) {
        Toggle(
          L10n.format("Select %@", item.name),
          isOn: Binding(
            get: { isSelected },
            set: { value in
              onSelectionChange(StorageSelection(path: item.path, isSelected: value))
            }
          )
        )
        .toggleStyle(BlitzCheckboxStyle(showsLabel: false))
        .disabled(!isReady)

        ApplicationIcon(source: .storage(item.path), size: 26, fallback: "shippingbox")
        VStack(alignment: .leading, spacing: 3) {
          Text(item.name).font(BlitzType.rowTitle).lineLimit(1)
          Text(item.path).font(BlitzType.caption).foregroundStyle(BlitzUI.tertiaryText)
            .lineLimit(1).truncationMode(.middle).help(item.path)
        }.frame(maxWidth: .infinity, alignment: .leading)

        BlitzTrailingValue(
          value: item.lastActivityAt.map {
            L10n.relativeDate($0, language: localization.language)
          } ?? L10n.tr("Unknown"),
          detail: L10n.tr("project changed")
        )
        .frame(width: 110, alignment: .trailing)
        .help(
          item.lastActivityAt.map {
            L10n.formattedDate(
              $0, .dateTime.month(.abbreviated).day().year().hour().minute(),
              language: localization.language)
          } ?? L10n.tr("Project activity could not be fully checked"))

        if let processes = item.activeProcesses, !processes.isEmpty {
          BlitzStatusBadge(title: L10n.format("%d running", processes.count), tone: .warning)
        } else if case .blocked = item.cleanupAvailability {
          StorageAvailabilityLabel(availability: item.cleanupAvailability)
        }

        BlitzTrailingValue(
          value: ByteText.full(item.bytes),
          detail: item.contentBytes.flatMap {
            $0 < item.bytes ? L10n.format("%@ file data", ByteText.full($0)) : nil
          }
        )
        .frame(width: 110, alignment: .trailing)
        .help(diskUsageHelp)

        BlitzActionMenu(label: L10n.format("Actions for %@", item.name)) {
          Button(L10n.tr("Show in Finder")) { Finder.reveal(item.path) }
          if let processes = item.activeProcesses, !processes.isEmpty {
            Button(
              showsProcesses
                ? L10n.tr("Hide running processes") : L10n.tr("Show running processes")
            ) {
              showsProcesses.toggle()
            }
          }
        }
      }
      .padding(.horizontal, 14)
      .padding(.vertical, 10)

      if showsProcesses, let processes = item.activeProcesses, !processes.isEmpty {
        RunningProcessesDetail(
          item: item,
          processes: processes,
          isStopping: isStoppingProcesses,
          onStopAndSelect: onStopAndSelect
        )
      }
    }
    .overlay(alignment: .bottom) { BlitzRowDivider(leading: 42) }
  }

  private var isReady: Bool {
    item.cleanupAvailability?.isReady == true
  }

  private var diskUsageHelp: String {
    guard let contentBytes = item.contentBytes, contentBytes < item.bytes else {
      return L10n.tr("Space this folder consumes on the drive.")
    }

    return L10n.tr(
      "The drive reserves whole storage blocks for every file. Thousands of tiny dependency files can therefore consume more disk space than their file data."
    )
  }
}

private struct RunningProcessesDetail: View {
  @ObservedObject private var localization = AppLocalization.shared
  let item: StorageItem
  let processes: [ProjectProcessInfo]
  let isStopping: Bool
  let onStopAndSelect: (StorageItem) -> Void
  @State private var reviewingStop = false

  var body: some View {
    VStack(alignment: .leading, spacing: 9) {
      HStack {
        Label(L10n.tr("Processes using this project"), systemImage: "terminal.fill")
          .font(BlitzType.captionEmphasis)
        Spacer()

        if isStopping {
          ProgressView().controlSize(.small)
          Text(L10n.tr("Stopping…")).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
        } else {
          Button(L10n.tr("Stop and select…")) { reviewingStop = true }
            .blitzButton(.secondary).controlSize(.small)
        }
      }

      ForEach(processes) { process in
        HStack(spacing: 8) {
          Text(process.name).font(BlitzType.label)
          Text("PID \(process.processID)").monospacedDigit()
            .foregroundStyle(BlitzUI.secondaryText)
          Spacer()
          Text(process.listeningPorts.isEmpty ? L10n.tr("No listening ports") : portList(process))
            .monospacedDigit().foregroundStyle(BlitzUI.secondaryText)
        }
        .font(BlitzType.caption)
      }

      if reviewingStop {
        BlitzConfirmation(
          title: L10n.tr("Stop running processes?"),
          message: L10n.tr(
            "Stopping these listed processes can discard unsaved work. Dependencies are selected only after a rescan."
          ),
          confirmTitle: "Stop and select",
          confirmSymbol: "stop.fill",
          onConfirm: {
            reviewingStop = false
            onStopAndSelect(item)
          }, onCancel: { reviewingStop = false })
      }
    }
    .padding(.leading, 50)
    .padding(.trailing, 14)
    .padding(.vertical, 10)
    .background(BlitzUI.warning.opacity(0.055))
    .overlay(alignment: .top) {
      BlitzRowDivider(leading: 42)
    }
  }

  private func portList(_ process: ProjectProcessInfo) -> String {
    L10n.format(
      "Ports %@",
      process.listeningPorts.map { port in
        ":\(port)"
      }.joined(separator: ", "))
  }
}

private struct DependencyLegend: View {
  @ObservedObject private var localization = AppLocalization.shared
  var body: some View {
    VStack(alignment: .leading, spacing: 7) {
      Label {
        Text(
          L10n.tr(
            "In use · protected: a dev server, Terminal, Codex, or another app is using the project."
          )
        )
      } icon: {
        Image(systemName: "lock.fill")
          .foregroundStyle(BlitzUI.warning)
      }

      Label {
        Text(
          L10n.tr(
            "On disk is the space consumed. Tiny dependency files can use more space than their file data."
          )
        )
      } icon: {
        Image(systemName: "externaldrive.fill")
          .foregroundStyle(BlitzUI.secondaryText)
      }
    }
    .font(BlitzType.caption)
    .foregroundStyle(BlitzUI.secondaryText)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, 14)
    .padding(.vertical, 10)
  }
}

private enum DependencySort: String, CaseIterable, Identifiable {
  case largest = "Largest"
  case oldest = "Oldest"

  var id: Self {
    self
  }
}

private enum DependencyVisibility: String, CaseIterable, Identifiable {
  case canDelete
  case inUse
  case all

  var id: Self {
    self
  }
}

private struct StorageAvailabilityLabel: View {
  @ObservedObject private var localization = AppLocalization.shared
  let availability: StorageCleanupAvailability?

  var body: some View {
    BlitzStatusBadge(title: label, tone: tone).help(helpText)
  }

  private var label: String {
    switch availability {
    case .ready:
      return L10n.tr("Selectable")
    case .blocked(let reason):
      return blockedLabel(reason)
    case nil:
      return L10n.tr("Review")
    }
  }

  private var helpText: String {
    switch availability {
    case .ready:
      return L10n.tr(
        "This dependency folder can be selected and reinstalled from the project lockfile.")
    case .blocked(let reason):
      return blockedHelp(reason)
    case nil:
      return L10n.format(
        "%@ cannot verify that this item is safe to delete automatically.", AppBrand.name)
    }
  }

  private func blockedLabel(_ reason: String) -> String {
    switch reason {
    case "Project is in use":
      return L10n.tr("In use · protected")
    case "No exact reinstall lock":
      return L10n.tr("Lockfile missing")
    case "Missing package.json":
      return L10n.tr("Not a project")
    default:
      return reason
    }
  }

  private func blockedHelp(_ reason: String) -> String {
    switch reason {
    case "Project is in use":
      return L10n.tr(
        "A running process has this project open. Stop its dev server or task, then scan again.")
    case "No exact reinstall lock":
      return L10n.tr(
        "No npm, pnpm, Yarn, or Bun lockfile was found, so an exact reinstall is not guaranteed.")
    case "Missing package.json":
      return L10n.tr("No package.json was found for this dependency folder.")
    default:
      return reason
    }
  }

  private var tone: BlitzStatusTone {
    switch availability {
    case .ready: .good
    case .blocked: .warning
    case nil: .muted
    }
  }
}

struct DockerStorageView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: DockerStorageModel
  @State private var showsConfirmation = false

  var body: some View {
    let reclaimable = model.snapshot?.rebuildableBytes ?? 0
    VStack(spacing: 0) {
      if let errorMessage = model.errorMessage {
        BlitzStatusLine(text: errorMessage, tone: .warning).padding(16)
        BlitzRowDivider(leading: 0)
      }
      if let snapshot = model.snapshot {
        ForEach(snapshot.categories) { category in
          DockerCategoryRow(category: category)
          if category.id != snapshot.categories.last?.id { BlitzRowDivider(leading: 52) }
        }
        Text(
          L10n.format(
            "%@ reported by Docker · updated %@", ByteText.full(snapshot.totalBytes),
            L10n.relativeDate(snapshot.updatedAt, language: localization.language))
        )
        .font(BlitzType.caption).foregroundStyle(BlitzUI.tertiaryText)
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16)
        .padding(.vertical, 10)
      } else if model.isRefreshing {
        BlitzEmptyRow(
          text: L10n.tr("Reading images, containers, volumes, and build cache…"), isLoading: true)
      } else if !model.isInstalled {
        BlitzEmptyRow(text: L10n.tr("Docker Desktop is not installed"), isLoading: false)
      }
      if model.snapshot != nil || model.isCleaning || model.cleanupMessage != nil {
        StorageActionBar(
          summary: L10n.format(
            "Up to %@ eligible · dangling images and build cache", ByteText.full(reclaimable)),
          progress: model.isCleaning
            ? L10n.tr("Deleting dangling Docker images and build cache…") : nil,
          message: model.cleanupMessage, actionTitle: L10n.tr("Review Docker cleanup…"),
          emphasis: .secondary,
          isDisabled: reclaimable == 0 || model.isCleaning || model.isRefreshing,
          action: { showsConfirmation = true }
        ).padding(.horizontal, 16)
      }
      if showsConfirmation {
        BlitzConfirmation(
          title: L10n.tr("Delete dangling Docker images and build cache?"),
          message: L10n.format(
            "Up to %@ is eligible. Tagged images, containers and database volumes are preserved. Actual free-space gain can differ.",
            ByteText.full(reclaimable)),
          confirmTitle: "Delete dangling images and cache",
          confirmSymbol: "trash",
          onConfirm: {
            showsConfirmation = false
            model.cleanRebuildable()
          }, onCancel: { showsConfirmation = false })
      }
    }
    .task { model.refreshIfNeeded() }
  }
}

private struct DockerCategoryRow: View {
  @ObservedObject private var localization = AppLocalization.shared
  let category: DockerStorageCategory

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: systemImage).foregroundStyle(BlitzUI.secondaryText).frame(width: 26)
      VStack(alignment: .leading, spacing: 3) {
        Text(localizedCategoryName).font(BlitzType.rowTitle)
        Text(L10n.format("%d total · %d active", category.totalCount, category.activeCount))
          .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
      }
      Spacer()
      if category.isProtected {
        BlitzStatusBadge(title: L10n.tr("Protected"), tone: .muted)
      }
      BlitzTrailingValue(
        value: ByteText.full(category.sizeBytes),
        detail: category.reclaimableBytes > 0
          ? L10n.format("%@ Docker estimate", ByteText.full(category.reclaimableBytes)) : nil
      ).frame(width: 150, alignment: .trailing)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }

  private var localizedCategoryName: String {
    switch category.id {
    case "images": L10n.tr("Docker images")
    case "containers": L10n.tr("Containers")
    case "volumes": L10n.tr("Volumes")
    case "build-cache": L10n.tr("Build cache")
    default: category.name
    }
  }

  private var systemImage: String {
    switch category.id {
    case "images": "square.stack.3d.up.fill"
    case "containers": "shippingbox.fill"
    case "volumes": "externaldrive.fill"
    case "build-cache": "hammer.fill"
    default: "circle.grid.2x2.fill"
    }
  }
}
