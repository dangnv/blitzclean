import SwiftUI

struct AuditPresentation {
  let progress: AuditProgress
  let recommendations: [AuditRecommendation]
  let cleanupResult: AuditCleanupResult?
  let isCleaning: Bool
  let cleaningCompleted: Int
  let cleaningTotal: Int
  let isMutating: Bool
  let historyError: String?

  func isDisabled(_ action: AuditAction) -> Bool {
    action == .cleanCaches && (progress.results[.caches] == nil || isMutating)
  }

  var isQuiet: Bool {
    progress.completedAt != nil && recommendations.isEmpty && !isCleaning && cleanupResult == nil
  }

  var title: String { localizedTitle(in: .en) }

  func localizedTitle(in language: AppLanguage) -> String {
    if isCleaning { return L10n.tr("Cleaning eligible caches", language: language) }
    if progress.isRunning { return L10n.tr("Checking your Mac", language: language) }
    if progress.startedAt == nil { return L10n.tr("Ready for a checkup", language: language) }
    if !recommendations.isEmpty {
      return recommendations.count == 1
        ? L10n.tr("1 thing worth doing", language: language)
        : L10n.format("%d things worth doing", recommendations.count, language: language)
    }
    if let cleanupResult, cleanupResult.outcome.skippedCount > 0 {
      return L10n.tr("Some caches were kept", language: language)
    }
    return progress.warnings.isEmpty
      ? L10n.tr("Nothing worth cleaning right now", language: language)
      : L10n.tr("No actions in the checked locations", language: language)
  }

  var detail: String { localizedDetail(in: .en) }

  func localizedDetail(in language: AppLanguage) -> String {
    if isCleaning {
      return L10n.format(
        "%d of %d caches checked before removal", cleaningCompleted, cleaningTotal,
        language: language)
    }
    if progress.isRunning {
      return L10n.tr("Findings appear as each check finishes.", language: language)
    }
    if progress.startedAt == nil {
      return L10n.tr(
        "Finds what you can remove and what is slowing your Mac. Nothing changes until you choose.",
        language: language)
    }
    if !progress.warnings.isEmpty {
      return L10n.tr("Some items were kept or could not be fully checked.", language: language)
    }
    return recommendations.isEmpty
      ? L10n.tr("Checked rebuildable storage and current app activity.", language: language)
      : L10n.tr("Nothing is removed until you choose.", language: language)
  }
}

extension AuditPresentation {
  var rewardTotal: UInt64 { recommendations.reduce(0) { $0 + ($1.reward ?? 0) } }

  var isBusy: Bool { progress.isRunning || isCleaning }
}

extension AuditCheck {
  var symbol: String {
    switch self {
    case .resources: "memorychip"
    case .caches: "archivebox"
    case .oldFiles: "clock.arrow.circlepath"
    case .projects: "folder"
    case .docker: "shippingbox"
    case .apps: "waveform.path.ecg"
    }
  }

}

extension AuditRecommendation {
  var tone: BlitzStatusTone {
    switch id {
    case "pressure", "sessions": .warning
    case "recovery": .critical
    default: .muted
    }
  }
}

struct OverviewCleanCard: View {
  @ObservedObject private var localization = AppLocalization.shared
  let presentation: AuditPresentation
  let onCheck: () -> Void
  let onAction: (AuditAction) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var showsAll = false
  @State private var showsChecks = false
  @State private var showsCleanupDetails = false

  private var visible: [AuditRecommendation] {
    showsAll ? presentation.recommendations : Array(presentation.recommendations.prefix(3))
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 24) {
      hero
      if let result = presentation.cleanupResult { cleanupResult(result) }
      if !visible.isEmpty { moves }
      if let error = presentation.historyError { BlitzStatusLine(text: error, tone: .warning) }
    }
    .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: visible.map(\.id))
  }

  // MARK: Hero

  private var hero: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .center, spacing: 14) {
        BlitzIconTile(symbol: "stethoscope", tone: .muted, size: 36)
        VStack(alignment: .leading, spacing: 3) {
          headline
          Text(detailLine).font(BlitzType.body).foregroundStyle(BlitzUI.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, alignment: .leading)
        HStack(spacing: 8) {
          Button(action: onCheck) {
            Text(
              presentation.progress.startedAt == nil
                ? L10n.tr("Check my Mac") : L10n.tr("Check again"))
          }
          .blitzButton(.secondary)
          .controlSize(.small).fixedSize()
          .disabled(presentation.isBusy || presentation.isMutating)
          .help(L10n.tr("Audit only. Nothing is removed or stopped by this check."))
          if presentation.progress.startedAt != nil {
            Button(showsChecks ? L10n.tr("Hide details") : L10n.tr("Check details")) {
              withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { showsChecks.toggle() }
            }.blitzButton(.quiet).controlSize(.small).fixedSize()
          }
        }
      }.padding(16)
      if presentation.isCleaning {
        progressBar(
          completed: presentation.cleaningCompleted, total: presentation.cleaningTotal,
          label: L10n.tr("caches checked")
        ).padding(.horizontal, 16).padding(.bottom, 16)
      } else if presentation.progress.isRunning {
        progressBar(
          completed: presentation.progress.results.count, total: AuditCheck.allCases.count,
          label: L10n.tr("checks finished")
        ).padding(.horizontal, 16).padding(.bottom, 16)
      }
      if showsChecks {
        checkDetails.padding(.horizontal, 16).padding(.bottom, 16)
          .transition(.opacity.combined(with: .move(edge: .top)))
      }
    }
    .blitzCard(padding: 0)
  }

  private var detailLine: String {
    let lang = localization.language
    let base = presentation.localizedDetail(in: lang)
    guard let date = presentation.progress.completedAt, !presentation.isBusy else {
      return base
    }
    return L10n.format(
      "Checked at %@. %@", L10n.formattedDate(date, .dateTime.hour().minute(), language: lang),
      base, language: lang)
  }

  @ViewBuilder private var headline: some View {
    let reward = presentation.rewardTotal
    if reward > 0, !presentation.isBusy {
      HStack(alignment: .firstTextBaseline, spacing: 8) {
        Text(L10n.format("Up to %@ to reclaim", ByteText.compact(reward))).font(
          .system(size: 15, weight: .semibold)
        ).monospacedDigit().contentTransition(.numericText())
      }.lineLimit(1)
        .accessibilityElement(children: .combine)
    } else {
      Text(presentation.localizedTitle(in: localization.language))
        .font(.system(size: 15, weight: .semibold))
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  private func progressBar(completed: Int, total: Int, label: String) -> some View {
    let ratio = Double(completed) / Double(max(1, total))
    return GeometryReader { proxy in
      ZStack(alignment: .leading) {
        Capsule().fill(BlitzUI.mint.opacity(0.12))
        Capsule().fill(BlitzUI.mint).frame(width: max(8, proxy.size.width * ratio))
      }
    }.frame(height: 6)
      .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: ratio)
      .accessibilityLabel(L10n.format("%d of %d %@", completed, total, label))
  }

  private var checkDetails: some View {
    VStack(alignment: .leading, spacing: 0) {
      ForEach(AuditCheck.allCases, id: \.self) { check in
        VStack(alignment: .leading, spacing: 4) {
          HStack {
            Label(
              L10n.tr(check.rawValue, language: localization.language), systemImage: check.symbol
            ).font(BlitzType.label)
            Spacer()
            Text(presentation.progress.status(for: check, language: localization.language))
              .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          }
          if let warnings = presentation.progress.results[check], !warnings.isEmpty {
            ForEach(Array(warnings.enumerated()), id: \.offset) { _, warning in
              Text(warning).font(BlitzType.caption).foregroundStyle(BlitzUI.warning)
                .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            }
          }
        }.padding(.vertical, 8)
        if check != AuditCheck.allCases.last { BlitzRowDivider(leading: 0) }
      }
    }
  }

  // MARK: Moves

  private var moves: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .firstTextBaseline, spacing: 8) {
        Text(L10n.tr("Next moves")).font(BlitzType.headline)
        Text("\(presentation.recommendations.count)").font(BlitzType.caption).monospacedDigit()
          .foregroundStyle(BlitzUI.tertiaryText)
        Spacer(minLength: 8)
        Text(
          presentation.progress.isRunning
            ? L10n.tr("Ready actions are available now")
            : L10n.tr("Estimates · nothing changes until you choose")
        )
        .font(BlitzType.caption).foregroundStyle(BlitzUI.tertiaryText)
      }
      VStack(spacing: 0) {
        ForEach(visible) { recommendation in
          recommendationRow(recommendation)
            .transition(
              .asymmetric(
                insertion: .opacity.combined(with: .offset(y: 10)), removal: .opacity))
          if recommendation.id != visible.last?.id { BlitzRowDivider(leading: 64) }
        }
      }.blitzTable()
      if presentation.recommendations.count > 3 {
        BlitzShowAllButton(
          total: presentation.recommendations.count, noun: "findings", isExpanded: $showsAll)
      }
    }
  }

  private func recommendationRow(_ recommendation: AuditRecommendation) -> some View {
    let primary = isPrimary(recommendation)
    return HStack(spacing: 14) {
      BlitzIconTile(symbol: recommendation.symbol, tone: recommendation.tone, size: 34)
      VStack(alignment: .leading, spacing: 4) {
        Text(recommendation.title).font(BlitzType.rowTitle).monospacedDigit().lineLimit(1)
        Text(recommendation.detail).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
          .fixedSize(horizontal: false, vertical: true)
      }.frame(maxWidth: .infinity, alignment: .leading)
      Button(recommendation.actionTitle) { onAction(recommendation.action) }
        .blitzButton(primary ? .accent : .secondary)
        .controlSize(.regular).fixedSize()
        .disabled(presentation.isDisabled(recommendation.action))
    }
    .padding(.vertical, 4)
    .blitzRow()
  }

  private func isPrimary(_ recommendation: AuditRecommendation) -> Bool {
    let primary = visible.first { $0.action == .cleanCaches } ?? visible.first
    return primary?.id == recommendation.id
  }

  // MARK: Cleanup result

  private func cleanupResult(_ result: AuditCleanupResult) -> some View {
    let removed = result.outcome.removedCount > 0
    let tint = removed ? BlitzUI.mint : BlitzUI.warning
    return VStack(alignment: .leading, spacing: 12) {
      VStack(alignment: .leading, spacing: 2) {
        if removed {
          Text(L10n.format("%@ removed", ByteText.full(result.outcome.removedBytes))).font(
            BlitzType.displayNumber
          )
          .foregroundStyle(BlitzUI.mint)
          Text(L10n.tr("From eligible caches")).font(BlitzType.callout)
            .foregroundStyle(BlitzUI.secondaryText)
        } else {
          Text(L10n.tr("No caches were removed")).font(BlitzType.title)
        }
      }
      if let gain = result.outcome.availableGain {
        Text(
          gain > 0
            ? L10n.format(
              "Disk space increased by %@. Other disk activity affects this reading.",
              ByteText.full(gain))
            : L10n.tr(
              "No increase in available disk space was measured. Other activity affects this reading."
            )
        )
        .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
      }
      if result.outcome.skippedCount > 0 {
        Text(
          L10n.format(
            "%d kept after rechecking; see the reasons below.", result.outcome.skippedCount)
        )
        .font(BlitzType.caption).foregroundStyle(BlitzUI.warning)
      }
      if !result.notes.isEmpty {
        Button(
          showsCleanupDetails ? L10n.tr("Hide skipped items") : L10n.tr("Why items were kept")
        ) {
          showsCleanupDetails.toggle()
        }.blitzButton(.quiet).controlSize(.small)
        if showsCleanupDetails {
          ForEach(Array(result.notes.enumerated()), id: \.offset) { _, note in
            Text(note).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
              .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
          }
        }
      }
      Text(
        result.outcome.availableGain == nil
          ? L10n.tr("Disk-space change could not be measured.")
          : L10n.format(
            "%@ · Disk space checked again after cleanup",
            L10n.formattedDate(
              result.date, .dateTime.hour().minute(), language: localization.language))
      )
      .font(BlitzType.caption).foregroundStyle(BlitzUI.tertiaryText)
    }
    .frame(maxWidth: .infinity, alignment: .leading).padding(24)
    .blitzSurface()
    .overlay { BlitzCelebration(trigger: removed ? result.date : nil) }
  }
}

/// Status of the five checks, which run in parallel: a spinner while running, then a mark.
