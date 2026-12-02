import AppKit
import Foundation
import Security
import SwiftUI
import Testing

@testable import BlitzClean

struct ReviewRegressionTests {
  @Test @MainActor func unchangedSecureFieldWriteCannotDeleteAnUnreadKey() {
    let defaults = TestDefaults("unchanged-key-binding").defaults
    defaults.set(AIAdvisorProvider.openAI.rawValue, forKey: "aiAdvisor.provider")
    let failure = AIAdvisorKeychain.Failure(status: errSecInteractionNotAllowed)
    var locked = true
    let model = AIAdvisorModel(
      defaults: defaults,
      readKey: { _ in
        if locked { throw failure }
        return "existing-key"
      },
      writeKey: { _, _ in Issue.record("An unchanged binding must not mutate Keychain") })
    model.config.apiKey = ""
    #expect(!model.config.apiKeyEdited)
    #expect(!model.saveConfig())
    locked = false
    #expect(model.saveConfig())
    #expect(model.config.apiKey == "existing-key")
    model.config.apiKey = "existing-key"
    #expect(!model.config.apiKeyEdited)
    #expect(model.saveConfig())
  }

  @Test func explicitKeyEditsStayDirtyEvenWhenReverted() throws {
    let defaults = TestDefaults("explicit-key-edit").defaults
    var config = AIAdvisorConfig.preferences(defaults: defaults)
    config.provider = .openAI
    try config.reloadAPIKey(readKey: { _ in "stored" })
    config.apiKey = "new"
    config.apiKey = "stored"
    #expect(config.apiKeyEdited)
    config.apiKey = ""
    var written: [String] = []
    try config.save(defaults: defaults, writeKey: { value, _ in written.append(value) })
    #expect(written == [""])
    #expect(!config.apiKeyEdited)
  }

  @Test func dependencyRemovalRequestRejectsAReplacedDirectory() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let path = root.appendingPathComponent("node_modules").path
    try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
    let canonical = try #require(ReviewFile.canonicalPath(path))
    let identity = try #require(DirectoryIdentity.read(canonical))
    let request = DeveloperArtifactCleanup.removalRequest(canonical, identity: identity)
    try FileManager.default.moveItem(atPath: canonical, toPath: canonical + "-reviewed")
    try FileManager.default.createDirectory(atPath: canonical, withIntermediateDirectories: true)
    try Data("keep".utf8).write(to: URL(fileURLWithPath: canonical + "/new.txt"))
    #expect(throws: RemovalGate.Refusal.changed) { try RemovalGate.remove(request) }
    #expect(FileManager.default.fileExists(atPath: canonical + "/new.txt"))
  }

  @Test func keychainUpdateFailurePreservesExistingKeyAndReportsStatus() {
    var calls: [String] = []
    #expect(throws: AIAdvisorKeychain.Failure(status: errSecAuthFailed)) {
      try AIAdvisorKeychain.write(
        "replacement", account: "fixture",
        update: { _, _ in
          calls.append("update")
          return errSecAuthFailed
        },
        add: { _ in
          calls.append("add")
          return errSecSuccess
        },
        delete: { _ in
          calls.append("delete")
          return errSecSuccess
        })
    }
    #expect(calls == ["update"])
  }

  @Test func keychainAddsOnlyMissingItemsAndReportsAddAndDeleteFailures() throws {
    var calls: [String] = []
    #expect(throws: AIAdvisorKeychain.Failure(status: errSecNotAvailable)) {
      try AIAdvisorKeychain.write(
        "new-key", account: "fixture",
        update: { _, _ in
          calls.append("update")
          return errSecItemNotFound
        },
        add: { _ in
          calls.append("add")
          return errSecNotAvailable
        },
        delete: { _ in
          calls.append("delete")
          return errSecSuccess
        })
    }
    #expect(calls == ["update", "add"])
    #expect(throws: AIAdvisorKeychain.Failure(status: errSecInteractionNotAllowed)) {
      try AIAdvisorKeychain.write(
        "", account: "fixture",
        delete: { _ in errSecInteractionNotAllowed })
    }
    try AIAdvisorKeychain.write("", account: "fixture", delete: { _ in errSecItemNotFound })
    var stored = "old-key"
    try AIAdvisorKeychain.write(
      "new-key", account: "fixture",
      update: { _, attributes in
        let data = (attributes as NSDictionary)[kSecValueData] as? Data
        stored = data.map { String(decoding: $0, as: UTF8.self) } ?? ""
        return errSecSuccess
      },
      add: { _ in
        Issue.record("Must update an existing key")
        return errSecDuplicateItem
      },
      delete: { _ in
        Issue.record("Must preserve the old key until update succeeds")
        return errSecSuccess
      })
    #expect(stored == "new-key")
  }

  @Test func configNeverErasesUnreadKeyAndRetainsEditsWhenSavingFails() throws {
    let name = "blitzclean-review-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    defaults.set(AIAdvisorProvider.openAI.rawValue, forKey: "aiAdvisor.provider")
    let failure = AIAdvisorKeychain.Failure(status: errSecInteractionNotAllowed)
    #expect(throws: failure) {
      try AIAdvisorConfig.load(defaults: defaults, readKey: { _ in throw failure })
    }
    var config = AIAdvisorConfig.preferences(defaults: defaults)
    try config.save(
      defaults: defaults,
      writeKey: { _, _ in Issue.record("An unread key must not be overwritten") })
    config.apiKey = "edited-key"
    #expect(throws: failure) {
      try config.switchProvider(
        to: .gemini, defaults: defaults,
        readKey: { _ in "gemini-key" }, writeKey: { _, _ in throw failure })
    }
    #expect(config.provider == .openAI)
    #expect(config.apiKey == "edited-key")
    #expect(config.apiKeyEdited)
    var written: [String] = []
    try config.save(defaults: defaults, writeKey: { value, _ in written.append(value) })
    try config.save(
      defaults: defaults, writeKey: { _, _ in Issue.record("Unchanged keys need no write") })
    #expect(written == ["edited-key"])
    #expect(!config.apiKeyEdited)
    #expect(throws: failure) {
      try config.switchProvider(
        to: .gemini, defaults: defaults,
        readKey: { _ in throw failure }, writeKey: { _, _ in Issue.record("No key changed") })
    }
    #expect(config.provider == .openAI)
    #expect(config.apiKey == "edited-key")
  }

  @Test @MainActor func advisorSurfacesKeychainFailuresAndStopsDiagnosisBeforeSending() throws {
    let defaults = TestDefaults("review-keychain-model").defaults
    defaults.set(AIAdvisorProvider.openAI.rawValue, forKey: "aiAdvisor.provider")
    let failure = AIAdvisorKeychain.Failure(status: errSecInteractionNotAllowed)
    let model = AIAdvisorModel(
      defaults: defaults, readKey: { _ in throw failure },
      writeKey: { _, _ in throw failure })
    #expect(model.config.provider == .openAI)
    #expect(model.errorMessage == failure.localizedDescription)
    model.config.apiKey = "edited-key"
    #expect(!model.saveConfig())
    #expect(model.errorMessage == failure.localizedDescription)
    model.updateProvider(.gemini)
    #expect(model.config.provider == .openAI)
    #expect(model.errorMessage == failure.localizedDescription)
    model.diagnose(
      monitor: SystemMonitor(), memory: MemoryRescueModel(), processes: DevProcessModel())
    #expect(!model.isDiagnosing)
    #expect(model.errorMessage == failure.localizedDescription)
    #expect(model.lastSnapshot == nil)
  }

  @Test @MainActor func advisorRetriesKeychainReadAfterUnlockWithoutRewritingTheKey() {
    let defaults = TestDefaults("review-keychain-unlock").defaults
    defaults.set(AIAdvisorProvider.openAI.rawValue, forKey: "aiAdvisor.provider")
    var locked = true
    let model = AIAdvisorModel(
      defaults: defaults,
      readKey: { _ in
        if locked { throw AIAdvisorKeychain.Failure(status: errSecInteractionNotAllowed) }
        return "stored-key"
      }, writeKey: { _, _ in Issue.record("Reading an unchanged key must not write it") })
    model.config.model = "unsaved-model"
    #expect(!model.saveConfig())
    #expect(model.errorMessage != nil)
    locked = false
    #expect(model.saveConfig())
    #expect(model.errorMessage == nil)
    #expect(model.config.apiKey == "stored-key")
    #expect(model.config.model == "unsaved-model")
    #expect(!model.config.apiKeyEdited)
  }

  @Test @MainActor func rendersKeychainErrorInBothLanguagesWhenRequested() throws {
    guard let directory = ProcessInfo.processInfo.environment["BLITZCLEAN_REVIEW_RENDER_DIR"] else {
      return
    }
    try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
    let previous = AppLocalization.shared.preference
    defer { AppLocalization.shared.preference = previous }
    for language in [AppLanguagePreference.en, .vi] {
      AppLocalization.shared.preference = language
      let defaults = TestDefaults("review-keychain-render").defaults
      defaults.set(AIAdvisorProvider.openAI.rawValue, forKey: "aiAdvisor.provider")
      let model = AIAdvisorModel(
        defaults: defaults,
        readKey: { _ in throw AIAdvisorKeychain.Failure(status: errSecInteractionNotAllowed) })
      for width: CGFloat in [760, 1080] {
        let view = AIAdvisorView(
          model: model, monitor: SystemMonitor(), memory: MemoryRescueModel(),
          processes: DevProcessModel()
        )
        .environment(\.colorScheme, .dark)
        let host = NSHostingView(rootView: view)
        host.frame = NSRect(x: 0, y: 0, width: width, height: 760)
        host.layoutSubtreeIfNeeded()
        let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        let data = try #require(bitmap.representation(using: .png, properties: [:]))
        try data.write(
          to: URL(fileURLWithPath: directory).appendingPathComponent(
            "advisor-\(language.rawValue)-\(Int(width)).png"))
      }
    }
  }

  @Test func restartRejectsReplacedOrUnverifiableAppInstances() {
    let launch = Date(timeIntervalSince1970: 100)
    let url = URL(fileURLWithPath: "/Applications/Google Chrome.app")
    func app(launchDate: Date?) -> MemoryApp {
      .init(
        processID: 123, name: "Google Chrome", bundleIdentifier: "com.google.Chrome",
        bundleURL: url,
        memoryBytes: 0, protectionReason: nil, isActive: false, launchDate: launchDate,
        childProcessCount: 0)
    }
    func current(pid: Int32 = 123, launched: Date? = launch, bundle: URL? = nil)
      -> MemoryAppDescriptor
    {
      .init(
        processID: pid, name: "Google Chrome", bundleIdentifier: "com.google.Chrome",
        bundleURL: bundle ?? url,
        protectionReason: nil, isActive: false, launchDate: launched)
    }
    #expect(SmartRestart.matchesReviewedApp(app(launchDate: launch), current: current()))
    #expect(!SmartRestart.matchesReviewedApp(app(launchDate: launch), current: current(pid: 456)))
    #expect(
      !SmartRestart.matchesReviewedApp(
        app(launchDate: launch), current: current(launched: launch.addingTimeInterval(1))))
    #expect(!SmartRestart.matchesReviewedApp(app(launchDate: nil), current: current(launched: nil)))
    #expect(!SmartRestart.matchesReviewedApp(app(launchDate: launch), current: nil))
    #expect(
      !SmartRestart.matchesReviewedApp(
        app(launchDate: launch),
        current: current(bundle: URL(fileURLWithPath: "/Applications/Other.app"))))
  }

  @Test @MainActor func batchCleanupRetainsEachFailureBesidePartialSuccess() {
    func unit(_ id: String, _ title: String) -> DriveUnit {
      .init(
        id: id, title: title, detail: "", group: .caches, paths: [], removal: .deleteContents,
        minimumAge: 0, bytes: 10, folders: 0, partial: false)
    }
    var combined = DriveRemovalOutcome()
    combined.append(
      .init(note: "Open-file verification timed out"), unit: unit("failed", "Failed cache"),
      language: .en)
    combined.append(
      .init(removed: ["/fixture/removed"], skippedRecent: 2), unit: unit("done", "Done cache"),
      language: .en)
    combined.append(
      .init(note: "Permission denied"), unit: unit("denied", "Other cache"), language: .en)
    let message = combined.message(.init(unit: unit("batch", "3 caches"), freed: 10), language: .en)
    #expect(message.tone == .warning)
    #expect(message.text.contains("Failed cache: Open-file verification timed out"))
    #expect(message.text.contains("Other cache: Permission denied"))
    #expect(message.text.contains("2 used recently kept"))
    #expect(combined.removed == ["/fixture/removed"])
    var allFailed = DriveRemovalOutcome()
    allFailed.append(
      .init(note: "Open-file verification timed out"), unit: unit("failed", "Failed cache"),
      language: .en)
    let failure = allFailed.message(.init(unit: unit("batch", "2 caches"), freed: 0), language: .en)
    #expect(failure.tone == .warning)
    #expect(failure.text.contains("Open-file verification timed out"))
  }

  @Test func fileSafetyErrorsTranslateAllBranchesWithoutDroppingReasons() throws {
    let personal: [PersonalTrashError] = [.changed, .used, .open, .unverified]
    let gate: [RemovalGate.Refusal] = [
      .notNormalized, .linkedParent, .missing, .changed, .readOnlyVolume,
      .protectedLocation("This location is protected by Keep always in drive cleanup."),
      .protectedLocation("Mounted volume · eject it in Finder"),
      .protectedLocation(try #require(RemovalGate.protection(NSHomeDirectory()))),
    ]
    for error in personal {
      #expect(error.localizedDescription(in: .vi) != error.localizedDescription(in: .en))
      #expect(!error.localizedDescription(in: .vi).isEmpty)
    }
    for error in gate {
      #expect(error.localizedDescription(in: .vi) != error.localizedDescription(in: .en))
      #expect(!error.localizedDescription(in: .vi).isEmpty)
    }
    let previous = L10n.currentLanguage
    defer { L10n.setCurrentLanguage(previous) }
    L10n.setCurrentLanguage(.vi)
    #expect(PersonalTrashError.open.localizedDescription == "Mục này đang mở trong ứng dụng khác.")
    #expect(RemovalGate.Refusal.changed.localizedDescription.contains("Hãy quét lại"))
  }
}
