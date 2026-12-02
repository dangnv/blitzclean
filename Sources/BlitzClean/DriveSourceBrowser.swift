import AppKit
import SwiftUI

struct DriveSourceBrowser: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: CleanupOverviewModel
  let blocked: Bool
  let onBrowseFolders: () -> Void
  @ObservedObject private var inventory = ConnectedDrivesModel.shared
  private var drives: [StorageDrive] { inventory.drives }

  private var roots: Set<String> { Set(model.reviewRoots) }
  private var allDrives: Bool { roots == Set(drives.flatMap(\.scanRoots)) }
  private var customFolder: String? {
    guard model.reviewRoots.count == 1, !allDrives,
      !drives.contains(where: { Set($0.scanRoots) == roots })
    else { return nil }
    return model.reviewRoots.first
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 12) {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 2) {
            BlitzChip(
              title: L10n.tr("All drives"), symbol: "square.stack.3d.up", isSelected: allDrives,
              action: { model.selectReviewRoots(drives.flatMap(\.scanRoots)) })
            ForEach(drives) { drive in
              BlitzChip(
                title: drive.name,
                symbol: drive.internalDisk ? "internaldrive" : "externaldrive",
                isSelected: roots == Set(drive.scanRoots),
                action: { model.selectReviewRoots(drive.scanRoots) })
            }
            BlitzChip(
              title: customFolder.map { PathName.last($0) }
                ?? L10n.tr("Folder…"),
              symbol: "folder", isSelected: customFolder != nil, action: chooseFolder)
          }.blitzChipGroup()
        }.fixedSize(horizontal: false, vertical: true).disabled(blocked)
        Spacer(minLength: 8)
        Button(model.isScanning ? L10n.tr("Stop scan") : L10n.tr("Scan again")) {
          if model.isScanning { model.cancelScan() } else { model.refresh() }
        }.blitzButton(.quiet).disabled(blocked).fixedSize()
        Button(L10n.tr("Browse folders"), systemImage: "folder", action: onBrowseFolders)
          .blitzButton(.secondary).fixedSize()
      }
      if let customFolder {
        Text(customFolder).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          .lineLimit(1).truncationMode(.middle).textSelection(.enabled)
      }
    }
    .task { inventory.refresh() }
  }

  private func chooseFolder() {
    guard let path = Finder.chooseFolder() else { return }
    model.selectReviewRoots([path])
  }

}
