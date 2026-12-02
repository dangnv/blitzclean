import AppKit
import Foundation
import SwiftUI
import Testing

@testable import BlitzClean

@Suite("Localization: EN primary + VI + Auto-detect")
struct LocalizationTests {
  @Test("AppLanguage.detect matches BCP-47 preferred languages and falls back to English")
  func autoDetectsPreferredLanguage() {
    #expect(AppLanguage.detect(preferredLanguages: ["vi-VN", "en-US"]) == .vi)
    #expect(AppLanguage.detect(preferredLanguages: ["vi_VN"]) == .vi)
    #expect(AppLanguage.detect(preferredLanguages: ["VI"]) == .vi)
    // Primary language English with Vietnam region stays English.
    #expect(AppLanguage.detect(preferredLanguages: ["en-VN", "vi-VN"]) == .en)
    // First unsupported language falls through to next supported language.
    #expect(AppLanguage.detect(preferredLanguages: ["ja-JP", "vi-VN", "en-US"]) == .vi)
    // No supported languages falls back to canonical English.
    #expect(AppLanguage.detect(preferredLanguages: ["fr-FR", "de-DE"]) == .en)
    #expect(AppLanguage.detect(preferredLanguages: []) == .en)
  }

  @Test("AppLocalization persists preference in isolated UserDefaults and switches live")
  @MainActor
  func localizationPreferencePersistence() throws {
    let suiteName = "blitzclean-l10n-test-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suiteName))
    defer { defaults.removePersistentDomain(forName: suiteName) }

    let controller = AppLocalization(
      defaults: defaults, preferredLanguages: { ["vi-VN", "en-US"] }, syncGlobal: false)
    #expect(controller.preference == .auto)
    #expect(controller.language == .vi)

    controller.preference = .en
    #expect(controller.language == .en)
    #expect(defaults.string(forKey: AppLocalization.storageKey) == "en")

    let reloaded = AppLocalization(
      defaults: defaults, preferredLanguages: { ["vi-VN", "en-US"] }, syncGlobal: false)
    #expect(reloaded.preference == .en)
    #expect(reloaded.language == .en)

    reloaded.preference = .auto
    #expect(reloaded.language == .vi)
  }

  @Test(
    "Vietnamese catalog has non-empty values and exact format-specifier parity with English keys")
  func vietnameseCatalogIntegrityAndPlaceholders() {
    let catalog = LocalizationCatalogVI.strings
    #expect(!catalog.isEmpty)

    func placeholders(in text: String) -> [String] {
      guard let regex = try? NSRegularExpression(pattern: #"%(?:\d+\$)?(?:lld|ld|d|@|f|u)"#) else {
        return []
      }
      let ns = text as NSString
      return regex.matches(in: text, range: NSRange(location: 0, length: ns.length)).map {
        ns.substring(with: $0.range)
      }
    }

    for (englishKey, viValue) in catalog {
      #expect(!englishKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      #expect(!viValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      #expect(
        placeholders(in: englishKey) == placeholders(in: viValue),
        "Placeholder mismatch for key: \(englishKey) -> \(viValue)")
    }

    // Fallback behavior: unknown key returns canonical English key; .en always returns key.
    #expect(L10n.tr("Untranslated sentinel key", language: .vi) == "Untranslated sentinel key")
    #expect(L10n.tr("Overview", language: .en) == "Overview")
    #expect(L10n.tr("Overview", language: .vi) == "Tổng quan")
    #expect(L10n.format("%@ free", "12 GB", language: .vi) == "Còn 12 GB")
  }

  @Test("SidebarInsights and AIAdvisorClient respect target language")
  func sidebarAndAIAdvisorLocalization() {
    let snapshot = SystemSnapshot(
      SystemSnapshotInput(
        diskAvailable: 120 * 1_024 * 1_024 * 1_024,
        diskTotal: 512 * 1_024 * 1_024 * 1_024,
        ramAvailable: 8 * 1_024 * 1_024 * 1_024,
        ramTotal: 32 * 1_024 * 1_024 * 1_024,
        memoryPressure: .normal,
        cpuUsage: 0.25,
        thermalStatus: .nominal,
        updatedAt: .now))
    let input = SidebarInsights.Input(
      snapshot: snapshot, memoryTone: .good, leads: .init(cpu: nil, memory: nil),
      pressure: .checking, recoveryCount: 0, projectProcesses: [], leftoverCount: 2)

    let enInsights = SidebarInsights.make(input, language: .en)
    let viInsights = SidebarInsights.make(input, language: .vi)
    #expect(enInsights[.projects]?.text == "2 leftovers")
    #expect(viInsights[.projects]?.text == "2 tiến trình sót")
    #expect(enInsights[.recovery]?.text == "All responding")
    #expect(viInsights[.recovery]?.text == "Hoạt động tốt")
    #expect(viInsights[.advisor]?.text == "Hỏi đáp theo yêu cầu")

    let enPrompt = AIAdvisorClient.effectiveSystemPrompt(for: .en)
    let viPrompt = AIAdvisorClient.effectiveSystemPrompt(for: .vi)
    #expect(enPrompt == AIAdvisorClient.systemPrompt)
    #expect(viPrompt.contains("Tiếng Việt"))
    #expect(viPrompt.contains("<action .../>"))
  }

  @Test("AppLocalization.refreshResolvedLanguage tracks system locale changes only in auto mode")
  @MainActor
  func refreshResolvedLanguageDynamicUpdates() throws {
    let suiteName = "blitzclean-l10n-refresh-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suiteName))
    defer { defaults.removePersistentDomain(forName: suiteName) }

    var systemLanguages = ["en-US"]
    let controller = AppLocalization(
      defaults: defaults, preferredLanguages: { systemLanguages }, syncGlobal: false)
    #expect(controller.language == .en)

    systemLanguages = ["vi-VN", "en-US"]
    controller.refreshResolvedLanguage()
    #expect(controller.language == .vi)

    controller.preference = .en
    #expect(controller.language == .en)
    controller.refreshResolvedLanguage()
    #expect(controller.language == .en)

    controller.preference = .auto
    #expect(controller.language == .vi)
    systemLanguages = ["en-GB"]
    controller.refreshResolvedLanguage()
    #expect(controller.language == .en)
  }

  @Test("BlitzActionLabel symbols, AIAdvisorAction, CPUText, and MenuBar values localize cleanly")
  @MainActor
  func actionSymbolsAndUnitLocalization() {
    #expect(BlitzActionLabel.symbol("Force Quit") == "xmark")
    #expect(BlitzActionLabel.symbol("Quit detached") == "xmark")
    #expect(BlitzActionLabel.symbol("Stop") == "stop.fill")
    #expect(BlitzActionLabel.symbol("Free 2 GB") == "sparkles")
    #expect(BlitzActionLabel.symbol("Smart Restart") == "arrow.clockwise")
    #expect(BlitzActionLabel.symbol("Turn Off") == "power")
    #expect(BlitzActionLabel.symbol("Exclude") == "magnifyingglass.circle")

    let expectedCores = (240.0 / 100.0).formatted(.number.precision(.fractionLength(1)))
    #expect(CPUText.cores(240, language: .en) == "\(expectedCores) cores")
    #expect(CPUText.cores(240, language: .vi) == "\(expectedCores) nhân")

    let gb: UInt64 = 1_000_000_000
    let snapshot = SystemSnapshot(
      SystemSnapshotInput(
        diskAvailable: 120 * gb,
        diskTotal: 512 * gb,
        ramAvailable: 8 * gb,
        ramTotal: 32 * gb,
        memoryPressure: .normal,
        cpuUsage: 0.25,
        thermalStatus: .nominal,
        updatedAt: .now))
    #expect(
      MenuBarMemoryDisplay.available.localizedMenuValue(snapshot, language: .en) == "8 GB free")
    #expect(
      MenuBarMemoryDisplay.available.localizedMenuValue(snapshot, language: .vi) == "Còn 8 GB")
    #expect(MenuBarMemoryDisplay.used.localizedMenuValue(snapshot, language: .vi) == "Dùng 24 GB")

    let previous = L10n.currentLanguage
    defer { L10n.setCurrentLanguage(previous) }
    L10n.setCurrentLanguage(.vi)
    let action = AIAdvisorAction(
      id: "test", kind: .smartRestart, target: "Google Chrome", pid: nil, risk: .safe,
      reason: "Leaking memory")
    #expect(action.kind.canonicalButtonTitle == "Smart Restart")
    #expect(action.kind.buttonTitle == "Khởi động lại an toàn")
    #expect(action.title == "Khởi động lại an toàn Google Chrome")
    #expect(action.risk.label == "AN TOÀN")
  }

  @Test("OverviewProblems, BackgroundLoad, and AIAdvisor errors localize cleanly in Vietnamese")
  @MainActor
  func overviewBackgroundAndAIAdvisorErrorLocalization() throws {
    let gb: UInt64 = 1_000_000_000
    let units = [
      DriveUnit(
        id: "18.4", title: "iOS 18.4", detail: "", group: .simulators, paths: ["/tmp/18.4"],
        removal: .simulatorRuntime, minimumAge: 0, bytes: 9 * gb, folders: 0, partial: false),
      DriveUnit(
        id: "26.5", title: "iOS 26.5", detail: "", group: .simulators, paths: ["/tmp/26.5"],
        removal: .simulatorRuntime, minimumAge: 0, bytes: 8 * gb, folders: 0, partial: false),
      DriveUnit(
        id: "npm", title: "npm", detail: "", group: .caches, paths: ["/tmp/npm"],
        removal: .deleteContents, minimumAge: 0, bytes: 3 * gb, folders: 0, partial: false),
    ]
    let overviewInput = OverviewProblems.Input(
      diskAvailable: 10 * gb, diskTotal: 500 * gb, units: units, protectedRuntimePaths: [],
      dependencyBytes: 2 * gb, oldFileBytes: 1 * gb, ramAvailable: 2 * gb, swapBytes: 2 * gb,
      memory: .warning, idle: [], largest: nil, detachedAgents: [],
      agents: AgentBudget(sessions: 4, memoryBytes: 8 * gb, room: 0, typicalBytes: 2 * gb, mix: []),
      runaway: nil, frozenApps: 2, restart: nil, stuckBuilds: [])

    let viProblems = OverviewProblems.make(overviewInput, language: .vi)
    let diskProblem = try #require(viProblems.first { $0.id == "disk" })
    #expect(diskProblem.title == "Ổ đĩa gần đầy")
    #expect(diskProblem.fixSymbol == "sparkles")
    #expect(diskProblem.fixTitle.contains("Giải phóng tới"))
    let appsProblem = try #require(viProblems.first { $0.id == "apps" })
    #expect(appsProblem.title == "Có 2 app bị treo")
    #expect(appsProblem.fixSymbol == "waveform.path.ecg")

    let service = LaunchService(
      label: "com.example.sync", plist: "/tmp/nonexistent-sync.plist", command: "syncd",
      keepAlive: true, runAtLoad: true, interval: 900, calendar: false)
    let viJob = try #require(
      BackgroundLoadRules.service(
        .init(service: service, state: .init(processID: nil, status: 127), memory: 0),
        language: .vi))
    #expect(viJob.detail.contains("15 phút"))
    #expect(viJob.detail.contains("không tìm thấy lệnh"))

    let invalidVM = BackgroundLoadActions.stopMultipassVMResult("../bad", language: .vi)
    #expect(!invalidVM.succeeded)
    #expect(invalidVM.message.contains("Tên máy ảo không hợp lệ"))

    let tempHome = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-l10n-bg-\(UUID().uuidString)")
    let gradleDir = tempHome.appendingPathComponent(".gradle")
    try FileManager.default.createDirectory(at: gradleDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempHome) }
    let spotlightResult = BackgroundLoadActions.excludeSpotlightCachesResult(
      [gradleDir.path], home: tempHome.path, language: .vi)
    #expect(spotlightResult.succeeded)
    #expect(spotlightResult.message.contains("Đã loại trừ khỏi Spotlight"))

    let viError = AIAdvisorError.missingAPIKey("OpenAI API").localizedDescription(in: .vi)
    #expect(viError.contains("API key"))
    #expect(viError.contains("chẩn đoán"))

    let advisor = AIAdvisorModel()
    let staleVI = try #require(advisor.staleExecutionReason(for: -1, language: .vi))
    #expect(staleVI.contains("chẩn đoán cũ"))
  }

  @Test(
    "All literal L10n call sites in Sources exist in Vietnamese catalog and privacy copy is accurate"
  )
  func allLiteralL10nCallSitesCoveredInCatalog() throws {
    let testsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    let sourcesDir =
      testsDir
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appendingPathComponent("Sources/BlitzClean")
    let files = try FileManager.default.contentsOfDirectory(
      at: sourcesDir, includingPropertiesForKeys: nil
    ).filter {
      $0.pathExtension == "swift" && $0.lastPathComponent != "LocalizationCatalogVI.swift"
    }

    let regex = try NSRegularExpression(pattern: #"L10n\.(?:tr|format)\(\s*"((?:[^"\\]|\\.)+)""#)
    let catalog = LocalizationCatalogVI.strings
    var missing: [String] = []
    for file in files {
      let text = try String(contentsOf: file, encoding: .utf8)
      let ns = text as NSString
      for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
        let rawKey = ns.substring(with: match.range(at: 1))
          .replacingOccurrences(of: "\\\"", with: "\"")
        if catalog[rawKey] == nil {
          missing.append("\(file.lastPathComponent): \(rawKey)")
        }
      }
    }
    #expect(missing.isEmpty, "Missing Vietnamese catalog keys: \(missing)")

    let privacyKey =
      "BlitzClean %@ by BlitzReels. Open source under MIT. Monitoring and cleanup stay on your Mac; optional AI diagnosis sends your question and a sanitized summary to your chosen provider."
    let privacyVI = try #require(catalog[privacyKey])
    #expect(privacyVI.contains("chẩn đoán AI"))
    #expect(!privacyVI.contains("luôn ở trên máy Mac"))

    // Inventory check: key enum surfaces have Vietnamese translations (excluding proper nouns/acronyms).
    let properNouns = Set(["CPU", "Docker", "OpenAI API", "Anthropic", "Gemini API"])
    for group in DriveGroup.allCases {
      if !properNouns.contains(group.title) {
        #expect(L10n.tr(group.title, language: .vi) != group.title, "Missing VI for \(group.title)")
      }
      #expect(
        L10n.tr(group.detail, language: .vi) != group.detail, "Missing VI for \(group.detail)")
    }
    for kind in PermissionKind.allCases {
      #expect(L10n.tr(kind.title, language: .vi) != kind.title)
    }
    for display in MenuBarMemoryDisplay.allCases {
      #expect(L10n.tr(display.label, language: .vi) != display.label)
    }
  }

  @Test("BackgroundLoadModel queues language change mid-scan and rejects stale-language results")
  @MainActor
  func backgroundLoadModelQueuesLanguageSwitchMidScan() async throws {
    actor Gate {
      private var enStartedContinuation: CheckedContinuation<Void, Never>?
      private var enStarted = false
      private var enReleaseContinuation: CheckedContinuation<Void, Never>?
      private var enReleased = false

      func markEnStartedAndWait() async {
        enStarted = true
        enStartedContinuation?.resume()
        enStartedContinuation = nil
        if !enReleased {
          await withCheckedContinuation { enReleaseContinuation = $0 }
        }
      }

      func waitUntilEnStarted() async {
        if !enStarted {
          await withCheckedContinuation { enStartedContinuation = $0 }
        }
      }

      func releaseEn() {
        enReleased = true
        enReleaseContinuation?.resume()
        enReleaseContinuation = nil
      }
    }

    let gate = Gate()
    let model = BackgroundLoadModel { _, language in
      if language == .en {
        await gate.markEnStartedAndWait()
        return [
          BackgroundFinding(
            id: "vm:1", kind: .virtualMachine, title: "Multipass VM · dev",
            detail: "Holds its memory until stopped", value: "2 GB", bytes: 2_000_000_000,
            action: .stopVM("dev"))
        ]
      }
      return [
        BackgroundFinding(
          id: "vm:1", kind: .virtualMachine, title: "Máy ảo Multipass · dev",
          detail: "Giữ cố định RAM tới khi dừng", value: "2 GB", bytes: 2_000_000_000,
          action: .stopVM("dev"))
      ]
    }

    model.scan([], language: .en)
    await gate.waitUntilEnStarted()

    // Switch language while .en scan is still in flight.
    model.scan([], language: .vi)
    await gate.releaseEn()

    for _ in 0..<40 where model.findings.first?.title != "Máy ảo Multipass · dev" {
      try await Task.sleep(for: .milliseconds(20))
    }
    #expect(model.findings.first?.title == "Máy ảo Multipass · dev")
    #expect(model.findings.first?.detail == "Giữ cố định RAM tới khi dừng")
  }

  @Test("SmartRestart, MeasuredResult, and DriveConfirmation localize all branches cleanly")
  func smartRestartMeasuredResultAndDriveConfirmationLocalization() {
    let before = ResourceReading(diskFree: 10_000_000_000, memoryFree: 4_000_000_000)
    let afterGain = ResourceReading(diskFree: 15_000_000_000, memoryFree: 6_000_000_000)
    let afterFlat = ResourceReading(diskFree: 10_000_000_000, memoryFree: 4_000_000_000)

    #expect(
      MeasuredResult.memory(.init(before: before, after: afterGain), language: .vi)
        .contains("RAM trống tăng từ"))
    #expect(
      MeasuredResult.memory(.init(before: before, after: afterFlat), language: .vi)
        .contains("RAM trống hiện vẫn là"))
    #expect(
      MeasuredResult.disk(.init(before: before, after: afterGain), language: .vi)
        .contains("Dung lượng trống tăng từ"))

    let events: [SmartRestart.Event] = [
      .chromeNotFound,
      .chromeAmbiguous(2),
      .chromeIdentityChanged,
      .chromeQuitTimedOut,
      .chromeLockCleanupFailed(["SingletonLock"]),
      .chromeRelaunchFailed,
      .chromeRestarted(before: before, after: afterGain),
      .appIdentityChanged("Zalo"),
      .appQuitRequestFailed("Zalo"),
      .appQuitTimedOut("Zalo"),
      .appRelaunchFailed("Zalo"),
      .appRestarted(name: "Zalo", before: before, after: afterGain),
    ]
    for event in events {
      let en = SmartRestart.formatMessage(event, language: .en)
      let vi = SmartRestart.formatMessage(event, language: .vi)
      #expect(!en.isEmpty)
      #expect(!vi.isEmpty)
      #expect(vi != en, "Expected Vietnamese translation for SmartRestart event \(event)")
    }

    let gb: UInt64 = 1_000_000_000
    let trashUnit = DriveUnit(
      id: "trash", title: "Trash", detail: "Deleted items", group: .trash, paths: ["/tmp/trash"],
      removal: .emptyTrash, minimumAge: 0, bytes: 2 * gb, folders: 0, partial: false)
    let trashVI = DriveConfirmation([trashUnit], language: .vi)
    #expect(trashVI.title == "Dọn sạch Thùng rác?")
    #expect(trashVI.confirmTitle == "Dọn Thùng rác")
    #expect(trashVI.confirmSymbol == "trash")

    let cacheUnits = [
      DriveUnit(
        id: "c1", title: "npm", detail: "Cache", group: .caches, paths: ["/tmp/c1"],
        removal: .deleteContents, minimumAge: 0, bytes: gb, folders: 0, partial: false),
      DriveUnit(
        id: "c2", title: "pip", detail: "Cache", group: .caches, paths: ["/tmp/c2"],
        removal: .deleteContents, minimumAge: 0, bytes: gb, folders: 0, partial: false),
    ]
    let bulkVI = DriveConfirmation(cacheUnits, language: .vi)
    #expect(bulkVI.title == "Xóa 2 mục cache?")
    #expect(bulkVI.message.contains("xóa vĩnh viễn"))
    #expect(bulkVI.confirmSymbol == "trash")
  }

  @Test("Mounted BlitzActionLabel and BlitzProcessButton re-render when language switches live")
  @MainActor
  func mountedSharedButtonsUpdateOnLiveLanguageSwitch() throws {
    let previousPref = AppLocalization.shared.preference
    defer { AppLocalization.shared.preference = previousPref }

    func capture(_ hosting: NSView) throws -> Data {
      RunLoop.main.run(until: Date().addingTimeInterval(0.05))
      hosting.layoutSubtreeIfNeeded()
      let rep = try #require(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
      hosting.cacheDisplay(in: hosting.bounds, to: rep)
      return try #require(rep.representation(using: .png, properties: [:]))
    }

    AppLocalization.shared.preference = .en
    let labelHosting = NSHostingView(rootView: BlitzActionLabel(title: "Diagnose"))
    labelHosting.frame = NSRect(origin: .zero, size: NSSize(width: 180, height: 32))
    let labelEN = try capture(labelHosting)

    let buttonHosting = NSHostingView(
      rootView: BlitzProcessButton(title: "Stop", label: "Stop demo", isBusy: false) {})
    buttonHosting.frame = NSRect(origin: .zero, size: NSSize(width: 120, height: 32))
    let buttonEN = try capture(buttonHosting)

    // Switch global language live without changing title or symbol inputs on mounted views.
    AppLocalization.shared.preference = .vi
    let labelVI = try capture(labelHosting)
    let buttonVI = try capture(buttonHosting)
    #expect(labelEN != labelVI)
    #expect(buttonEN != buttonVI)
  }

  @Test("Date/duration formatting pins app locale and Audit/Update producers localize cleanly")
  @MainActor
  func localePinnedDatesAndAuditUpdateLocalization() throws {
    let ref = Date(timeIntervalSince1970: 1_750_000_000)
    let fiveMinsAgo = ref.addingTimeInterval(-300)
    let relEN = L10n.relativeDate(fiveMinsAgo, relativeTo: ref, language: .en)
    let relVI = L10n.relativeDate(fiveMinsAgo, relativeTo: ref, language: .vi)
    #expect(relEN != relVI)
    #expect(relEN.lowercased().contains("5"))
    #expect(relVI.lowercased().contains("phút"))

    let durEN = ResourceLeadersSection.duration(900, language: .en)
    let durVI = ResourceLeadersSection.duration(900, language: .vi)
    #expect(durEN != durVI)

    let fmtEN = L10n.formattedDate(
      ref, .dateTime.month(.abbreviated).day().year(), language: .en)
    let fmtVI = L10n.formattedDate(
      ref, .dateTime.month(.abbreviated).day().year(), language: .vi)
    #expect(fmtEN != fmtVI)

    // AuditFindings & AuditProgress dynamic localization
    var progress = AuditProgress()
    progress.begin(at: ref)
    for check in AuditCheck.allCases {
      progress.finish(.init(check: check, warnings: [], date: ref))
    }
    #expect(progress.status(for: .caches, language: .en) == "Checked")
    #expect(progress.status(for: .caches, language: .vi) == "Đã kiểm tra")

    let gb: UInt64 = 1_000_000_000
    let findings = AuditFindings(
      progress: progress,
      cleanup: OverviewCleanupSummary(
        .init(
          items: [
            .init(path: "/projects", bytes: 4 * gb, source: .projects),
            .init(path: "/reports", bytes: 1 * gb, source: .reports),
            .init(path: "/devices", bytes: 2 * gb, source: .simulators),
          ], dockerBytes: 3 * gb, hasSkippedLocations: false, dockerUnavailable: false)),
      quickBytes: 1 * gb, canClean: true,
      pressure: PressureAssessment(
        risk: .warning, limit: .memory, title: "Memory is the bottleneck", detail: "",
        action: "Quit what you are not using before starting new work.", date: ref),
      detachedCount: 2, detachedBytes: 2 * gb, recoveryCount: 1,
      personalFiles: .init(
        oldCount: 4, oldBytes: 1 * gb, oldAge: "6 months", largeCount: 3, largeBytes: 2 * gb))
    let viRecs = findings.recommendations(in: .vi)
    let enRecs = findings.recommendations(in: .en)
    #expect(viRecs.count == enRecs.count)
    for (enRec, viRec) in zip(enRecs, viRecs) {
      #expect(viRec.title != enRec.title, "Untranslated audit title: \(enRec.title)")
      #expect(viRec.detail != enRec.detail, "Untranslated audit detail: \(enRec.detail)")
      #expect(
        viRec.actionTitle != enRec.actionTitle,
        "Untranslated audit actionTitle: \(enRec.actionTitle)")
    }

    // AppUpdateController dynamic localization
    let updater = AppUpdateController { _ in nil }
    updater.start()
    #expect(updater.localizedActionTitle(in: .en) == "View releases")
    #expect(updater.localizedActionTitle(in: .vi) == "Xem bản phát hành")
    #expect(updater.localizedDetail(in: .vi).contains("GitHub"))
  }

  @Test("BackgroundLoadModel.perform(.turnOff) runs off MainActor and deduplicates clicks")
  @MainActor
  func backgroundLoadModelTurnOffNonBlockingAndDeduplicated() async throws {
    actor TurnOffGate {
      private var calls = 0
      private var startedContinuation: CheckedContinuation<Void, Never>?
      private var started = false
      private var releaseContinuation: CheckedContinuation<Void, Never>?
      private var released = false

      func run() async -> Int {
        calls += 1
        started = true
        startedContinuation?.resume()
        startedContinuation = nil
        if !released {
          await withCheckedContinuation { releaseContinuation = $0 }
        }
        return calls
      }

      func waitUntilStarted() async {
        if !started {
          await withCheckedContinuation { startedContinuation = $0 }
        }
      }

      func release() {
        released = true
        releaseContinuation?.resume()
        releaseContinuation = nil
      }

      func callCount() -> Int { calls }
    }

    let gate = TurnOffGate()
    let model = BackgroundLoadModel(
      scanner: { _, _ in [] },
      turnOffRunner: { service, language in
        _ = await gate.run()
        return .init(
          succeeded: true,
          message: L10n.format(
            "Turned off %@. To turn it on again, move it back from LaunchAgents/%@.",
            service.command, BackgroundLoadActions.disabledFolder, language: language))
      })

    let service = LaunchService(
      label: "com.example.slow", plist: "/tmp/slow.plist", command: "slowd",
      keepAlive: true, runAtLoad: true, interval: nil, calendar: false)
    let previousPref = AppLocalization.shared.preference
    defer { AppLocalization.shared.preference = previousPref }
    AppLocalization.shared.preference = .vi

    // Returns immediately without blocking MainActor.
    model.perform(.init(action: .turnOff(service), title: "slowd", resources: []))
    #expect(model.turningOffServices.contains(service.label))
    await gate.waitUntilStarted()

    // Duplicate click while turning off is ignored.
    model.perform(.init(action: .turnOff(service), title: "slowd", resources: []))
    await gate.release()

    for _ in 0..<40 where model.turningOffServices.contains(service.label) {
      try await Task.sleep(for: .milliseconds(20))
    }
    #expect(!model.turningOffServices.contains(service.label))
    #expect(await gate.callCount() == 1)
    #expect(model.message?.contains("Đã tắt slowd.") == true)
  }

  @Test(
    "BackgroundLoadActions.turnOffResult preserves backup plist across retries and concurrent callers"
  )
  func turnOffPreservesBackupPlist() async throws {
    let tmpDir = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-plist-safe-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmpDir) }
    try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)

    let plistURL = tmpDir.appendingPathComponent("com.example.safe.plist")
    let originalData = Data("<plist>recoverable-backup-v1</plist>".utf8)
    try originalData.write(to: plistURL)
    let backupURL =
      tmpDir
      .appendingPathComponent(BackgroundLoadActions.disabledFolder)
      .appendingPathComponent("com.example.safe.plist")

    let service = LaunchService(
      label: "com.example.safe", plist: plistURL.path, command: "safed",
      keepAlive: true, runAtLoad: true, interval: nil, calendar: false)

    let okRunner: @Sendable (CommandRunner.Request) -> CommandRunner.Output = { req in
      if req.arguments.first == "bootout" {
        return .init(ending: .exited(0), data: Data(), errors: "")
      }
      return .init(
        ending: .exited(0), data: Data("PID\tStatus\tLabel\n".utf8), errors: "")
    }

    // First call moves source -> backup.
    let first = BackgroundLoadActions.turnOffResult(service, language: .vi, runCommand: okRunner)
    #expect(first.succeeded)
    #expect(!FileManager.default.fileExists(atPath: plistURL.path))
    #expect(try Data(contentsOf: backupURL) == originalData)

    // Repeated stale call MUST preserve the backup plist and succeed idempotently.
    let retryRunner: @Sendable (CommandRunner.Request) -> CommandRunner.Output = { req in
      if req.arguments.first == "bootout" {
        return .init(ending: .exited(3), data: Data(), errors: "No such process")
      }
      return .init(
        ending: .exited(0), data: Data("PID\tStatus\tLabel\n".utf8), errors: "")
    }
    let second = BackgroundLoadActions.turnOffResult(
      service, language: .vi, runCommand: retryRunner)
    #expect(second.succeeded)
    #expect(second.message.contains("đã được tắt trước đó"))
    #expect(try Data(contentsOf: backupURL) == originalData)

    // Concurrent callers (simulating Background Load + AI Advisor) serialize per canonical path.
    let concurrentPlist = tmpDir.appendingPathComponent("com.example.race.plist")
    let raceData = Data("<plist>concurrent-safe</plist>".utf8)
    try raceData.write(to: concurrentPlist)
    let raceBackup =
      tmpDir
      .appendingPathComponent(BackgroundLoadActions.disabledFolder)
      .appendingPathComponent("com.example.race.plist")
    let raceService = LaunchService(
      label: "com.example.race", plist: concurrentPlist.path, command: "raced",
      keepAlive: true, runAtLoad: true, interval: nil, calendar: false)

    let results = await withTaskGroup(of: BackgroundLoadActions.ActionResult.self) { group in
      for _ in 0..<2 {
        group.addTask {
          BackgroundLoadActions.turnOffResult(raceService, language: .en, runCommand: okRunner)
        }
      }
      var collected: [BackgroundLoadActions.ActionResult] = []
      for await item in group { collected.append(item) }
      return collected
    }
    #expect(results.count == 2)
    #expect(results.allSatisfy { $0.succeeded })
    #expect(!FileManager.default.fileExists(atPath: concurrentPlist.path))
    #expect(try Data(contentsOf: raceBackup) == raceData)
  }

  @Test(
    "BackgroundLoadModel.scan publishes same-language results without starvation under rapid refreshes"
  )
  @MainActor
  func backgroundLoadScanDoesNotStarveUnderSameLanguageChurn() async throws {
    actor ScanCoordinator {
      private var call = 0
      private var startedWaiters: [Int: CheckedContinuation<Void, Never>] = [:]
      private var releaseWaiters: [Int: CheckedContinuation<Void, Never>] = [:]

      func beginCall() async -> Int {
        call += 1
        let current = call
        startedWaiters.removeValue(forKey: current)?.resume()
        await withCheckedContinuation { continuation in
          releaseWaiters[current] = continuation
        }
        return current
      }

      func waitUntilStarted(_ n: Int) async {
        if call >= n { return }
        await withCheckedContinuation { continuation in
          startedWaiters[n] = continuation
        }
      }

      func release(_ n: Int) {
        releaseWaiters.removeValue(forKey: n)?.resume()
      }
    }

    let coordinator = ScanCoordinator()
    let model = BackgroundLoadModel { _, language in
      let scanNumber = await coordinator.beginCall()
      return [
        BackgroundFinding(
          id: "scan-\(scanNumber)", kind: .loginService,
          title: "Scan #\(scanNumber) (\(language.rawValue))",
          detail: "detail", value: nil, bytes: 0, action: nil)
      ]
    }

    // Start scan #1 in Vietnamese.
    model.scan([], language: .vi)
    await coordinator.waitUntilStarted(1)
    #expect(model.findings.isEmpty)
    #expect(model.scannedAt == nil)

    // Queue a same-language refresh BEFORE scan #1 completes.
    model.scan([], language: .vi)
    await coordinator.release(1)

    // Wait until scan #2 starts — scan #1 MUST already have published its findings & scannedAt.
    await coordinator.waitUntilStarted(2)
    for _ in 0..<20 where model.findings.isEmpty {
      try await Task.sleep(for: .milliseconds(10))
    }
    #expect(model.findings.first?.id == "scan-1")
    #expect(model.scannedAt != nil)

    // Queue scan #3 while scan #2 is running, then let #2 and #3 complete.
    model.scan([], language: .vi)
    await coordinator.release(2)
    await coordinator.waitUntilStarted(3)
    for _ in 0..<20 where model.findings.first?.id != "scan-2" {
      try await Task.sleep(for: .milliseconds(10))
    }
    #expect(model.findings.first?.id == "scan-2")

    await coordinator.release(3)
    for _ in 0..<40 where model.findings.first?.id != "scan-3" {
      try await Task.sleep(for: .milliseconds(10))
    }
    #expect(model.findings.first?.id == "scan-3")
  }

  @Test(
    "Drive units, removal outcomes, guidance, notifications, simulator and leftover messages localize in both directions"
  )
  @MainActor
  func remainingProducersLocalizeInBothDirections() throws {
    // 1. DriveUnit localizedTitle/Detail (static catalog + dynamic runtime + preserved app name).
    let catalog = DriveCatalog(.init(home: "/Users/test", temporary: "/tmp", systemRoots: []))
    let xcodeSpec = try #require(catalog.spec("caches.xcode"))
    let xcodeUnit = DriveUnit(
      id: xcodeSpec.id, title: xcodeSpec.title, detail: xcodeSpec.detail, group: xcodeSpec.group,
      paths: xcodeSpec.paths, removal: xcodeSpec.removal, minimumAge: xcodeSpec.minimumAge,
      bytes: 1_000_000_000, folders: 0, partial: false)
    #expect(xcodeUnit.localizedTitle(in: .vi) == "Dữ liệu build Xcode")
    #expect(xcodeUnit.localizedTitle(in: .en) == "Xcode build data")
    #expect(xcodeUnit.localizedDetail(in: .vi).contains("Xcode tự tạo lại"))

    let runtimeUnit = DriveUnit(
      id: "runtime:/tmp/fake.asset", title: "iOS 18.2",
      detail: "Simulator version 22C150 · its simulated devices go with it",
      group: .simulators, paths: ["/tmp/fake.asset"], removal: .simulatorRuntime, minimumAge: 0,
      bytes: 5_000_000_000, folders: 0, partial: false)
    #expect(runtimeUnit.localizedDetail(in: .vi).contains("22C150"))
    #expect(runtimeUnit.localizedDetail(in: .vi).contains("Phiên bản Simulator"))
    #expect(runtimeUnit.localizedDetail(in: .en).contains("Simulator version 22C150"))

    // 2. DriveRemovalOutcome message in VI and EN.
    var outcome = DriveRemovalOutcome()
    outcome.removed = ["/tmp/a"]
    outcome.skippedOpen = 2
    outcome.skippedRecent = 1
    let viOutcome = outcome.message(.init(unit: xcodeUnit, freed: 500_000_000), language: .vi)
    let enOutcome = outcome.message(.init(unit: xcodeUnit, freed: 500_000_000), language: .en)
    #expect(viOutcome.text.contains("Đã xóa"))
    #expect(viOutcome.text.contains("Dữ liệu build Xcode"))
    #expect(viOutcome.text.contains("Giữ lại 2 mục đang được ứng dụng sử dụng."))
    #expect(enOutcome.text.contains("Deleted"))
    #expect(enOutcome.text.contains("Xcode build data"))

    // 3. StorageGuidance & RemovalGate localized in VI.
    let dmgGuidance = StorageGuidance.read("/Users/test/Downloads/app.dmg")
    #expect(
      dmgGuidance.localizedCaption("/Users/test/Downloads/app.dmg", in: .vi).contains("Bộ cài đặt"))
    let gitProtection = try #require(RemovalGate.protection("/Users/test/repo/.git"))
    #expect(L10n.tr(gitProtection, language: .vi).contains("Lịch sử Git"))

    // 4. MemoryNotifications.Status in EN and VI.
    let statuses: [MemoryNotifications.Status] = [
      .checking, .requiresInstalledApp, .requestFailed("denied"), .allowInSettings,
      .enableBanners, .allowed, .scheduleFailed("err"), .agentScheduleFailed("err"),
      .diskScheduleFailed("err"),
    ]
    for status in statuses {
      let vi = status.localized(in: .vi)
      let en = status.localized(in: .en)
      #expect(!vi.isEmpty)
      #expect(vi != en)
    }

    // 5. SimulatorDeviceService messages in VI and EN.
    let badID = SimulatorDeviceInfo(
      id: "not-a-uuid", name: "iPhone 16", runtime: "iOS 18", state: "Shutdown",
      lastBootedAt: nil, bytes: 0)
    let service = SimulatorDeviceService { _ in
      .init(status: 0, output: "", failure: nil)
    }
    do {
      _ = try service.execute(.init(device: badID, action: .delete), language: .vi)
      Issue.record("Expected invalid identifier failure")
    } catch {
      #expect(error.localizedDescription.contains("không có mã định danh hợp lệ"))
    }

    // 6. DevProcessModel.localizedLeftoverMessage in VI and EN.
    let leftoverVI = DevProcessModel.localizedLeftoverMessage(
      .init(requested: [], signaled: [], running: 0), language: .vi)
    let leftoverEN = DevProcessModel.localizedLeftoverMessage(
      .init(requested: [], signaled: [], running: 0), language: .en)
    #expect(leftoverVI.contains("Tiến trình"))
    #expect(leftoverEN.contains("The process"))

    // 7. Reachable enum inventories for LargeFileReviewView, DriveContentsView, MediaExportSheet.
    for category in DriveFileCategory.allCases {
      #expect(!L10n.tr(category.rawValue, language: .vi).isEmpty)
      #expect(L10n.tr(category.rawValue, language: .vi) != category.rawValue)
    }
    for kind in ReviewMediaKind.allCases {
      #expect(!L10n.tr(kind.rawValue, language: .vi).isEmpty)
    }
    for sort in ReviewMediaSort.allCases {
      #expect(!L10n.tr(sort.rawValue, language: .vi).isEmpty)
      #expect(L10n.tr(sort.rawValue, language: .vi) != sort.rawValue)
    }
    for exportKind in MediaExportKind.allCases {
      #expect(!L10n.tr(exportKind.detail, language: .vi).isEmpty)
      #expect(L10n.tr(exportKind.detail, language: .vi) != exportKind.detail)
    }

    // 8. Bidirectional live switch EN -> VI -> EN via AppLocalization.
    let suite = "blitzclean.test.bidirectional.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let loc = AppLocalization(
      defaults: defaults, preferredLanguages: { ["en-US"] }, syncGlobal: false)
    #expect(loc.language == .en)
    loc.preference = .vi
    #expect(loc.language == .vi)
    loc.preference = .en
    #expect(loc.language == .en)
  }

  @Test("BackgroundLoadModel.scan preserves a same-turn language switch before worker startup")
  @MainActor
  func backgroundLoadScanPreservesSameTurnLanguageSwitch() async throws {
    actor CallRecorder {
      private var languages: [AppLanguage] = []
      func record(_ language: AppLanguage) { languages.append(language) }
      func all() -> [AppLanguage] { languages }
    }

    let recorder = CallRecorder()
    let model = BackgroundLoadModel { _, language in
      await recorder.record(language)
      return [
        BackgroundFinding(
          id: "finding-\(language.rawValue)", kind: .loginService,
          title: "Title \(language.rawValue)", detail: "detail", value: nil, bytes: 0, action: nil)
      ]
    }

    // Two calls in the exact same MainActor turn before Task starts running.
    model.scan([], language: .en)
    model.scan([], language: .vi)

    for _ in 0..<40 where model.findings.first?.id != "finding-vi" {
      try await Task.sleep(for: .milliseconds(10))
    }
    #expect(model.findings.first?.id == "finding-vi")
    #expect(model.scannedAt != nil)
    #expect(await recorder.all().last == .vi)
  }

  @Test(
    "BackgroundLoadActions.turnOffResult retry fails when LaunchAgent remains loaded without PID")
  func turnOffRetryRejectsStillLoadedJobWithoutPID() throws {
    let tmpDir = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-plist-loaded-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmpDir) }
    let backupDir = tmpDir.appendingPathComponent(BackgroundLoadActions.disabledFolder)
    try FileManager.default.createDirectory(at: backupDir, withIntermediateDirectories: true)

    let plistURL = tmpDir.appendingPathComponent("com.example.loaded.plist")
    let backupURL = backupDir.appendingPathComponent("com.example.loaded.plist")
    let backupData = Data("<plist>keep-me</plist>".utf8)
    try backupData.write(to: backupURL)

    let service = LaunchService(
      label: "com.example.loaded", plist: plistURL.path, command: "loadedd",
      keepAlive: true, runAtLoad: true, interval: nil, calendar: false)

    let result = BackgroundLoadActions.turnOffResult(service, language: .vi) { req in
      if req.arguments.first == "bootout" {
        return .init(ending: .exited(5), data: Data(), errors: "Input/output error")
      }
      return .init(
        ending: .exited(0),
        data: Data("PID\tStatus\tLabel\n-\t127\tcom.example.loaded\n".utf8),
        errors: "")
    }
    #expect(!result.succeeded)
    #expect(result.message.contains("nhưng dừng tiến trình đang chạy thất bại"))
    #expect(try Data(contentsOf: backupURL) == backupData)
  }

  @Test("MemoryRisk, DiskRisk, DiskAssessment and MemoryQuitSafety localize completely")
  func memoryRiskDiskAssessmentAndQuitSafetyLocalize() {
    for risk in [MemoryRisk.normal, .growing, .warning, .critical] {
      let vi = L10n.tr(risk.title, language: .vi)
      #expect(!vi.isEmpty)
      #expect(vi != risk.title)
    }
    for risk in [DiskRisk.normal, .warning, .critical, .emergency] {
      let vi = L10n.tr(risk.title, language: .vi)
      #expect(!vi.isEmpty)
      #expect(vi != risk.title)
    }
    let assessment = DiskAssessment(
      sample: .init(date: .now, available: 8_000_000_000, swapUsed: 2_000_000_000),
      risk: .critical,
      lostBytes: 2_000_000_000,
      elapsed: 600,
      swapGrowth: 1_000_000_000,
      minutesToReserve: 12)
    let viDetail = assessment.localizedDetail(in: .vi)
    let enDetail = assessment.localizedDetail(in: .en)
    #expect(viDetail.contains("mục tiêu"))
    #expect(viDetail.contains("swap tăng"))
    #expect(viDetail.contains("đạt ngưỡng dự phòng"))
    #expect(enDetail == assessment.detail)

    let app = MemoryApp(
      processID: 999, name: "Safari", bundleIdentifier: "com.apple.Safari",
      bundleURL: URL(fileURLWithPath: "/Applications/Safari.app"),
      memoryBytes: 500_000_000, protectionReason: nil, isActive: false,
      launchDate: .now, childProcessCount: 0)
    let missingVI = MemoryQuitSafety.localizedRefusal(
      .init(expected: app, current: nil, policy: .review), language: .vi)
    #expect(missingVI == "Ứng dụng không còn chạy; hãy làm mới danh sách")
    let descriptor = MemoryAppDescriptor(
      processID: 999, name: "Safari", bundleIdentifier: "com.apple.Safari",
      bundleURL: URL(fileURLWithPath: "/Applications/Safari.app"),
      protectionReason: nil, isActive: true, launchDate: app.launchDate)
    let activeVI = MemoryQuitSafety.localizedRefusal(
      .init(expected: app, current: descriptor, policy: .review), language: .vi)
    #expect(activeVI == "Ứng dụng này đang được sử dụng")
  }
}
