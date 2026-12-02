import SwiftUI

/// Large videos, images, archives and folders in the user's own folders, each one click from the Trash.
struct LargeFilesView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: LargeFilesModel
  @ObservedObject var history: CleanupOverviewModel
  let onSearchDrives: () -> Void
  @State private var showsAll = false
  private static let limit = 8

  var body: some View {
    let items = model.visibleItems
    BlitzStorageSection(
      title: "Large personal files", symbol: "film.stack", detail: detail,
      trailing: model.items.isEmpty ? nil : ByteText.full(model.totalBytes), showsContent: true
    ) {
      VStack(alignment: .leading, spacing: 12) {
        HStack(spacing: 12) {
          BlitzSegmentedPicker(
            title: L10n.tr("File type"),
            options: LargeFileKind.allCases.filter { $0 == .all || model.count($0) > 0 },
            selection: $model.filter, label: { "\(L10n.tr($0.rawValue)) \(model.count($0))" }
          ).frame(maxWidth: 520)
          Spacer(minLength: 8)
          if model.isScanning { ProgressView().controlSize(.small) }
          Button(L10n.tr("Search every drive"), action: onSearchDrives).blitzButton(.quiet)
            .controlSize(.small).fixedSize()
            .help(L10n.tr("Rank the largest files across all drives in Storage → Browse"))
        }
        if let message = model.message {
          HStack(spacing: 8) {
            BlitzStatusLine(text: message, tone: .working)
            if model.canUndo {
              Button(L10n.tr("Undo")) { model.undo() }.blitzButton(.secondary).controlSize(.small)
            }
          }
        }
        Text(
          L10n.tr(
            "Files over 50 MB and folders over 300 MB in Downloads, Desktop, Documents, Movies, Pictures and Music. Git projects and apps are left out."
          )
        ).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          .fixedSize(horizontal: false, vertical: true)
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
    }
    .task { model.scanIfNeeded() }
  }

  private var detail: String {
    if model.scannedAt == nil { return L10n.tr("Measuring your folders…") }
    let partial = model.limited ? L10n.tr(" · some folders not fully read") : ""
    if model.items.isEmpty { return L10n.tr("Nothing large in your folders") + partial }
    return L10n.format("%d videos, images, archives and folders", model.items.count) + partial
  }

  private func row(_ item: LargeFileItem) -> some View {
    HStack(spacing: 12) {
      ApplicationIcon(
        source: .file(item.path), size: 28, fallback: item.kind == .folders ? "folder" : "doc")
      VStack(alignment: .leading, spacing: 2) {
        Text(item.name).font(BlitzType.rowTitle).lineLimit(1).truncationMode(.middle)
        Text(caption(item)).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          .lineLimit(1).truncationMode(.middle)
      }
      Spacer(minLength: 12)
      BlitzTrailingValue(value: ByteText.full(item.bytes), detail: nil)
      Group {
        if model.moving.contains(item.path) {
          ProgressView().controlSize(.small)
        } else {
          Button(L10n.tr("Move to Trash")) { model.trash(item, history: history) }
            .blitzButton(.secondary).controlSize(.small).fixedSize()
            .help(L10n.tr("Checks the item is unchanged and not open, then moves it to the Trash"))
        }
      }.frame(minWidth: 112, alignment: .trailing)
      BlitzActionMenu(label: L10n.format("More actions for %@", item.name)) {
        Button(L10n.tr("Show in Finder")) { Finder.reveal(item.path) }
        Button(L10n.tr("Copy path")) { Pasteboard.copy(item.path) }
      }
    }.blitzRow()
  }

  private func caption(_ item: LargeFileItem) -> String {
    let home = FileManager.default.homeDirectoryForCurrentUser.path
    let parent = URL(fileURLWithPath: item.path).deletingLastPathComponent().path
    let location = parent.hasPrefix(home) ? "~" + parent.dropFirst(home.count) : parent
    let kind: String =
      switch item.kind {
      case .folders: L10n.tr("Folder")
      case .videos: L10n.tr("Video")
      case .images: L10n.tr("Image")
      case .archives: L10n.tr("Archive")
      case .all, .other: L10n.tr("File")
      }
    let date =
      item.modifiedAt == .distantPast
      ? ""
      : L10n.format(
        " · changed %@",
        L10n.formattedDate(
          item.modifiedAt, .dateTime.month(.abbreviated).day().year(),
          language: localization.language))
    return "\(kind) · \(location)\(date)"
  }
}
