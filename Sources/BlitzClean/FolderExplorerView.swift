import AppKit
import SwiftUI

struct FolderExplorerView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: FolderExplorerModel
  let onManageSimulators: () -> Void
  let onCleanup: (StorageCleanupRoute) -> Void
  @State private var pendingTrash: [FolderEntry] = []
  @State private var deletesPermanently = false
  @State private var visibleCount = 200
  @State private var largestFirst = true
  @State private var inspectedFile: FolderEntry?

  private var entries: [FolderEntry] {
    let visible = model.visibleEntries
    if largestFirst {
      return FolderListingSorter.sorted(visible.filter(\.isDirectory))
        + FolderListingSorter.sorted(visible.filter { !$0.isDirectory })
    }
    return visible.sorted {
      if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
      return $0.name.localizedStandardCompare($1.name) == .orderedAscending
    }
  }

  private var selected: [FolderEntry] {
    model.selected.isEmpty ? [] : model.entries.filter { model.selected.contains($0.path) }
  }

  var body: some View {
    let maximumBytes = model.maxBytes
    let entries = entries
    let selected = selected
    return VStack(spacing: 0) {
      toolbar
      columnHeader(entries)
      ScrollView {
        LazyVStack(spacing: 0) {
          if model.entries.isEmpty {
            Text(
              model.isScanning
                ? L10n.tr("Reading folder…")
                : model.statusMessage?.contains("unreadable") == true
                  || model.statusMessage == "This folder could not be read."
                  ? L10n.tr("No readable items in this folder") : L10n.tr("This folder is empty")
            )
            .font(BlitzType.body).foregroundStyle(BlitzUI.secondaryText)
            .padding(24).frame(maxWidth: .infinity)
          } else if entries.isEmpty {
            Text(L10n.tr("No matching items")).font(BlitzType.body)
              .foregroundStyle(BlitzUI.secondaryText)
              .padding(24)
          }
          ForEach(entries.prefix(visibleCount)) { entry in
            entryRow((entry: entry, maximumBytes: maximumBytes))
            BlitzRowDivider(leading: 58)
          }
          if entries.count > visibleCount {
            Button(L10n.format("Show more · %@ items", entries.count.formatted())) {
              visibleCount += 200
            }
            .blitzButton(.quiet).padding(12)
          }
        }.blitzTable().padding(.horizontal, BlitzUI.pagePadding).padding(.bottom, 16)
      }
      VStack(spacing: 8) {
        if let inspectedFile {
          HStack {
            Text(inspectedFile.path).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
              .lineLimit(1).truncationMode(.middle).textSelection(.enabled).help(inspectedFile.path)
            Spacer()
            Button(L10n.tr("Show in Finder")) { model.reveal(inspectedFile) }
              .blitzButton(.quiet).controlSize(.small)
          }
        }
        HStack {
          Text(
            selected.isEmpty
              ? (entries.count == 1
                ? L10n.format("%@ item", entries.count.formatted())
                : L10n.format("%@ items", entries.count.formatted()))
              : L10n.format("%d selected", selected.count)
          )
          .font(BlitzType.caption).monospacedDigit()
          Spacer()
          if model.isTrashing { ProgressView().controlSize(.small) }
          Button(L10n.tr("Move to Trash…")) { review(.init(items: selected, permanently: false)) }
            .blitzButton(.quiet).disabled(selected.isEmpty || model.isTrashing)
          Button(L10n.tr("Delete permanently…"), role: .destructive) {
            review(.init(items: selected, permanently: true))
          }
          .blitzButton(.secondary).disabled(selected.isEmpty || model.isTrashing)
        }
      }.padding(.horizontal, BlitzUI.pagePadding).padding(.vertical, 12).background(
        BlitzUI.panelBackground)
    }
    .task { model.loadIfNeeded() }
    .onChange(of: model.path) {
      pendingTrash = []
      visibleCount = 200
      inspectedFile = nil
    }
    .onChange(of: model.query) { visibleCount = 200 }
    .onDeleteCommand { review(.init(items: selected, permanently: false)) }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      if !pendingTrash.isEmpty {
        let names = pendingTrash.prefix(4).map(\.name).joined(separator: ", ")
        let size = ByteText.full(pendingTrash.compactMap(\.bytes).reduce(0, +))
        let count =
          pendingTrash.count == 1
          ? L10n.tr("this item") : L10n.format("%d items", pendingTrash.count)
        let owned = pendingTrash.contains { StorageGuidance.read($0.path).kind == .managed }
        let ownership =
          owned
          ? "\n"
            + L10n.tr(
              "Some items belong to an app such as Codex, Claude or Docker; it can lose history or settings."
            )
          : ""
        BlitzConfirmation(
          title: deletesPermanently
            ? L10n.format("Permanently delete %@?", count)
            : L10n.format("Move %@ to Trash?", count),
          message: names
            + (deletesPermanently
              ? "\n"
                + L10n.format(
                  "%@ is deleted now, including everything inside folders. This cannot be undone.",
                  size) + ownership
              : "\n"
                + L10n.tr(
                  "Folders include all their contents. Restore from Trash if needed; empty it to reclaim space."
                )),
          confirmTitle: deletesPermanently
            ? L10n.format("Delete %@", size) : L10n.tr("Move to Trash"),
          confirmSymbol: "trash",
          onConfirm: {
            model.remove(.init(items: pendingTrash, permanently: deletesPermanently))
            pendingTrash = []
            inspectedFile = nil
          },
          onCancel: { pendingTrash = [] })
      }
    }
  }

  private func review(_ removal: FolderExplorerModel.Removal) {
    deletesPermanently = removal.permanently
    pendingTrash = removal.items
  }

  private var toolbar: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 8) {
        Button(L10n.tr("Back"), systemImage: "chevron.left") { model.goBack() }
          .blitzButton(.quiet).disabled(model.backPaths.isEmpty)
          .help(L10n.tr("Return to the previous folder in BlitzClean"))
        if !model.forwardPaths.isEmpty {
          Button(L10n.tr("Forward"), systemImage: "chevron.right") { model.goForward() }
            .blitzButton(.quiet).help(L10n.tr("Return to the next folder in BlitzClean"))
        }
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 2) {
            ForEach(Array(model.breadcrumbs.enumerated()), id: \.offset) { index, crumb in
              if index > 0 {
                Image(systemName: "chevron.right").font(.system(size: 9))
                  .foregroundStyle(BlitzUI.tertiaryText)
              }
              Button(crumb.title) { model.open(crumb.path) }
                .blitzButton(.quiet).controlSize(.small).fixedSize()
                .help(L10n.format("Open %@ in BlitzClean", crumb.title))
            }
          }
        }
        Button {
          if model.isScanning { model.cancelScan() } else { model.rescan() }
        } label: {
          Label(
            model.isScanning ? L10n.tr("Stop") : L10n.tr("Refresh"),
            systemImage: model.isScanning ? "xmark" : "arrow.clockwise")
        }.blitzButton(.quiet)
          .accessibilityLabel(
            model.isScanning ? L10n.tr("Stop measuring") : L10n.tr("Refresh folder")
          )
          .help(
            model.isScanning ? L10n.tr("Stop measuring folder sizes") : L10n.tr("Refresh folder"))
      }
      HStack(spacing: 8) {
        BlitzSearchField(title: L10n.tr("Search this folder"), text: $model.query)
        Toggle(L10n.tr("Hidden files"), isOn: $model.showsHidden)
          .toggleStyle(BlitzCheckboxStyle()).font(BlitzType.label).fixedSize()
          .padding(.leading, 8)
      }
      if SimulatorDeviceService.isDevicePath(model.path) {
        HStack {
          Text(L10n.tr("Delete simulated devices with Apple’s tools."))
            .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          Spacer()
          Button(L10n.tr("Manage devices"), action: onManageSimulators).blitzButton(.secondary)
        }
      }
      HStack(spacing: 6) {
        if model.isScanning {
          ProgressView().controlSize(.mini)
          Text(L10n.format("Measuring sizes · %@ files checked", model.visited.formatted()))
        } else if let date = model.scannedAt {
          Text(
            L10n.format(
              "Sizes from %@",
              L10n.formattedDate(date, .dateTime.hour().minute(), language: localization.language)))
        }
        if let message = model.statusMessage {
          Text("·")
          Text(message).lineLimit(1).truncationMode(.tail).help(message)
            .textSelection(.enabled)
        }
        Spacer(minLength: 0)
      }.font(BlitzType.caption).monospacedDigit().foregroundStyle(BlitzUI.secondaryText)
        .frame(minHeight: 16)
    }.padding(.horizontal, BlitzUI.pagePadding).padding(.top, 12).padding(.bottom, 8)
  }

  private func columnHeader(_ entries: [FolderEntry]) -> some View {
    let selectable = Set(entries.filter(model.canTrash).map(\.path))
    return HStack(spacing: 0) {
      Toggle(
        L10n.tr("Select all visible items"),
        isOn: Binding(
          get: { !selectable.isEmpty && selectable.isSubset(of: model.selected) },
          set: {
            if $0 {
              model.selected.formUnion(selectable)
            } else {
              model.selected.subtract(selectable)
            }
          }
        )
      ).toggleStyle(BlitzCheckboxStyle(showsLabel: false))
        .frame(width: 44, height: 34).disabled(selectable.isEmpty || model.isTrashing)
      Button(largestFirst ? L10n.tr("Name") : L10n.tr("Name ↑")) { largestFirst = false }
        .blitzButton(.quiet).controlSize(.small)
      Spacer()
      Button(largestFirst ? L10n.tr("Size on disk ↓") : L10n.tr("Size on disk")) {
        largestFirst = true
      }
      .blitzButton(.quiet).controlSize(.small)
      .padding(.trailing, 28)
    }.padding(.horizontal, BlitzUI.pagePadding)
  }

  private func entryRow(_ input: (entry: FolderEntry, maximumBytes: UInt64)) -> some View {
    let entry = input.entry
    let guidance = StorageGuidance.read(entry.path)
    return HStack(spacing: 0) {
      Toggle(
        "Select \(entry.name)",
        isOn: Binding(
          get: { model.selected.contains(entry.path) },
          set: {
            if $0 { model.selected.insert(entry.path) } else { model.selected.remove(entry.path) }
          }
        )
      ).toggleStyle(BlitzCheckboxStyle(showsLabel: false))
        .frame(width: 44, height: 52)
        .disabled(!model.canTrash(entry) || model.isTrashing)
      Button {
        if entry.isDirectory {
          model.open(entry.path)
        } else {
          inspectedFile = entry
          if model.canTrash(entry) {
            if model.selected.contains(entry.path) {
              model.selected.remove(entry.path)
            } else {
              model.selected.insert(entry.path)
            }
          }
        }
      } label: {
        HStack(spacing: 12) {
          ApplicationIcon(
            source: .storage(entry.path), size: 26,
            fallback: entry.isDirectory ? "folder.fill" : "doc")
          VStack(alignment: .leading, spacing: 3) {
            Text(entry.name).font(BlitzType.rowTitle).lineLimit(1).truncationMode(.middle)
            Text(
              RemovalGate.protection(entry.path).map {
                L10n.tr($0, language: localization.language)
              }
                ?? guidance.localizedCaption(entry.path, in: localization.language)
            )
            .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText).lineLimit(2)
          }.frame(maxWidth: .infinity, alignment: .leading)
          GeometryReader { geometry in
            let fraction =
              input.maximumBytes == 0
              ? 0 : min(1, Double(entry.bytes ?? 0) / Double(input.maximumBytes))
            Capsule().fill(BlitzUI.mint.opacity(0.1))
              .overlay(alignment: .leading) {
                Capsule().fill(BlitzUI.mint.opacity(0.65))
                  .frame(width: geometry.size.width * fraction)
              }
          }.frame(width: 84, height: 4).allowsHitTesting(false).accessibilityHidden(true)
          Text(
            entry.bytes.map {
              (entry.sizeEstimate == .minimum ? "≥ " : entry.sizeEstimate == .previous ? "~ " : "")
                + ByteText.full($0)
            }
              ?? (model.isScanning ? L10n.tr("Measuring…") : L10n.tr("Unreadable"))
          )
          .font(BlitzType.numeric).monospacedDigit().foregroundStyle(BlitzUI.supportingText)
          .frame(minWidth: 92, alignment: .trailing)
          Image(systemName: entry.isDirectory ? "chevron.right" : "doc.text")
            .font(.system(size: 11)).foregroundStyle(BlitzUI.secondaryText).frame(width: 16)
        }.padding(.leading, 4).padding(.trailing, 16)
          .frame(minHeight: 52).contentShape(Rectangle())
      }.buttonStyle(BlitzRowButtonStyle()).disabled(model.isTrashing)
        .accessibilityLabel(
          entry.isDirectory
            ? L10n.format("Open %@", entry.name) : L10n.format("Select %@", entry.name)
        )
        .help(entry.isDirectory ? L10n.tr("Open folder") : entry.path)
    }
    .background(model.selected.contains(entry.path) ? BlitzUI.selectedFill : .clear)
    .contextMenu {
      if entry.isDirectory { Button(L10n.tr("Open folder")) { model.open(entry.path) } }
      Button(L10n.tr("Show in Finder")) { model.reveal(entry) }
      if let focus = guidance.cleanup {
        Button(L10n.tr("Review cleanup")) { onCleanup(.init(focus: focus, path: entry.path)) }
      }
      if model.canTrash(entry) {
        Button(L10n.tr("Move to Trash…")) { review(.init(items: [entry], permanently: false)) }
        Button(L10n.tr("Delete permanently…"), role: .destructive) {
          review(.init(items: [entry], permanently: true))
        }
      }
    }
  }
}
