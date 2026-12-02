import SwiftUI

struct AIAdvisorView: View {
  @ObservedObject private var localization = AppLocalization.shared
  @ObservedObject var model: AIAdvisorModel
  @ObservedObject var monitor: SystemMonitor
  @ObservedObject var memory: MemoryRescueModel
  @ObservedObject var processes: DevProcessModel

  @State private var showProviderSettings = false
  @State private var showSnapshotPreview = false
  @State private var pending: PendingProcessAction?

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        headerCard
        if showProviderSettings {
          providerSettingsCard
        }
        promptCard
        if let error = model.errorMessage {
          errorCard(error)
        }
        if model.isDiagnosing {
          diagnosingCard
        } else if let text = model.diagnosisText {
          diagnosisCard(text)
          if !model.actions.isEmpty {
            actionsSection
          }
        }
        if showSnapshotPreview, let snapshot = model.lastSnapshot {
          snapshotCard(snapshot)
        }
      }.padding(BlitzUI.pagePadding)
    }
    .onChange(of: model.diagnosisGeneration) { _, _ in pending = nil }
    .onChange(of: model.isDiagnosing) { _, diagnosing in
      if diagnosing { pending = nil }
    }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      if let action = pending {
        BlitzConfirmation(
          title: action.title, message: action.message, confirmTitle: action.confirmTitle,
          confirmSymbol: action.confirmSymbol,
          onConfirm: {
            pending = nil
            action.perform()
          }, onCancel: { pending = nil })
      }
    }
  }

  private var headerCard: some View {
    HStack(alignment: .center, spacing: 14) {
      BlitzIconTile(symbol: "sparkles", tone: model.isDiagnosing ? .working : .good, size: 36)
      VStack(alignment: .leading, spacing: 3) {
        Text(L10n.tr("On-demand AI Diagnosis")).font(BlitzType.headline)
        Text(
          L10n.tr(
            "Runs only when you click Diagnose. Sends a sanitized summary (no env vars or secrets) and never executes actions without your confirmation."
          )
        )
        .font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
        .fixedSize(horizontal: false, vertical: true)
      }
      Spacer(minLength: 12)
      Button(showProviderSettings ? L10n.tr("Hide Provider") : providerSummary) {
        showProviderSettings.toggle()
      }.blitzButton(.secondary).controlSize(.small)
    }.blitzCard(padding: 16)
  }

  private var providerSummary: String {
    switch model.config.provider {
    case .localCLI: model.config.cliTool.title
    default: model.config.provider.localizedTitle
    }
  }

  private var providerSettingsCard: some View {
    VStack(alignment: .leading, spacing: 14) {
      BlitzGroupLabel(title: L10n.tr("AI Provider"))
      BlitzSegmentedPicker(
        title: L10n.tr("Provider"), options: AIAdvisorProvider.allCases,
        selection: Binding(
          get: { model.config.provider },
          set: { model.updateProvider($0) }),
        label: { $0.localizedTitle }
      )

      if model.config.provider == .localCLI {
        let installed = AIAdvisorCLITool.installedTools()
        HStack(spacing: 12) {
          Text(L10n.tr("Installed CLI")).font(BlitzType.caption)
            .foregroundStyle(BlitzUI.secondaryText)
          BlitzSegmentedPicker(
            title: "CLI Tool", options: AIAdvisorCLITool.allCases,
            selection: Binding(
              get: { model.config.cliTool },
              set: {
                model.config.cliTool = $0
                model.saveConfig()
              }),
            label: { $0.title }
          ).frame(maxWidth: 320)
          Spacer()
          if installed.contains(model.config.cliTool) {
            BlitzStatusBadge(title: L10n.tr("Ready"), tone: .good)
          } else {
            BlitzStatusBadge(title: L10n.tr("Not found"), tone: .warning)
          }
        }
        Text(
          L10n.tr(
            "Uses your already-authenticated CLI in an isolated read-only mode (no separate API key). The CLI still sends the sanitized snapshot to its remote AI provider."
          )
        ).font(BlitzType.caption).foregroundStyle(BlitzUI.tertiaryText)
      } else {
        VStack(alignment: .leading, spacing: 10) {
          HStack(spacing: 10) {
            Text(L10n.tr("Base URL")).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
              .frame(width: 72, alignment: .leading)
            TextField(model.config.provider.defaultBaseURL, text: $model.config.baseURL)
              .textFieldStyle(.roundedBorder)
              .onSubmit { model.saveConfig() }
          }
          HStack(spacing: 10) {
            Text(L10n.tr("Model")).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
              .frame(width: 72, alignment: .leading)
            TextField(model.config.provider.defaultModel, text: $model.config.model)
              .textFieldStyle(.roundedBorder)
              .onSubmit { model.saveConfig() }
          }
          HStack(spacing: 10) {
            Text(L10n.tr("API Key")).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
              .frame(width: 72, alignment: .leading)
            SecureField(L10n.tr("Stored securely in macOS Keychain"), text: $model.config.apiKey)
              .textFieldStyle(.roundedBorder)
              .onSubmit { model.saveConfig() }
            Button(L10n.tr("Save")) { model.saveConfig() }.blitzButton(.secondary)
              .controlSize(.small)
          }
        }
      }
    }.blitzCard(padding: 16)
  }

  private var promptCard: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 10) {
        TextField(
          L10n.tr("Ask why your Mac is slow, or what is safe to stop…"), text: $model.question
        )
        .textFieldStyle(.roundedBorder)
        .onSubmit { runDiagnosis(nil) }

        Button {
          runDiagnosis(nil)
        } label: {
          BlitzActionLabel(title: model.isDiagnosing ? "Diagnosing…" : "Diagnose")
        }
        .blitzButton(.accent)
        .disabled(!model.canStartDiagnosis)
      }

      HStack(spacing: 8) {
        ForEach(AIAdvisorModel.quickPrompts, id: \.self) { prompt in
          Button(shortPrompt(prompt)) {
            runDiagnosis(L10n.tr(prompt))
          }
          .blitzButton(.secondary)
          .controlSize(.small)
          .disabled(!model.canStartDiagnosis)
        }
        Spacer()
        if model.lastSnapshot != nil {
          Button(showSnapshotPreview ? L10n.tr("Hide Snapshot") : L10n.tr("Inspect Snapshot")) {
            showSnapshotPreview.toggle()
          }.blitzButton(.quiet).controlSize(.small)
        }
      }
    }.blitzCard(padding: 16)
  }

  private var diagnosingCard: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(L10n.format("Collecting live vitals and analyzing with %@…", providerSummary))
        .font(BlitzType.callout).foregroundStyle(BlitzUI.supportingText)
      BlitzProgressBar(fraction: nil, height: 6)
    }.blitzCard(padding: 16)
  }

  private func errorCard(_ message: String) -> some View {
    HStack(spacing: 12) {
      BlitzIconTile(symbol: "exclamationmark.triangle", tone: .warning, size: 28)
      Text(message).font(BlitzType.caption).foregroundStyle(BlitzUI.primaryText)
        .textSelection(.enabled)
    }.blitzCard(padding: 14)
  }

  private func diagnosisCard(_ text: String) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        BlitzGroupLabel(title: L10n.tr("Diagnosis"))
        Spacer()
        if let at = model.lastDiagnosedAt {
          Text(at, format: .dateTime.hour().minute().second())
            .font(BlitzType.caption).foregroundStyle(BlitzUI.tertiaryText).monospacedDigit()
        }
      }
      Text(text)
        .font(BlitzType.body)
        .foregroundStyle(BlitzUI.primaryText)
        .textSelection(.enabled)
        .fixedSize(horizontal: false, vertical: true)
    }.blitzCard(padding: 16)
  }

  private var actionsSection: some View {
    VStack(alignment: .leading, spacing: 10) {
      BlitzSectionHeader(
        title: L10n.tr("Proposed actions (requires confirmation)"), count: model.actions.count
      ) {
        Text(L10n.tr("All actions route through BlitzClean safety checks")).font(BlitzType.caption)
          .foregroundStyle(BlitzUI.tertiaryText)
      }
      VStack(spacing: 0) {
        ForEach(model.actions) { action in
          actionRow(action)
          if action.id != model.actions.last?.id { BlitzRowDivider(leading: 56) }
        }
      }.blitzTable()
    }
  }

  private func actionRow(_ action: AIAdvisorAction) -> some View {
    let outcome = model.outcomes[action.id]
    let busy = model.executingActionIDs.contains(action.id)
    return HStack(spacing: 12) {
      BlitzIconTile(symbol: action.kind.symbol, tone: action.risk.tone, size: 28)
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 8) {
          Text(action.title).font(BlitzType.rowTitle).lineLimit(1).truncationMode(.middle)
          BlitzStatusBadge(title: action.risk.label, tone: action.risk.tone)
        }
        if !action.reason.isEmpty {
          Text(action.reason).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
            .lineLimit(2)
        }
        if let outcome {
          Text(outcome.message).font(BlitzType.caption)
            .foregroundStyle(outcome.succeeded ? BlitzUI.mint : BlitzUI.warning)
            .lineLimit(2)
        }
      }.frame(maxWidth: .infinity, alignment: .leading)

      if let outcome, outcome.succeeded {
        BlitzStatusBadge(title: L10n.tr("Done"), tone: .good)
      } else {
        Button {
          let generation = model.diagnosisGeneration
          let detailNote: String =
            if action.kind == .shutdownSimulators, !model.bootedSimulators.isEmpty {
              L10n.format(
                "Devices: %@.",
                model.bootedSimulators.map { "\($0.name) (\($0.runtime))" }
                  .joined(separator: ", "))
            } else if !action.reason.isEmpty {
              action.reason
            } else {
              L10n.tr("Runs through BlitzClean's identity-verified executor.")
            }
          pending = .init(
            title: "\(action.title)?",
            message: "\(action.title) · \(action.risk.label)\n\n\(detailNote)",
            confirmTitle: action.kind.canonicalButtonTitle,
            confirmSymbol: action.kind.symbol,
            perform: {
              model.execute(
                action, expectedGeneration: generation,
                memory: memory, processes: processes, monitor: monitor)
            })
        } label: {
          BlitzActionLabel(
            title: busy ? "Running…" : action.kind.canonicalButtonTitle,
            symbol: busy ? nil : action.kind.symbol)
        }
        .blitzButton(action.risk == .safe ? .secondary : .emphasized)
        .controlSize(.small)
        .disabled(busy || model.isDiagnosing)
      }
    }.blitzRow()
  }

  private func snapshotCard(_ snapshot: String) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      BlitzGroupLabel(title: L10n.tr("Sanitized Snapshot Sent to AI"))
      Text(snapshot)
        .font(.system(.caption, design: .monospaced))
        .foregroundStyle(BlitzUI.secondaryText)
        .textSelection(.enabled)
        .fixedSize(horizontal: false, vertical: true)
    }.blitzCard(padding: 14)
  }

  private func runDiagnosis(_ prompt: String?) {
    model.diagnose(prompt: prompt, monitor: monitor, memory: memory, processes: processes)
  }

  private func shortPrompt(_ prompt: String) -> String {
    if prompt.hasPrefix("Why is my Mac") { return L10n.tr("Why is my Mac slow?") }
    if prompt.hasPrefix("Give me a safe") { return L10n.tr("Safe RAM cleanup") }
    return L10n.tr("Audit VMs & background")
  }
}
