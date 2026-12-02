import SwiftUI

struct BackgroundLoadSection: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: BackgroundLoadModel
  let resources: [ResourceProcess]
  let onConfirm: (PendingProcessAction) -> Void
  var onRefresh: (() -> Void)? = nil

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      BlitzSectionHeader(title: L10n.tr("Background load"), count: model.findings.count) {
        Text(L10n.tr("Runs without anyone starting it")).font(BlitzType.caption)
          .foregroundStyle(BlitzUI.tertiaryText)
      }
      if let message = model.message {
        Text(message).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
      }
      VStack(spacing: 0) {
        if model.findings.isEmpty {
          BlitzEmptyRow(
            text: model.scannedAt == nil
              ? L10n.tr("Checking what runs in the background…") : L10n.tr("Nothing found"),
            isLoading: model.scannedAt == nil)
        }
        ForEach(model.findings) { finding in
          row(finding)
          if finding.id != model.findings.last?.id { BlitzRowDivider(leading: 56) }
        }
      }.blitzTable()
    }
    .task(id: "\(resources.count)|\(localization.language.rawValue)") {
      model.scan(resources, language: localization.language)
    }
  }

  private func row(_ finding: BackgroundFinding) -> some View {
    HStack(spacing: 12) {
      BlitzIconTile(
        symbol: finding.kind.symbol,
        tone: finding.kind == .failingJob || finding.kind == .memoryCleaner ? .warning : .muted,
        size: 28)
      VStack(alignment: .leading, spacing: 2) {
        Text(finding.title).font(BlitzType.rowTitle).lineLimit(1).truncationMode(.middle)
        Text(finding.detail).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          .lineLimit(1).truncationMode(.middle)
      }.frame(maxWidth: .infinity, alignment: .leading)
        .help("\(finding.title)\n\(finding.detail)")
      BlitzTrailingValue(value: finding.value ?? "", detail: nil)
        .frame(width: 80, alignment: .trailing)
      button(finding)
        .fixedSize(horizontal: true, vertical: false)
        .frame(minWidth: 108, alignment: .trailing)
    }.blitzRow()
  }

  @ViewBuilder private func button(_ finding: BackgroundFinding) -> some View {
    switch finding.action {
    case .turnOff(let service):
      let stopping = model.turningOffServices.contains(service.label)
      Button {
        onConfirm(
          .init(
            title: L10n.format("Turn off %@?", service.command),
            message:
              "\(service.command) · \(finding.value ?? L10n.tr("login service"))\n\n"
              + L10n.format(
                "It stops now and no longer starts at login. Its file moves to LaunchAgents/%@, so moving it back turns it on again.",
                BackgroundLoadActions.disabledFolder),
            confirmTitle: "Turn Off",
            confirmSymbol: "power",
            perform: { perform(finding) }))
      } label: {
        BlitzActionLabel(title: stopping ? "Stopping…" : "Turn Off", symbol: "power")
      }.blitzButton(.secondary).controlSize(.small).disabled(stopping)
    case .stopVM(let name):
      let stopping = model.stoppingVMs.contains(name)
      Button {
        onConfirm(
          .init(
            title: L10n.format("Stop Multipass VM %@?", name),
            message:
              "\(finding.title) · \(finding.value ?? "VM")\n\n"
              + L10n.format(
                "Runs multipass stop %@ to shut down the VM cleanly and release its memory. Your VM disk and files stay intact.",
                name),
            confirmTitle: "Stop VM",
            confirmSymbol: "stop.fill",
            perform: { perform(finding) }))
      } label: {
        BlitzActionLabel(title: stopping ? "Stopping…" : "Stop", symbol: "stop.fill")
      }.blitzButton(.secondary).controlSize(.small).disabled(stopping)
    case .excludeSpotlightCaches:
      Button {
        perform(finding)
      } label: {
        BlitzActionLabel(title: "Exclude")
      }.blitzButton(.secondary).controlSize(.small)
    case .quit:
      Button {
        perform(finding)
      } label: {
        BlitzActionLabel(title: "Quit")
      }.blitzButton(.secondary).controlSize(.small)
    case .reveal:
      Button(L10n.tr("Show Report")) { perform(finding) }
        .blitzButton(.quiet).controlSize(.small)
    case nil:
      EmptyView()
    }
  }

  private func perform(_ finding: BackgroundFinding) {
    guard let action = finding.action else { return }
    model.perform(
      .init(action: action, title: finding.title, resources: resources, onRefresh: onRefresh))
  }
}
