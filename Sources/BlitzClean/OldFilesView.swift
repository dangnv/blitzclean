import AppKit
import SwiftUI

/// Old downloads and screenshots: one action moves them all to the Trash, with Undo.
struct OldFilesView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: OldFilesModel
  @ObservedObject var history: CleanupOverviewModel
  @State private var showsAll = false
  private static let limit = 8

  var body: some View {
    let items = model.visibleItems
    BlitzStorageSection(
      title: "Old downloads and screenshots", symbol: "clock.arrow.circlepath",
      detail: detail(items), trailing: items.isEmpty ? nil : ByteText.full(model.totalBytes),
      showsContent: true
    ) {
      VStack(alignment: .leading, spacing: 12) {
        HStack(spacing: 12) {
          Text(L10n.tr("Not opened or changed in")).font(BlitzType.body)
            .foregroundStyle(BlitzUI.secondaryText)
          BlitzSegmentedPicker(
            title: L10n.tr("Age"), options: OldFileAge.allCases, selection: $model.age,
            label: { L10n.tr($0.title) }
          ).frame(width: 260).disabled(model.isTrashing)
          Spacer(minLength: 8)
          if model.isScanning || model.isTrashing { ProgressView().controlSize(.small) }
          Button(actionTitle(items)) { model.trashAll(history: history) }
            .blitzButton(.accent)
            .disabled(items.isEmpty || model.isScanning || model.isTrashing)
            .help(
              L10n.tr("Recheck each item, then move it to the Trash. You can undo right after."))
        }
        status
        Text(
          L10n.tr(
            "Folders count only when nothing inside changed. Apps and items in use are skipped. Space is freed when you empty the Trash."
          )
        ).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
      }.padding(16)
      if !items.isEmpty {
        BlitzRowDivider(leading: 0)
        let visible = showsAll ? items : Array(items.prefix(Self.limit))
        LazyVStack(spacing: 0) {
          ForEach(visible) { item in
            row(item)
            if item.id != visible.last?.id { BlitzRowDivider(leading: 56) }
          }
        }
        if items.count > Self.limit {
          BlitzShowAllButton(total: items.count, noun: "items", isExpanded: $showsAll)
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
      }
      if model.keptCount > 0 {
        BlitzRowDivider(leading: 0)
        HStack {
          Text(
            model.keptCount == 1
              ? L10n.tr("1 kept item is hidden")
              : L10n.format("%d kept items are hidden", model.keptCount))
          Spacer()
          Button(L10n.tr("Show again")) { model.showKeptAgain() }.blitzButton(.quiet)
            .controlSize(.small)
        }.font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          .padding(.horizontal, 16).padding(.vertical, 8)
      }
    }
    .task { model.scanIfNeeded() }
  }

  @ViewBuilder private var status: some View {
    if model.isTrashing {
      Text(L10n.format("Moving %d of %d to the Trash…", model.completed, model.total))
        .font(BlitzType.caption).monospacedDigit().foregroundStyle(BlitzUI.secondaryText)
    } else if let result = model.result {
      VStack(alignment: .leading, spacing: 6) {
        HStack(spacing: 8) {
          BlitzStatusLine(text: summary(result), tone: result.movedCount > 0 ? .working : .warning)
          if model.canUndo {
            Button(L10n.tr("Undo")) { model.undo() }.blitzButton(.secondary).controlSize(.small)
          }
          if result.movedCount > 0 {
            Button(L10n.tr("Open Trash")) { openTrash() }.blitzButton(.quiet).controlSize(.small)
          }
        }
        ForEach(result.failures.prefix(3), id: \.self) { failure in
          Text(failure).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
            .lineLimit(1).truncationMode(.middle)
        }
      }
    } else if let message = model.restoreMessage {
      BlitzStatusLine(text: message, tone: .working)
    }
  }

  private func detail(_ items: [OldFileItem]) -> String {
    if model.scannedAt == nil { return L10n.tr("Checking Downloads and screenshots…") }
    let unmeasured =
      model.unmeasured > 0
      ? L10n.format(" · %d large folders not checked", model.unmeasured) : ""
    let ageTitle = L10n.tr(model.age.title)
    if items.isEmpty { return L10n.format("Nothing older than %@", ageTitle) + unmeasured }
    return
      (items.count == 1
      ? L10n.format("1 item unused for %@", ageTitle)
      : L10n.format("%@ items unused for %@", items.count.formatted(), ageTitle)) + unmeasured
  }

  private func actionTitle(_ items: [OldFileItem]) -> String {
    items.isEmpty
      ? L10n.tr("Move to Trash") : L10n.format("Move %@ to Trash", items.count.formatted())
  }

  private func summary(_ result: OldFilesResult) -> String {
    let skipped =
      result.failures.isEmpty ? "" : " " + L10n.format("Skipped %d.", result.failures.count)
    guard result.movedCount > 0 else { return L10n.tr("Nothing was moved.") + skipped }
    let moved =
      result.movedCount == 1
      ? L10n.format("Moved 1 item · %@ to the Trash.", ByteText.full(result.movedBytes))
      : L10n.format(
        "Moved %d items · %@ to the Trash.", result.movedCount, ByteText.full(result.movedBytes))
    return moved + skipped
  }

  private func row(_ item: OldFileItem) -> some View {
    HStack(spacing: 12) {
      ApplicationIcon(
        source: .file(item.path), size: 28, fallback: item.isFolder ? "folder" : "doc")
      VStack(alignment: .leading, spacing: 2) {
        Text(item.name).font(BlitzType.rowTitle).lineLimit(1).truncationMode(.middle)
        Text(
          L10n.format(
            "%@ · last used %@", L10n.tr(item.source.rawValue),
            L10n.formattedDate(
              item.lastUsedAt, .dateTime.month(.abbreviated).day().year(),
              language: localization.language))
        ).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText).lineLimit(1)
      }
      Spacer(minLength: 12)
      BlitzTrailingValue(value: ByteText.full(item.bytes), detail: nil)
      Button(L10n.tr("Keep")) { model.keep(item) }.blitzButton(.quiet).controlSize(.small)
        .disabled(model.isTrashing)
        .help(L10n.tr("Leave this item out of the cleanup"))
      BlitzActionMenu(label: L10n.format("More actions for %@", item.name)) {
        Button(L10n.tr("Show in Finder")) { Finder.reveal(item.path) }
        Button(L10n.tr("Copy path")) { Pasteboard.copy(item.path) }
      }
    }.blitzRow()
  }

  private func openTrash() {
    NSWorkspace.shared.open(
      FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash"))
  }
}
