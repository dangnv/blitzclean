import AppKit
import Foundation
import SwiftUI
import Testing

@testable import BlitzClean

struct AboutAndSafeActionsTests {
  // MARK: - Đmobi Brand & Attribution

  @Test("CompanyBrand exposes accurate Đmobi identity, copyright and MIT credits in EN and VI")
  func companyBrandMetadata() {
    #expect(CompanyBrand.brandName == "Đmobi")
    #expect(CompanyBrand.domain == "dmobi.tech")
    #expect(CompanyBrand.websiteURL.absoluteString == "https://dmobi.tech")
    #expect(CompanyBrand.contactEmail == "contact@dmobi.tech")
    #expect(CompanyBrand.taxID == "0109894972")
    #expect(CompanyBrand.foundedYear == 2022)

    #expect(CompanyBrand.legalName(in: .en) == "DMOBI Technology Company Limited")
    #expect(CompanyBrand.legalName(in: .vi) == "Công ty TNHH Công nghệ DMOBI")
    #expect(CompanyBrand.copyrightNotice(in: .en).contains("Đmobi"))
    #expect(CompanyBrand.copyrightNotice(in: .en).contains("All rights reserved"))
    #expect(CompanyBrand.copyrightNotice(in: .vi).contains("Bảo lưu mọi quyền"))

    let creditIDs = Set(CompanyBrand.openSourceCredits.map(\.id))
    #expect(creditIDs.contains("blitzclean-base"))
    #expect(creditIDs.contains("sparkle"))
    #expect(creditIDs.contains("orphanbar"))

    let diag = CompanyBrand.diagnosticSummary(
      appName: "BlitzClean", version: "1.8.0 (37)", osVersion: "macOS 26.7",
      architecture: "Apple Silicon (arm64)", language: .vi)
    #expect(diag == "BlitzClean 1.8.0 (37) · macOS 26.7 · Apple Silicon (arm64) · VI · dmobi.tech")
  }

  @Test("CleanPage.about navigates and restores cleanly")
  func cleanPageAbout() {
    #expect(CleanPage.about.rawValue == "About Us")
    #expect(CleanPage.restored("About Us") == .about)
    #expect(CleanPage.about.symbol == "info.circle")
    #expect(CleanPage.about.tileSymbol == "info.circle.fill")
  }

  // MARK: - DonateConfig Security & DonateModel Caching

  @Test("DonateConfig strictly validates QR host and PayPal allowlist")
  func donateConfigValidation() {
    let validVN = DonateConfig.Vietnam(
      qrImageUrl: "https://promo.dmobi.tech/donate/0123456789abcdef.png",
      bankName: "Vietcombank", bankCode: "VCB", accountNumber: "0123456789",
      accountName: "DMOBI", note: "Support")
    #expect(validVN.validatedQRURL != nil)
    #expect(validVN.isUsable)

    let badHostVN = DonateConfig.Vietnam(
      qrImageUrl: "https://evil.example/donate/abc.png",
      bankName: "", bankCode: "", accountNumber: "", accountName: "", note: "")
    #expect(badHostVN.validatedQRURL == nil)
    #expect(!badHostVN.isUsable)

    let httpVN = DonateConfig.Vietnam(
      qrImageUrl: "http://promo.dmobi.tech/donate/abc.png",
      bankName: "", bankCode: "", accountNumber: "", accountName: "", note: "")
    #expect(httpVN.validatedQRURL == nil)

    let validPP = DonateConfig.Paypal(url: "https://paypal.me/dmobitech", label: "PayPal", note: "")
    #expect(validPP.validatedURL != nil)

    let badPP = DonateConfig.Paypal(url: "https://evil.com/paypal.me/x", label: "Bad", note: "")
    #expect(badPP.validatedURL == nil)

    let credsPP = DonateConfig.Paypal(url: "https://user:pass@paypal.me/x", label: "Bad", note: "")
    #expect(credsPP.validatedURL == nil)

    let disabled = DonateConfig(
      schemaVersion: 1, enabled: false, updatedAt: "2026-12-02T07:00:00Z",
      vietnam: validVN, paypal: validPP)
    #expect(!disabled.isVisible)
    #expect(disabled.usableVietnam == nil)
    #expect(disabled.usablePaypal == nil)
  }

  @Test("DonateModel fetches, caches to disk, sends If-None-Match 304, and clears when disabled")
  @MainActor
  func donateModelFetchCacheAndDisable() async throws {
    let tmpDir = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-donate-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmpDir) }
    try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
    let cacheURL = tmpDir.appendingPathComponent("donate-cache.json")

    // Minimal 1x1 PNG bytes for NSImage decoding.
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 8, pixelsHigh: 8, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let pngData = try #require(rep.representation(using: .png, properties: [:]))

    let enabledJSON = Data(
      """
      {
        "schemaVersion": 1,
        "enabled": true,
        "updatedAt": "2026-12-02T07:30:00Z",
        "vietnam": {
          "qrImageUrl": "https://promo.dmobi.tech/donate/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.png",
          "bankName": "Vietcombank",
          "bankCode": "VCB",
          "accountNumber": "0123456789",
          "accountName": "CONG TY TNHH CONG NGHE DMOBI",
          "note": "Ung ho DMOBI"
        },
        "paypal": {
          "url": "https://paypal.me/dmobitech",
          "label": "PayPal",
          "note": "Support development"
        }
      }
      """.utf8)

    actor RequestLog {
      var mode = 0  // 0 = enabled, 1 = 304, 2 = disabled
      var lastIfNoneMatch: String?
      func setMode(_ m: Int) { mode = m }
      func recordHeader(_ value: String?) { lastIfNoneMatch = value }
      func getMode() -> Int { mode }
      func getIfNoneMatch() -> String? { lastIfNoneMatch }
    }
    let log = RequestLog()

    let loader: DonateModel.DataLoader = { request in
      if request.url?.path.hasPrefix("/donate/") == true {
        return .init(statusCode: 200, data: pngData, etag: nil)
      }
      await log.recordHeader(request.value(forHTTPHeaderField: "If-None-Match"))
      switch await log.getMode() {
      case 0:
        return .init(statusCode: 200, data: enabledJSON, etag: "\"donate-v1\"")
      case 1:
        return .init(statusCode: 304, data: Data(), etag: "\"donate-v1\"")
      default:
        let disabledJSON = Data(
          """
          {"schemaVersion":1,"enabled":false,"updatedAt":"2026-12-02T08:00:00Z","vietnam":null,"paypal":null}
          """.utf8)
        return .init(statusCode: 200, data: disabledJSON, etag: "\"donate-v2\"")
      }
    }

    let model = DonateModel(cacheURL: cacheURL, loader: loader)
    model.refreshIfNeeded(force: true)
    for _ in 0..<40 where model.isLoading { try await Task.sleep(for: .milliseconds(15)) }
    #expect(model.isVisible)
    #expect(model.qrImage != nil)
    #expect(model.config?.usableVietnam?.bankName == "Vietcombank")
    #expect(model.config?.usablePaypal?.validatedURL?.host == "paypal.me")

    // Disk cache survives offline reload (single atomic envelope).
    let offlineModel = DonateModel(
      cacheURL: cacheURL,
      loader: { _ in throw URLError(.notConnectedToInternet) })
    #expect(offlineModel.isVisible)
    #expect(offlineModel.qrImage != nil)

    // 304 sends If-None-Match and keeps cached config & QR.
    await log.setMode(1)
    model.refreshIfNeeded(force: true)
    for _ in 0..<40 where model.isLoading { try await Task.sleep(for: .milliseconds(15)) }
    #expect(await log.getIfNoneMatch() == "\"donate-v1\"")
    #expect(model.isVisible)
    #expect(model.qrImage != nil)

    // Disabled response hides card and clears cached QR in the atomic envelope.
    await log.setMode(2)
    model.refreshIfNeeded(force: true)
    for _ in 0..<40 where model.isLoading { try await Task.sleep(for: .milliseconds(15)) }
    #expect(!model.isVisible)
    #expect(model.qrImage == nil)
    let reloadedDisabled = DonateModel(
      cacheURL: cacheURL, loader: { _ in throw URLError(.notConnectedToInternet) })
    #expect(!reloadedDisabled.isVisible)
    #expect(reloadedDisabled.qrImage == nil)
  }

  @Test("DonateModel atomically pairs QR with config and persists 304 retry to disk")
  @MainActor
  func donateModelStaleQRInvalidationAnd304Persistence() async throws {
    let tmpDir = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-donate-stale-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmpDir) }
    try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
    let cacheURL = tmpDir.appendingPathComponent("donate-cache.json")

    let rep1 = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 8, pixelsHigh: 8, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let pngData1 = try #require(rep1.representation(using: .png, properties: [:]))
    let rep2 = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 16, pixelsHigh: 16, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let pngData2 = try #require(rep2.representation(using: .png, properties: [:]))

    let qr1 =
      "https://promo.dmobi.tech/donate/1111111111111111111111111111111111111111111111111111111111111111.png"
    let qr2 =
      "https://promo.dmobi.tech/donate/2222222222222222222222222222222222222222222222222222222222222222.png"

    actor ServerState {
      var step = 0  // 0: v1 + qr1 ok; 1: v2 + qr2 fails; 2: 304 + qr2 succeeds
      func setStep(_ s: Int) { step = s }
      func getStep() -> Int { step }
    }
    let state = ServerState()

    let loader: DonateModel.DataLoader = { request in
      let step = await state.getStep()
      if request.url?.path.hasPrefix("/donate/") == true {
        if step == 1 { throw URLError(.timedOut) }
        return .init(statusCode: 200, data: step == 0 ? pngData1 : pngData2, etag: nil)
      }
      if step == 0 {
        let json = Data(
          """
          {"schemaVersion":1,"enabled":true,"updatedAt":"2026-12-02T07:00:00Z",
           "vietnam":{"qrImageUrl":"\(qr1)","bankName":"VCB","bankCode":"VCB","accountNumber":"111","accountName":"OLD","note":""},
           "paypal":null}
          """.utf8)
        return .init(statusCode: 200, data: json, etag: "\"donate-v1\"")
      }
      if step == 1 {
        let json = Data(
          """
          {"schemaVersion":1,"enabled":true,"updatedAt":"2026-12-02T08:00:00Z",
           "vietnam":{"qrImageUrl":"\(qr2)","bankName":"Techcombank","bankCode":"TCB","accountNumber":"222","accountName":"NEW","note":""},
           "paypal":null}
          """.utf8)
        return .init(statusCode: 200, data: json, etag: "\"donate-v2\"")
      }
      return .init(statusCode: 304, data: Data(), etag: "\"donate-v2\"")
    }

    let model = DonateModel(cacheURL: cacheURL, loader: loader)
    // Step 0: load v1 + qr1 (8x8).
    model.refreshIfNeeded(force: true)
    for _ in 0..<40 where model.isLoading { try await Task.sleep(for: .milliseconds(15)) }
    #expect(Int(model.qrImage?.size.width ?? 0) == 8)
    #expect(model.config?.usableVietnam?.accountNumber == "111")

    // Step 1: admin changes bank + QR URL, but qr2 download fails -> old QR MUST be cleared both in memory and on disk!
    await state.setStep(1)
    model.refreshIfNeeded(force: true)
    for _ in 0..<40 where model.isLoading { try await Task.sleep(for: .milliseconds(15)) }
    #expect(model.config?.usableVietnam?.accountNumber == "222")
    #expect(model.qrImage == nil)
    let afterFailedQR = DonateModel(
      cacheURL: cacheURL, loader: { _ in throw URLError(.notConnectedToInternet) })
    #expect(afterFailedQR.config?.usableVietnam?.accountNumber == "222")
    #expect(afterFailedQR.qrImage == nil)

    // Step 2: 304 retry downloads qr2 (16x16) and atomically writes envelope so offline reload has matching account + 16x16 QR.
    await state.setStep(2)
    model.refreshIfNeeded(force: true)
    for _ in 0..<40 where model.isLoading { try await Task.sleep(for: .milliseconds(15)) }
    #expect(Int(model.qrImage?.size.width ?? 0) == 16)

    // Overlapping second model reading the same cacheURL always sees a consistent (account, QR size) pair.
    let offline = DonateModel(
      cacheURL: cacheURL,
      loader: { _ in throw URLError(.notConnectedToInternet) })
    #expect(offline.config?.usableVietnam?.accountNumber == "222")
    #expect(Int(offline.qrImage?.size.width ?? 0) == 16)
  }

  @Test("Donate transport blocks redirects outside promo.dmobi.tech allowlist")
  @MainActor
  func donateTransportBlocksDisallowedRedirects() async throws {
    final class StubProtocol: URLProtocol, @unchecked Sendable {
      nonisolated(unsafe) static var pngBytes = Data()
      override class func canInit(with request: URLRequest) -> Bool { true }
      override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
      override func startLoading() {
        guard let url = request.url else { return }
        if url.path == "/donate/evil-redirect.png" {
          let redirect = HTTPURLResponse(
            url: url, statusCode: 302, httpVersion: "HTTP/1.1",
            headerFields: ["Location": "https://evil.example/steal.png"])!
          client?.urlProtocol(
            self, wasRedirectedTo: URLRequest(url: URL(string: "https://evil.example/steal.png")!),
            redirectResponse: redirect)
          client?.urlProtocol(self, didReceive: redirect, cacheStoragePolicy: .notAllowed)
          client?.urlProtocolDidFinishLoading(self)
          return
        }
        if url.path == "/donate/ok-redirect.png" {
          let nextURL = URL(string: "https://promo.dmobi.tech/donate/final.png")!
          let redirect = HTTPURLResponse(
            url: url, statusCode: 302, httpVersion: "HTTP/1.1",
            headerFields: ["Location": nextURL.absoluteString])!
          client?.urlProtocol(
            self, wasRedirectedTo: URLRequest(url: nextURL), redirectResponse: redirect)
          return
        }
        let ok = HTTPURLResponse(
          url: url, statusCode: 200, httpVersion: "HTTP/1.1",
          headerFields: ["Content-Type": "image/png"])!
        client?.urlProtocol(self, didReceive: ok, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.pngBytes)
        client?.urlProtocolDidFinishLoading(self)
      }
      override func stopLoading() {}
    }

    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 8, pixelsHigh: 8, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    StubProtocol.pngBytes = try #require(rep.representation(using: .png, properties: [:]))

    let cfg = URLSessionConfiguration.ephemeral
    cfg.protocolClasses = [StubProtocol.self]
    let session = URLSession(
      configuration: cfg, delegate: DonateSessionDelegate(), delegateQueue: nil)
    defer { session.invalidateAndCancel() }
    let live = DonateModel.makeLiveLoader(session: session)

    // 1. Disallowed cross-host redirect MUST be blocked and throw (never following to evil.example).
    let evilReq = URLRequest(url: URL(string: "https://promo.dmobi.tech/donate/evil-redirect.png")!)
    do {
      _ = try await live(evilReq)
      Issue.record("Expected disallowed redirect to throw")
    } catch {
      #expect(error is URLError)
    }

    // 2. Direct disallowed URL is rejected before transport.
    let directEvil = URLRequest(url: URL(string: "https://evil.example/donate/x.png")!)
    do {
      _ = try await live(directEvil)
      Issue.record("Expected disallowed URL to throw")
    } catch {
      #expect((error as? URLError)?.code == .unsupportedURL)
    }

    // 3. Same-origin allowlisted redirect succeeds.
    let okReq = URLRequest(url: URL(string: "https://promo.dmobi.tech/donate/ok-redirect.png")!)
    let okRes = try await live(okReq)
    #expect(okRes.statusCode == 200)
    #expect(NSImage(data: okRes.data) != nil)
  }

  @Test("AboutView renders cleanly in both EN and VI via NSHostingView")
  @MainActor
  func aboutViewRendersCleanly() {
    let previous = AppLocalization.shared.preference
    defer { AppLocalization.shared.preference = previous }

    for pref in [AppLanguagePreference.en, .vi] {
      AppLocalization.shared.preference = pref
      let host = NSHostingView(rootView: AboutView().frame(width: 820, height: 700))
      host.layoutSubtreeIfNeeded()
      #expect(host.fittingSize.width > 0)
      #expect(host.fittingSize.height > 0)
    }
  }

  // MARK: - Overview Safe Quick Actions

  @Test("CompanyBrand exposes accurate Đmobi identity, copyright and verbatim MIT license texts")
  func companyBrandMetadataAndLicenseTexts() {
    #expect(CompanyBrand.brandName == "Đmobi")
    #expect(CompanyBrand.domain == "dmobi.tech")
    #expect(CompanyBrand.taxID == "0109894972")
    #expect(CompanyBrand.openSourceCredits.count == 3)

    let creditsByID = Dictionary(
      uniqueKeysWithValues: CompanyBrand.openSourceCredits.map { ($0.id, $0) })
    let blitzText = creditsByID["blitzclean-base"]?.resolvedLicenseText() ?? ""
    #expect(blitzText.contains("BlitzReels and BlitzClean contributors"))
    #expect(blitzText.contains("Buildkeep contributors"))
    #expect(blitzText.contains("Permission is hereby granted"))
    #expect(blitzText.contains("THE SOFTWARE IS PROVIDED"))

    let sparkleText = creditsByID["sparkle"]?.resolvedLicenseText() ?? ""
    #expect(sparkleText.contains("Andy Matuschak"))
    #expect(sparkleText.contains("Permission is hereby granted"))
    #expect(sparkleText.contains("THE SOFTWARE IS PROVIDED"))

    let orphanText = creditsByID["orphanbar"]?.resolvedLicenseText() ?? ""
    #expect(orphanText.contains("Mohammed M. Abdelgwad"))
    #expect(orphanText.contains("Permission is hereby granted"))
    #expect(orphanText.contains("THE SOFTWARE IS PROVIDED"))
  }

  @Test(
    "OverviewSafeActions.make enforces rebuildable-cache allowlist, excludes logs/trash/orphans, and deduplicates"
  )
  func overviewSafeActionsDecisionsAndDedup() {
    let sim = SimulatorDeviceInfo(
      id: UUID().uuidString, name: "iPhone 16 Pro", runtime: "iOS 18.2", state: "Booted",
      lastBootedAt: nil, bytes: 2_000_000_000)
    let cacheUnit = DriveUnit(
      id: "caches.xcode", title: "Xcode build data", detail: "DerivedData", group: .caches,
      paths: ["/tmp/DerivedData"], removal: .deleteContents, minimumAge: 3600,
      bytes: 1_500_000_000, folders: 0, partial: false)
    let logsUnit = DriveUnit(
      id: "caches.logs", title: "Logs", detail: "Diagnostic logs", group: .caches,
      paths: ["/tmp/Logs"], removal: .deleteContents, minimumAge: 86_400,
      bytes: 500_000_000, folders: 0, partial: false)
    let tempUnit = DriveUnit(
      id: "caches.temporary", title: "Temporary files", detail: "Scratch", group: .caches,
      paths: ["/tmp/T"], removal: .deleteContents, minimumAge: 21_600,
      bytes: 500_000_000, folders: 0, partial: false)
    let trashUnit = DriveUnit(
      id: "trash", title: "Trash", detail: "Deleted items", group: .trash,
      paths: ["/tmp/.Trash"], removal: .emptyTrash, minimumAge: 0,
      bytes: 500_000_000, folders: 0, partial: false)
    let workload = ResourceConsumer(
      id: "workload:tsc", kind: .workload, name: "tsc --watch", iconName: "tsc",
      processIDs: [5555], memoryBytes: 600_000_000, cpuPercent: 85, directory: "/tmp/proj",
      isPaused: false, threadID: nil)

    // 1. Logs and temporary scratch alone MUST NOT trigger safe.caches even above 250 MB.
    let logsOnly = OverviewSafeActions.make(
      .init(
        bootedSimulators: [], driveUnits: [logsUnit, tempUnit, trashUnit], coveredDriveUnitIDs: [],
        dockerAvailable: false, dockerRebuildableBytes: 0, unexcludedSpotlightDirs: [],
        consumers: [], backgroundedConsumerIDs: [], runawayConsumerID: nil, home: "/Users/test"),
      language: .en)
    #expect(logsOnly.isEmpty)

    // 2. Real rebuildable cache + simulators + docker + spotlight + workload.
    let all = OverviewSafeActions.make(
      .init(
        bootedSimulators: [sim], driveUnits: [cacheUnit, logsUnit, tempUnit, trashUnit],
        coveredDriveUnitIDs: [], dockerAvailable: true, dockerRebuildableBytes: 1_200_000_000,
        unexcludedSpotlightDirs: ["/Users/test/.npm", "/Users/test/.cache"],
        consumers: [workload], backgroundedConsumerIDs: [], runawayConsumerID: nil,
        home: "/Users/test"),
      language: .vi)

    let ids = all.map(\.id)
    #expect(
      ids == [
        "safe.simulators", "safe.caches", "safe.docker", "safe.spotlight", "safe.background",
      ])
    if case .cleanCaches(let selectedUnits) = all.first(where: { $0.id == "safe.caches" })?.kind {
      #expect(selectedUnits.map(\.id) == ["caches.xcode"])
    } else {
      Issue.record("Expected safe.caches action")
    }
    #expect(all.first { $0.id == "safe.simulators" }?.requiresConfirmation == false)
    #expect(all.first { $0.id == "safe.spotlight" }?.requiresConfirmation == false)
    #expect(all.first { $0.id == "safe.background" }?.requiresConfirmation == false)
    #expect(all.first { $0.id == "safe.caches" }?.requiresConfirmation == true)
    #expect(all.first { $0.id == "safe.docker" }?.requiresConfirmation == true)
    #expect(!ids.contains("safe.trash"))
    #expect(!ids.contains("safe.leftovers"))
    #expect(all.first { $0.id == "safe.simulators" }?.title == "Tắt các iOS Simulator đang bật")
    #expect(all.first { $0.id == "safe.caches" }?.title == "Dọn bộ nhớ đệm có thể tạo lại")

    // 3. When disk problem card covers caches and runaway covers workload: deduplicated!
    let deduped = OverviewSafeActions.make(
      .init(
        bootedSimulators: [], driveUnits: [cacheUnit, trashUnit],
        coveredDriveUnitIDs: ["caches.xcode", "trash"],
        dockerAvailable: false, dockerRebuildableBytes: 5_000_000_000,
        unexcludedSpotlightDirs: [], consumers: [workload], backgroundedConsumerIDs: [],
        runawayConsumerID: workload.id, home: "/Users/test"),
      language: .en)
    #expect(deduped.isEmpty)
  }

  @Test(
    "OverviewSafeActions.statusMessage enforces per-operation provenance and localizes Docker in VI"
  )
  func overviewSafeActionsStatusMessageScoping() {
    let dockerToken = UUID()
    let otherDockerToken = UUID()
    let driveToken = UUID()
    let otherDriveToken = UUID()

    // 1. Background action uses its own captured BlitzStatusMessage (never overwritten by unrelated shared messages).
    let afterBackgroundFailure = OverviewSafeActions.statusMessage(
      lastAction: .background,
      simulatorResult: nil,
      spotlightResult: nil,
      backgroundResult: .init(
        text: "tsc changed or exited. The list is refreshed.", tone: .warning),
      dockerIsCleaning: false,
      dockerCleanupResult: .init(
        token: dockerToken,
        message: .init(
          text: DockerStorageModel.formattedCleanupMessage(
            reclaimed: 1_200_000_000, language: .vi), tone: .good)),
      expectedDockerToken: dockerToken,
      driveBusyID: nil,
      driveRemovalResult: nil,
      expectedDriveToken: nil)
    #expect(afterBackgroundFailure?.tone == .warning)
    #expect(afterBackgroundFailure?.text.contains("changed or exited") == true)

    // 2. Vietnamese Docker success & error messages flow cleanly when token matches; mismatched token is ignored!
    let dockerSuccessVI = OverviewSafeActions.statusMessage(
      lastAction: .docker,
      simulatorResult: nil,
      spotlightResult: nil,
      backgroundResult: nil,
      dockerIsCleaning: false,
      dockerCleanupResult: .init(
        token: dockerToken,
        message: .init(
          text: DockerStorageModel.formattedCleanupMessage(
            reclaimed: 1_200_000_000, language: .vi), tone: .good)),
      expectedDockerToken: dockerToken,
      driveBusyID: nil,
      driveRemovalResult: nil,
      expectedDriveToken: nil)
    #expect(dockerSuccessVI?.tone == .good)
    #expect(dockerSuccessVI?.text.contains("Docker đã giải phóng") == true)
    #expect(dockerSuccessVI?.text.contains("Container và volume được giữ nguyên.") == true)

    let mismatchedDocker = OverviewSafeActions.statusMessage(
      lastAction: .docker,
      simulatorResult: nil,
      spotlightResult: nil,
      backgroundResult: nil,
      dockerIsCleaning: false,
      dockerCleanupResult: .init(
        token: otherDockerToken, message: .init(text: "Other prune", tone: .good)),
      expectedDockerToken: dockerToken,
      driveBusyID: nil,
      driveRemovalResult: nil,
      expectedDriveToken: nil)
    #expect(mismatchedDocker == nil)

    let dockerErrorVI = OverviewSafeActions.statusMessage(
      lastAction: .docker,
      simulatorResult: nil,
      spotlightResult: nil,
      backgroundResult: nil,
      dockerIsCleaning: false,
      dockerCleanupResult: .init(
        token: dockerToken,
        message: .init(
          text: DockerStorageError.commandFailed("daemon down").localizedMessage(in: .vi),
          tone: .warning)),
      expectedDockerToken: dockerToken,
      driveBusyID: nil,
      driveRemovalResult: nil,
      expectedDriveToken: nil)
    #expect(dockerErrorVI == .init(text: "Lỗi Docker: daemon down", tone: .warning))
    #expect(
      DockerStorageError.remoteEndpointUnsupported.localizedMessage(in: .vi)
        .contains("Unix socket cục bộ"))

    // 3. Drive cache result requires matching operation token so another tab's removal cannot leak in.
    let mismatchedDrive = OverviewSafeActions.statusMessage(
      lastAction: .caches,
      simulatorResult: nil,
      spotlightResult: nil,
      backgroundResult: nil,
      dockerIsCleaning: false,
      dockerCleanupResult: nil,
      expectedDockerToken: nil,
      driveBusyID: nil,
      driveRemovalResult: .init(
        token: otherDriveToken, message: .init(text: "Unrelated cleanup", tone: .good)),
      expectedDriveToken: driveToken)
    #expect(mismatchedDrive == nil)

    let matchedDrive = OverviewSafeActions.statusMessage(
      lastAction: .caches,
      simulatorResult: nil,
      spotlightResult: nil,
      backgroundResult: nil,
      dockerIsCleaning: false,
      dockerCleanupResult: nil,
      expectedDockerToken: nil,
      driveBusyID: nil,
      driveRemovalResult: .init(
        token: driveToken, message: .init(text: "Cleaned 2 caches.", tone: .good)),
      expectedDriveToken: driveToken)
    #expect(matchedDrive == .init(text: "Cleaned 2 caches.", tone: .good))

    // 4. Overlapping simulator shutdown completing after Spotlight exclusion does NOT overwrite Spotlight feedback.
    let spotlightStillShown = OverviewSafeActions.statusMessage(
      lastAction: .spotlight,
      simulatorResult: .init(text: "Shut down 1 simulator (iPhone 16 Pro).", tone: .good),
      spotlightResult: .init(text: "Excluded 1 folder from Spotlight.", tone: .good),
      backgroundResult: nil,
      dockerIsCleaning: false,
      dockerCleanupResult: nil,
      expectedDockerToken: nil,
      driveBusyID: nil,
      driveRemovalResult: nil,
      expectedDriveToken: nil)
    #expect(spotlightStillShown?.text == "Excluded 1 folder from Spotlight.")
  }

  @Test(
    "BackgroundedProcessTracker survives app restart and reconciles exited, replaced, and live processes"
  )
  func backgroundedProcessTrackerLifecycleAndLiveProbe() throws {
    let tmpDir = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-bg-tracker-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmpDir) }
    let storeURL = tmpDir.appendingPathComponent("backgrounded-processes.json")

    let idA = DevProcessIdentity(
      process: .init(
        processID: 1001, owner: getuid(), startSeconds: 100, startMicroseconds: 0, state: 0),
      executable: "/usr/local/bin/node")
    let idAReusedPID = DevProcessIdentity(
      process: .init(
        processID: 1001, owner: getuid(), startSeconds: 200, startMicroseconds: 0, state: 0),
      executable: "/usr/local/bin/node")
    let idReplacement = DevProcessIdentity(
      process: .init(
        processID: 2002, owner: getuid(), startSeconds: 300, startMicroseconds: 0, state: 0),
      executable: "/usr/local/bin/node")
    let consumerA = ResourceConsumer(
      id: "workload:tsc:/tmp/proj", kind: .workload, name: "tsc", iconName: "tsc",
      processIDs: [1001], memoryBytes: 100_000_000, cpuPercent: 60, directory: "/tmp/proj",
      isPaused: false, threadID: nil)
    let consumerReplacement = ResourceConsumer(
      id: "workload:tsc:/tmp/proj", kind: .workload, name: "tsc", iconName: "tsc",
      processIDs: [2002], memoryBytes: 100_000_000, cpuPercent: 60, directory: "/tmp/proj",
      isPaused: false, threadID: nil)

    // 1. Record backgrounded process -> persists to disk -> survives simulated app restart.
    var tracker1 = BackgroundedProcessTracker(
      storeURL: storeURL, priorityState: { _ in .backgrounded }, readIdentity: { _ in nil })
    tracker1.record([idA])
    #expect(FileManager.default.fileExists(atPath: storeURL.path))

    var afterRestart = BackgroundedProcessTracker(
      storeURL: storeURL,
      priorityState: { pid in pid == 1001 ? .backgrounded : .normal },
      readIdentity: { _ in nil })
    let restored = afterRestart.reconcile(
      consumers: [consumerA], liveIdentities: [1001: idA])
    #expect(restored == [consumerA.id])

    // 2. Transient scan omission or failed priority probe preserves the persisted record so a later
    //    successful scan (and even a subsequent relaunch) recovers the Normal priority action.
    var transient = BackgroundedProcessTracker(
      storeURL: storeURL, priorityState: { _ in .unavailable }, readIdentity: { _ in nil })
    _ = transient.reconcile(consumers: [], liveIdentities: [:])
    #expect(transient.tracked[1001] == idA)
    #expect(FileManager.default.fileExists(atPath: storeURL.path))
    var recoveredAfterRelaunch = BackgroundedProcessTracker(
      storeURL: storeURL, priorityState: { _ in .backgrounded }, readIdentity: { _ in nil })
    #expect(
      recoveredAfterRelaunch.reconcile(consumers: [consumerA], liveIdentities: [1001: idA]) == [
        consumerA.id
      ])

    // 3. Confirmed exit + replacement workload with identical consumer ID (different PID) does NOT inherit stale backgrounded state.
    var afterExitTracker = BackgroundedProcessTracker(
      storeURL: storeURL,
      priorityState: { pid in pid == 1001 ? .exited : .normal },
      readIdentity: { _ in nil })
    let afterReplacement = afterExitTracker.reconcile(
      consumers: [consumerReplacement], liveIdentities: [2002: idReplacement])
    #expect(afterReplacement.isEmpty)
    #expect(afterExitTracker.tracked.isEmpty)

    // 4. PID reuse (same PID, newer start time) is discarded.
    afterExitTracker.record([idA])
    var reuseTracker = BackgroundedProcessTracker(
      storeURL: storeURL, priorityState: { _ in .backgrounded }, readIdentity: { _ in nil })
    let afterPIDReuse = reuseTracker.reconcile(
      consumers: [consumerA], liveIdentities: [1001: idAReusedPID])
    #expect(afterPIDReuse.isEmpty)

    // 5. External priority restoration (.normal) clears membership.
    var externalRestore = BackgroundedProcessTracker(
      storeURL: storeURL, priorityState: { _ in .normal }, readIdentity: { _ in nil })
    externalRestore.record([idA])
    #expect(externalRestore.reconcile(consumers: [consumerA], liveIdentities: [1001: idA]).isEmpty)

    // 6. Real kernel round-trip on a disposable child process verifies Darwin PRIO_DARWIN_BG detection.
    let proc = Process()
    proc.executableURL = URL(fileURLWithPath: "/bin/sleep")
    proc.arguments = ["5"]
    try proc.run()
    defer { proc.terminate() }
    let pid = proc.processIdentifier
    #expect(ProcessPriorityProbe.state(of: pid) == .normal)
    #expect(setpriority(PRIO_DARWIN_PROCESS, id_t(pid), PRIO_DARWIN_BG) == 0)
    #expect(ProcessPriorityProbe.state(of: pid) == .backgrounded)
    #expect(setpriority(PRIO_DARWIN_PROCESS, id_t(pid), 0) == 0)
    #expect(ProcessPriorityProbe.state(of: pid) == .normal)
  }

  @Test("OverviewSafeActions.simulatorProcessSignature detects PID replacement at constant count")
  func simulatorProcessSignatureDetectsReplacement() {
    func proc(_ pid: Int32, _ name: String) -> ResourceProcess {
      ResourceProcess(
        processID: pid, parentProcessID: 1, name: name, owner: "me", directory: nil,
        memoryBytes: 1_000, cpuPercent: 1, isTool: true, executable: "/usr/bin/\(name)")
    }
    let before = [proc(10, "Finder"), proc(20, "launchd_sim")]
    let after = [proc(10, "Finder"), proc(99, "launchd_sim")]
    #expect(before.count == after.count)
    #expect(
      OverviewSafeActions.simulatorProcessSignature(resources: before)
        != OverviewSafeActions.simulatorProcessSignature(resources: after))
  }

  @Test("OverviewSafeActionsModel excludes Spotlight cache dirs in disposable home")
  @MainActor
  func overviewSafeActionsModelExcludesSpotlight() throws {
    let tmpHome = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-safe-home-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmpHome) }
    let npmDir = tmpHome.appendingPathComponent(".npm")
    try FileManager.default.createDirectory(at: npmDir, withIntermediateDirectories: true)

    let model = OverviewSafeActionsModel(home: tmpHome.path)
    model.refresh(resources: [])
    #expect(model.unexcludedSpotlightDirs.contains(npmDir.path))

    model.excludeSpotlight(model.unexcludedSpotlightDirs)
    #expect(model.unexcludedSpotlightDirs.isEmpty)
    #expect(
      FileManager.default.fileExists(
        atPath: npmDir.appendingPathComponent(".metadata_never_index").path))
    #expect(model.spotlightResult?.tone == .good)
  }

  @Test("OverviewSafeActionsModel.shutdownSimulators reports success, partial failure, and failure")
  @MainActor
  func overviewSafeActionsModelShutdownSimulators() async throws {
    let id1 = UUID().uuidString
    let id2 = UUID().uuidString
    let d1 = SimulatorDeviceInfo(
      id: id1, name: "iPhone 16 Pro", runtime: "iOS 18.2", state: "Booted", lastBootedAt: nil,
      bytes: 1_000)
    let d2 = SimulatorDeviceInfo(
      id: id2, name: "iPhone 15", runtime: "iOS 18.2", state: "Booted", lastBootedAt: nil,
      bytes: 1_000)

    // 1. Success for 1 booted device.
    final class SingleSimStub: @unchecked Sendable {
      var shutDown = false
      let id: String
      init(_ id: String) { self.id = id }
      func run(_ req: DeveloperCommand.Request) -> CleanupCommandResult {
        if req.arguments == ["simctl", "shutdown", id] {
          shutDown = true
          return .init(status: 0, output: "", failure: nil)
        }
        let state = shutDown ? "Shutdown" : "Booted"
        let json = """
          {"devices":{"com.apple.CoreSimulator.SimRuntime.iOS-18-2":[{"udid":"\(id)","name":"iPhone 16 Pro","state":"\(state)","dataPathSize":1000}]}}
          """
        return .init(status: 0, output: json, failure: nil)
      }
    }
    let stub1 = SingleSimStub(id1)
    let model1 = OverviewSafeActionsModel(
      simulatorService: SimulatorDeviceService(run: stub1.run))
    model1.shutdownSimulators([d1])
    for _ in 0..<80 where model1.busyIDs.contains("safe.simulators") {
      try await Task.sleep(for: .milliseconds(25))
    }
    #expect(model1.bootedSimulators.isEmpty)
    #expect(model1.simulatorResult?.tone == .good)
    #expect(model1.simulatorResult?.text.contains("iPhone 16 Pro") == true)

    // 2. Partial failure (d1 succeeds, d2 fails).
    final class PartialSimStub: @unchecked Sendable {
      var d1Down = false
      let id1: String
      let id2: String
      init(_ id1: String, _ id2: String) {
        self.id1 = id1
        self.id2 = id2
      }
      func run(_ req: DeveloperCommand.Request) -> CleanupCommandResult {
        if req.arguments == ["simctl", "shutdown", id1] {
          d1Down = true
          return .init(status: 0, output: "", failure: nil)
        }
        if req.arguments == ["simctl", "shutdown", id2] {
          return .init(status: 1, output: "", failure: "busy")
        }
        let s1 = d1Down ? "Shutdown" : "Booted"
        let json = """
          {"devices":{"com.apple.CoreSimulator.SimRuntime.iOS-18-2":[
            {"udid":"\(id1)","name":"iPhone 16 Pro","state":"\(s1)","dataPathSize":1000},
            {"udid":"\(id2)","name":"iPhone 15","state":"Booted","dataPathSize":1000}
          ]}}
          """
        return .init(status: 0, output: json, failure: nil)
      }
    }
    let stub2 = PartialSimStub(id1, id2)
    let model2 = OverviewSafeActionsModel(
      simulatorService: SimulatorDeviceService(run: stub2.run))
    model2.shutdownSimulators([d1, d2])
    for _ in 0..<80 where model2.busyIDs.contains("safe.simulators") {
      try await Task.sleep(for: .milliseconds(25))
    }
    #expect(model2.bootedSimulators.count == 1)
    #expect(model2.simulatorResult?.tone == .warning)

    // 3. Complete failure + post-shutdown listing error preserves booted device for retry and exposes scan error.
    final class FailingListStub: @unchecked Sendable {
      var failListing = false
      let id: String
      init(_ id: String) { self.id = id }
      func run(_ req: DeveloperCommand.Request) -> CleanupCommandResult {
        if req.arguments == ["simctl", "shutdown", id] {
          return .init(status: 1, output: "", failure: "busy")
        }
        if failListing {
          return .init(status: 1, output: "", failure: "simctl list failed")
        }
        let json = """
          {"devices":{"com.apple.CoreSimulator.SimRuntime.iOS-18-2":[{"udid":"\(id)","name":"iPhone 16 Pro","state":"Booted","dataPathSize":1000}]}}
          """
        return .init(status: 0, output: json, failure: nil)
      }
    }
    let failStub = FailingListStub(id1)
    let failModel = OverviewSafeActionsModel(
      simulatorService: SimulatorDeviceService(run: failStub.run))
    let simProc = ResourceProcess(
      processID: 777, parentProcessID: 1, name: "launchd_sim", owner: "me", directory: nil,
      memoryBytes: 1_000, cpuPercent: 1, isTool: true, executable: "/usr/bin/launchd_sim")

    // Initial scan succeeds -> populates bootedSimulators and lastSimulatorScanAt.
    failModel.refresh(resources: [simProc], force: true)
    for _ in 0..<40 where failModel.bootedSimulators.isEmpty {
      try await Task.sleep(for: .milliseconds(15))
    }
    #expect(failModel.bootedSimulators.count == 1)
    let initialScanAt = try #require(failModel.lastSimulatorScanAt)

    // Subsequent scan fails -> preserves bootedSimulators, keeps timestamp, sets simulatorScanError.
    failStub.failListing = true
    failModel.refresh(resources: [simProc], force: true)
    for _ in 0..<40 where failModel.simulatorScanError == nil {
      try await Task.sleep(for: .milliseconds(15))
    }
    #expect(failModel.bootedSimulators.count == 1)
    #expect(failModel.lastSimulatorScanAt == initialScanAt)
    #expect(failModel.simulatorScanError != nil)

    // Failed shutdown followed by failing post-shutdown list -> device stays visible for retry!
    failModel.shutdownSimulators([d1])
    for _ in 0..<80 where failModel.busyIDs.contains("safe.simulators") {
      try await Task.sleep(for: .milliseconds(25))
    }
    #expect(failModel.simulatorResult?.tone == .warning)
    #expect(failModel.bootedSimulators.map(\.id) == [id1])
    #expect(failModel.lastSimulatorScanAt == initialScanAt)
    #expect(failModel.simulatorScanError != nil)
  }

  @Test("OverviewSafeActionsModel keeps simulator and Spotlight results separate when overlapping")
  @MainActor
  func overviewSafeActionsModelOverlappingSimulatorAndSpotlight() async throws {
    let tmpHome = FileManager.default.temporaryDirectory
      .appendingPathComponent("blitzclean-overlap-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: tmpHome) }
    let npmDir = tmpHome.appendingPathComponent(".npm")
    try FileManager.default.createDirectory(at: npmDir, withIntermediateDirectories: true)

    let id = UUID().uuidString
    let device = SimulatorDeviceInfo(
      id: id, name: "iPhone 16 Pro", runtime: "iOS 18.2", state: "Booted", lastBootedAt: nil,
      bytes: 1_000)
    final class SlowSimStub: @unchecked Sendable {
      var shutDown = false
      let id: String
      init(_ id: String) { self.id = id }
      func run(_ req: DeveloperCommand.Request) -> CleanupCommandResult {
        if req.arguments == ["simctl", "shutdown", id] {
          Thread.sleep(forTimeInterval: 0.1)
          shutDown = true
          return .init(status: 0, output: "", failure: nil)
        }
        let state = shutDown ? "Shutdown" : "Booted"
        let json = """
          {"devices":{"com.apple.CoreSimulator.SimRuntime.iOS-18-2":[{"udid":"\(id)","name":"iPhone 16 Pro","state":"\(state)","dataPathSize":1000}]}}
          """
        return .init(status: 0, output: json, failure: nil)
      }
    }
    let slowStub = SlowSimStub(id)
    let model = OverviewSafeActionsModel(
      home: tmpHome.path,
      simulatorService: SimulatorDeviceService(run: slowStub.run))
    model.refresh(resources: [])

    // Start slow simulator shutdown, then immediately exclude Spotlight caches while shutdown is in flight.
    model.shutdownSimulators([device])
    model.excludeSpotlight(model.unexcludedSpotlightDirs)
    let spotlightAfterRun = try #require(model.spotlightResult)

    for _ in 0..<80 where model.busyIDs.contains("safe.simulators") {
      try await Task.sleep(for: .milliseconds(25))
    }
    #expect(model.simulatorResult?.tone == .good)
    #expect(model.spotlightResult == spotlightAfterRun)
  }
}
