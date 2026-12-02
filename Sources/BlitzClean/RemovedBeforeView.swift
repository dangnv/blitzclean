import AppKit
import SwiftUI

struct RemovedBeforeView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: RepeatCleanupModel
  @Binding var pending: [RemovedEntry]
  @State private var showsAll = false

  private static let rowLimit = 3

  private func detail(_ summary: RepeatCleanupModel.Summary) -> String {
    if model.entries.isEmpty {
      return L10n.tr("Folders you remove appear here when they grow back")
    }
    if model.isChecking && model.statuses.isEmpty {
      return L10n.tr("Checking what grew back…")
    }
    if model.entries.contains(where: {
      model.statuses[$0.id] == nil
        || (model.statuses[$0.id]?.bytes == nil && model.statuses[$0.id]?.blocker != nil)
    }) {
      return L10n.format("%d grew back · some folders not checked yet", summary.regrown.count)
    }
    return summary.regrown.isEmpty
      ? L10n.format("%d folders · none grew back", model.entries.count)
      : L10n.format("%d grew back", summary.regrown.count)
  }

  var body: some View {
    let summary = model.summary
    let rows = showsAll ? summary.ordered : Array(summary.regrown.prefix(Self.rowLimit))
    BlitzStorageSection(
      title: "Folders that grew back", symbol: "arrow.counterclockwise", detail: detail(summary),
      trailing: summary.regrown.isEmpty ? nil : ByteText.full(summary.regrownBytes),
      showsContent: !model.entries.isEmpty || model.message != nil
    ) {
      VStack(spacing: 0) {
        HStack(spacing: 10) {
          Text(
            model.message
              ?? L10n.tr("Build output, dependencies, and caches rebuild on their own.")
          )
          .font(BlitzType.body).foregroundStyle(BlitzUI.secondaryText).lineLimit(2)
          .textSelection(.enabled)
          Spacer()
          if model.isChecking { ProgressView().controlSize(.small) }
          if summary.ready.count > 1 {
            Button(L10n.format("Review %d folders…", summary.ready.count)) {
              pending = summary.ready
            }
            .blitzButton(.secondary).controlSize(.small).disabled(!model.removing.isEmpty)
          }
        }.padding(.horizontal, 16).padding(.vertical, 12)
        ForEach(rows) { entry in
          BlitzRowDivider(leading: 16)
          row(entry)
        }
        if showsAll || summary.ordered.count > rows.count {
          BlitzRowDivider(leading: 16)
          BlitzShowAllButton(total: summary.ordered.count, noun: "folders", isExpanded: $showsAll)
            .padding(.vertical, 8)
        }
      }
    }
    .task { model.check() }
  }

  private func row(_ entry: RemovedEntry) -> some View {
    let status = model.statuses[entry.id]
    let back = model.isBack(entry)
    let removing = model.removing.contains(entry.id)
    let problem = model.failures[entry.id] ?? status?.blocker
    return HStack(spacing: 12) {
      Image(systemName: symbol(entry.target.recipe)).font(.system(size: 14))
        .foregroundStyle(BlitzUI.secondaryText).frame(width: 28)
      VStack(alignment: .leading, spacing: 2) {
        Text(entry.target.title).font(BlitzType.rowTitle).lineLimit(1)
        Text(location(entry)).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          .lineLimit(1).truncationMode(.middle).help(entry.target.path)
        Text(problem ?? history(entry)).font(BlitzType.caption)
          .foregroundStyle(problem == nil ? BlitzUI.tertiaryText : BlitzUI.warning).lineLimit(2)
      }.frame(maxWidth: .infinity, alignment: .leading)
      Group {
        if let bytes = status?.bytes, back {
          BlitzTrailingValue(value: ByteText.full(bytes), detail: nil)
        } else if status == nil {
          Text(model.isChecking ? L10n.tr("Checking…") : L10n.tr("Not checked"))
            .font(BlitzType.caption).foregroundStyle(BlitzUI.tertiaryText)
        } else if status?.blocker != nil {
          Text(L10n.tr("Not measured")).font(BlitzType.caption).foregroundStyle(BlitzUI.warning)
        } else {
          BlitzStatusBadge(title: L10n.tr("Not back"), tone: .muted)
        }
      }.frame(minWidth: 96, alignment: .trailing)
      Group {
        if removing {
          ProgressView().controlSize(.small)
        } else if back {
          Button(entry.target.recipe == .pnpmPrune ? L10n.tr("Prune…") : L10n.tr("Remove again…")) {
            pending = [entry]
          }.blitzButton(.secondary).controlSize(.small).fixedSize()
            .disabled(status?.blocker != nil)
        }
      }.frame(minWidth: 124, alignment: .trailing)
      BlitzActionMenu(label: L10n.format("More actions for %@", entry.target.title)) {
        Button(L10n.tr("Show in Finder")) { reveal(entry.target.path) }
        Button(L10n.tr("Copy path")) {
          Pasteboard.copy(entry.target.path)
        }
      }
    }.padding(.horizontal, 16).padding(.vertical, 10)
  }

  private func location(_ entry: RemovedEntry) -> String {
    let home = NSHomeDirectory()
    let path = entry.target.path
    return path.hasPrefix(home) ? "~" + path.dropFirst(home.count) : path
  }

  private func history(_ entry: RemovedEntry) -> String {
    let times =
      entry.removals == 1
      ? L10n.tr("Removed once") : L10n.format("Removed %d×", entry.removals)
    let last = L10n.formattedDate(
      entry.lastRemovedAt, .dateTime.month(.abbreviated).day(), language: localization.language)
    let freed =
      entry.freedBytes > 0 ? L10n.format(" · %@ freed", ByteText.full(entry.freedBytes)) : ""
    return L10n.format("%@ · last %@", times, last) + freed
  }

  private func symbol(_ recipe: RegrowRecipe) -> String {
    switch recipe {
    case .folder: "hammer"
    case .dependencies: "shippingbox"
    case .pnpmPrune: "archivebox"
    }
  }

  private func reveal(_ path: String) {
    Finder.reveal(
      FileManager.default.fileExists(atPath: path)
        ? path : URL(fileURLWithPath: path).deletingLastPathComponent().path)
  }
}

extension [RemovedEntry] {
  @MainActor func confirmation(
    _ model: RepeatCleanupModel, language: AppLanguage = L10n.currentLanguage
  ) -> (title: String, message: String) {
    let dependencies = contains { $0.target.recipe == .dependencies }
    let prune = contains { $0.target.recipe == .pnpmPrune }
    let title =
      count == 1
      ? (first?.target.recipe == .pnpmPrune
        ? L10n.tr("Prune the pnpm store?", language: language)
        : L10n.format(
          "Remove %@ again?", first?.target.title ?? L10n.tr("folder", language: language),
          language: language))
      : L10n.format("Remove %d folders again?", count, language: language)
    let rows = map { entry in
      let size =
        model.statuses[entry.id]?.bytes.map(ByteText.full)
        ?? L10n.tr("Not measured", language: language)
      let value =
        entry.target.recipe == .pnpmPrune
        ? L10n.format("%@ in store", size, language: language) : size
      return "\(entry.target.path) · \(value)"
    }
    var notes = [
      L10n.tr(
        "Each folder is checked again for running builds before removal.", language: language)
    ]
    if dependencies {
      notes.append(
        L10n.tr(
          "Removed dependencies must be reinstalled before the next run.", language: language))
    }
    if prune {
      notes.append(
        L10n.tr("pnpm removes only unused packages from its store.", language: language))
    }
    return (title, rows.joined(separator: "\n") + "\n\n" + notes.joined(separator: " "))

  }
}

struct RemovalLogView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var history: CleanupOverviewModel
  @State private var showsAll = false

  private static let rowLimit = 12

  var body: some View {
    let wins = history.ledger.wins
    let rows = showsAll ? wins : Array(wins.prefix(Self.rowLimit))
    BlitzStorageSection(
      title: "Removal log", symbol: "list.bullet.rectangle",
      detail: wins.isEmpty
        ? L10n.tr("Nothing removed yet")
        : L10n.format("%d removals measured on this Mac", wins.count),
      trailing: wins.isEmpty ? nil : ByteText.full(history.ledger.internalGains),
      showsContent: true
    ) {
      VStack(spacing: 0) {
        ForEach(rows) { win in
          HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
              Text(win.title).font(BlitzType.rowTitle).lineLimit(1)
              Text(
                win.paths.count == 1
                  ? win.paths[0] : L10n.format("%d items", win.paths.count)
              )
              .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
              .lineLimit(1).truncationMode(.middle).help(win.paths.joined(separator: "\n"))
              .textSelection(.enabled)
            }.frame(maxWidth: .infinity, alignment: .leading)
            BlitzTrailingValue(
              value: (win.bytes ?? win.measuredGain).map(ByteText.full) ?? "—",
              detail: L10n.formattedDate(
                win.date, .dateTime.month(.abbreviated).day().hour().minute(),
                language: localization.language)
            ).frame(width: 120, alignment: .trailing)
          }.padding(.horizontal, 16).padding(.vertical, 9)
          if win.id != rows.last?.id { BlitzRowDivider(leading: 16) }
        }
        if wins.count > Self.rowLimit {
          BlitzRowDivider(leading: 16)
          BlitzShowAllButton(total: wins.count, noun: "removals", isExpanded: $showsAll)
            .padding(.vertical, 8)
        }
        if let error = history.historyError {
          BlitzStatusLine(text: error, tone: .warning).padding(12)
        }
      }
    }
  }
}
