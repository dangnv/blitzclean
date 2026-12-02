import AppKit
import SwiftUI

/// Official Đmobi corporate identity and attribution metadata, aligned with `dmobi.tech`.
enum CompanyBrand {
  struct Product: Identifiable, Equatable, Sendable {
    let id: String
    let nameEN: String
    let nameVI: String
    let taglineEN: String
    let taglineVI: String
    let url: URL
    let symbol: String

    func name(in language: AppLanguage) -> String {
      language == .vi ? nameVI : nameEN
    }

    func tagline(in language: AppLanguage) -> String {
      language == .vi ? taglineVI : taglineEN
    }
  }

  struct OpenSourceCredit: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let license: String
    let notice: String
    let url: URL
    let resourceName: String
    let fallbackLicenseText: String

    func resolvedLicenseText(in bundle: Bundle = .main) -> String {
      if let resourceURL = bundle.url(forResource: resourceName, withExtension: "txt"),
        let text = try? String(contentsOf: resourceURL, encoding: .utf8),
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      {
        return text
      }
      return fallbackLicenseText
    }
  }

  static let brandName = "Đmobi"
  static let domain = "dmobi.tech"
  static let websiteURL = URL(string: "https://dmobi.tech")!
  static let contactEmail = "contact@dmobi.tech"
  static let contactMailtoURL = URL(string: "mailto:contact@dmobi.tech")!
  static let foundedYear = 2022
  static let taxID = "0109894972"
  static let copyrightYear = 2026

  static func legalName(in language: AppLanguage = L10n.currentLanguage) -> String {
    switch language {
    case .en: "DMOBI Technology Company Limited"
    case .vi: "Công ty TNHH Công nghệ DMOBI"
    }
  }

  static func location(in language: AppLanguage = L10n.currentLanguage) -> String {
    switch language {
    case .en: "Hanoi, Vietnam"
    case .vi: "Hà Nội, Việt Nam"
    }
  }

  static func tagline(in language: AppLanguage = L10n.currentLanguage) -> String {
    L10n.tr(
      "Building & publishing applied AI and practical software products across macOS, Mobile, Smart TV, and Web.",
      language: language)
  }

  static func copyrightNotice(in language: AppLanguage = L10n.currentLanguage) -> String {
    L10n.format(
      "© %d %@ (%@). All rights reserved.",
      copyrightYear, brandName, legalName(in: language), language: language)
  }

  static let products: [Product] = [
    .init(
      id: "mewtor",
      nameEN: "Mewtor",
      nameVI: "Mewtor",
      taglineEN: "Applied AI English practice from real book pages",
      taglineVI: "Ứng dụng AI tự luyện tiếng Anh từ trang sách thật",
      url: URL(string: "https://mewtor.philcampus.com")!,
      symbol: "book.pages"),
    .init(
      id: "tunehoptv",
      nameEN: "TuneHop TV",
      nameVI: "Bật TV",
      taglineEN: "Cross-platform personal M3U IPTV & radio player",
      taglineVI: "Trình phát M3U IPTV & Radio cá nhân đa nền tảng",
      url: URL(string: "https://tunehoptv.xoplay.fun")!,
      symbol: "tv"),
  ]

  static let openSourceCredits: [OpenSourceCredit] = [
    .init(
      id: "blitzclean-base",
      name: "BlitzClean",
      license: "MIT License",
      notice: "Copyright (c) 2026 BlitzReels, BlitzClean & Buildkeep contributors",
      url: AppBrand.repositoryURL,
      resourceName: "BlitzClean-LICENSE",
      fallbackLicenseText: """
        MIT License

        Copyright (c) 2026 BlitzReels and BlitzClean contributors
        Copyright (c) 2026 Buildkeep contributors

        Permission is hereby granted, free of charge, to any person obtaining a copy
        of this software and associated documentation files (the "Software"), to deal
        in the Software without restriction, including without limitation the rights
        to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
        copies of the Software, and to permit persons to whom the Software is
        furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all
        copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
        IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
        FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
        AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
        LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
        OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
        SOFTWARE.
        """),
    .init(
      id: "sparkle",
      name: "Sparkle",
      license: "MIT License",
      notice:
        "Copyright (c) 2006-2017 Andy Matuschak, Elgato Systems, Kornel Lesiński, Mayur Pawashe & contributors",
      url: URL(string: "https://sparkle-project.org")!,
      resourceName: "Sparkle-LICENSE",
      fallbackLicenseText: """
        Copyright (c) 2006-2013 Andy Matuschak.
        Copyright (c) 2009-2013 Elgato Systems GmbH.
        Copyright (c) 2011-2014 Kornel Lesiński.
        Copyright (c) 2015-2017 Mayur Pawashe.
        Copyright (c) 2014 C.W. Betts.
        Copyright (c) 2014 Petroules Corporation.
        Copyright (c) 2014 Big Nerd Ranch.
        All rights reserved.

        Permission is hereby granted, free of charge, to any person obtaining a copy of
        this software and associated documentation files (the "Software"), to deal in
        the Software without restriction, including without limitation the rights to
        use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of
        the Software, and to permit persons to whom the Software is furnished to do so,
        subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all
        copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
        IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS
        FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
        COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER
        IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN
        CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

        External notices included with Sparkle: bsdiff 4.3 (Copyright 2003-2005 Colin Percival),
        sais-lite (Copyright (c) 2008-2010 Yuta Mori), Ed25519 (Copyright (c) 2015 Orson Peters),
        and SUSignatureVerifier.m (Copyright (c) 2011 Mark Hamlin).
        """),
    .init(
      id: "orphanbar",
      name: "OrphanBar",
      license: "MIT License",
      notice: "Copyright (c) 2026 Mohammed M. Abdelgwad",
      url: URL(string: "https://github.com/scr2em/orphan-bar")!,
      resourceName: "OrphanBar-LICENSE",
      fallbackLicenseText: """
        MIT License

        Copyright (c) 2026 Mohammed M. Abdelgwad

        Permission is hereby granted, free of charge, to any person obtaining a copy
        of this software and associated documentation files (the "Software"), to deal
        in the Software without restriction, including without limitation the rights
        to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
        copies of the Software, and to permit persons to whom the Software is
        furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all
        copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
        IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
        FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
        AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
        LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
        OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
        SOFTWARE.
        """),
  ]

  static var currentArchitecture: String {
    #if arch(arm64)
      return "Apple Silicon (arm64)"
    #elseif arch(x86_64)
      return "Intel (x86_64)"
    #else
      return "macOS"
    #endif
  }

  static var currentOSVersion: String {
    let v = ProcessInfo.processInfo.operatingSystemVersion
    return v.patchVersion > 0
      ? "macOS \(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
      : "macOS \(v.majorVersion).\(v.minorVersion)"
  }

  static func diagnosticSummary(
    appName: String = AppBrand.name,
    version: String = AppBrand.versionSummary,
    osVersion: String = currentOSVersion,
    architecture: String = currentArchitecture,
    language: AppLanguage = L10n.currentLanguage
  ) -> String {
    "\(appName) \(version) · \(osVersion) · \(architecture) · \(language.rawValue.uppercased()) · \(domain)"
  }
}

// MARK: - Native Đmobi Vector Mark (matches dmobi.tech DmobiLogo.tsx)

/// The geometric 'D' stem from `dmobi.tech/public/logo-mark.svg` (`viewBox="6 10 48 44"`).
private struct DmobiStemShape: Shape {
  func path(in rect: CGRect) -> Path {
    func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
      CGPoint(
        x: rect.minX + ((x - 6) / 48) * rect.width,
        y: rect.minY + ((y - 10) / 44) * rect.height)
    }
    let sx = rect.width / 48
    let sy = rect.height / 44

    var p = Path()
    p.move(to: pt(14, 27))
    p.addLine(to: pt(14, 13))
    p.addCurve(to: pt(17, 10), control1: pt(14, 11.3), control2: pt(15.3, 10))
    p.addLine(to: pt(31, 10))
    p.addCurve(to: pt(53.5, 32), control1: pt(44.5, 10), control2: pt(53.5, 19.2))
    p.addCurve(to: pt(31, 54), control1: pt(53.5, 44.8), control2: pt(44.5, 54))
    p.addLine(to: pt(17, 54))
    p.addCurve(to: pt(14, 51), control1: pt(15.3, 54), control2: pt(14, 52.7))
    p.addLine(to: pt(14, 37))
    p.addLine(to: pt(24, 37))
    p.addLine(to: pt(24, 43.5))
    p.addLine(to: pt(31, 43.5))
    // Inner right semicircle from (31, 43.5) counterclockwise through (42.5, 32) to (31, 20.5).
    // Cubic Bezier approximation of a 90° arc uses k = 0.55228475 * radius (11.5 -> 6.351).
    let k: CGFloat = 11.5 * 0.55228475
    p.addCurve(
      to: pt(42.5, 32),
      control1: pt(31 + k, 43.5),
      control2: pt(42.5, 32 + k))
    p.addCurve(
      to: pt(31, 20.5),
      control1: pt(42.5, 32 - k),
      control2: pt(31 + k, 20.5))
    p.addLine(to: pt(24, 20.5))
    p.addLine(to: pt(24, 27))
    p.closeSubpath()
    _ = (sx, sy)
    return p
  }
}

/// The slanted gradient crossbar of the Vietnamese 'Đ' in `dmobi.tech`.
private struct DmobiCrossbarShape: Shape {
  func path(in rect: CGRect) -> Path {
    func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
      CGPoint(
        x: rect.minX + ((x - 6) / 48) * rect.width,
        y: rect.minY + ((y - 10) / 44) * rect.height)
    }
    var p = Path()
    p.move(to: pt(8.5, 29))
    p.addLine(to: pt(33, 29))
    p.addLine(to: pt(35.5, 35))
    p.addLine(to: pt(6, 35))
    p.closeSubpath()
    return p
  }
}

/// Native SwiftUI recreation of `DmobiLogo` from `dmobi.tech` (dark theme).
struct DmobiWordmark: View {
  enum Size {
    case compact
    case standard

    var markHeight: CGFloat { self == .compact ? 14 : 18 }
    var mobiSize: CGFloat { self == .compact ? 17 : 22 }
    var techSize: CGFloat { self == .compact ? 14 : 17.5 }
  }

  var size: Size = .standard

  /// Matches `dmobi.tech` dark theme tokens (#F8FAFC stem, #60A5FA `.tech`, #2563EB -> #06B6D4 -> #10B981 bar).
  private static let stemColor = Color(red: 0.973, green: 0.980, blue: 0.988)
  private static let techAccent = Color(red: 0.376, green: 0.647, blue: 0.980)
  private static let barGradient = LinearGradient(
    stops: [
      .init(color: Color(red: 0.145, green: 0.388, blue: 0.922), location: 0),
      .init(color: Color(red: 0.024, green: 0.714, blue: 0.831), location: 0.5),
      .init(color: Color(red: 0.063, green: 0.725, blue: 0.506), location: 1),
    ],
    startPoint: .leading,
    endPoint: .trailing)

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 0) {
      ZStack {
        DmobiStemShape().fill(Self.stemColor)
        DmobiCrossbarShape().fill(Self.barGradient)
      }
      .frame(width: size.markHeight * (48.0 / 44.0), height: size.markHeight)
      .padding(.trailing, 1.5)
      .alignmentGuide(.firstTextBaseline) { d in d[.bottom] }
      .accessibilityHidden(true)

      Text("MOBI")
        .font(.system(size: size.mobiSize, weight: .heavy))
        .tracking(-0.5)
        .foregroundStyle(.white)

      Text(".tech")
        .font(.system(size: size.techSize, weight: .bold))
        .tracking(-0.3)
        .foregroundStyle(Self.techAccent)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(CompanyBrand.brandName) (\(CompanyBrand.domain))")
  }
}

// MARK: - About Us Page

struct AboutView: View {
  enum DonateTab: String, CaseIterable {
    case vietnam
    case paypal

    func title(in language: AppLanguage) -> String {
      switch self {
      case .vietnam: L10n.tr("Vietnam (QR)", language: language)
      case .paypal: L10n.tr("International (PayPal)", language: language)
      }
    }
  }

  @ObservedObject private var localization = AppLocalization.shared
  @StateObject private var donate: DonateModel
  @State private var donateTab: DonateTab
  @State private var copiedDiagnostics = false
  @State private var copiedEmail = false
  @State private var copiedBankField: String?
  @State private var showingLicenses = false
  @State private var expandedLicenseIDs: Set<String> = []
  @State private var resetDiagnosticsTask: Task<Void, Never>?
  @State private var resetEmailTask: Task<Void, Never>?
  @State private var resetBankTask: Task<Void, Never>?

  init(donate: DonateModel? = nil) {
    _donate = StateObject(wrappedValue: donate ?? DonateModel())
    _donateTab = State(initialValue: AppLocalization.shared.language == .vi ? .vietnam : .paypal)
  }

  private var language: AppLanguage { localization.language }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        appIdentityCard
        companyCard
        if let config = donate.config, config.isVisible {
          donateCard(config)
        }
        legalAndLicensesCard
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(BlitzUI.pagePadding)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .task { donate.refreshIfNeeded() }
    .onChange(of: localization.language) { _, next in
      donateTab = next == .vi ? .vietnam : .paypal
    }
    .onDisappear {
      resetDiagnosticsTask?.cancel()
      resetEmailTask?.cancel()
      resetBankTask?.cancel()
    }
  }

  // MARK: 1. App Identity

  private var appIdentityCard: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack(alignment: .center, spacing: 14) {
        BrandMark()
          .scaleEffect(1.15)
          .frame(width: 46, height: 46)
        VStack(alignment: .leading, spacing: 4) {
          HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(AppBrand.name).font(BlitzType.title)
            Text(L10n.format("Version %@", AppBrand.versionSummary, language: language))
              .font(BlitzType.caption)
              .monospacedDigit()
              .foregroundStyle(BlitzUI.supportingText)
              .padding(.horizontal, 8)
              .padding(.vertical, 2)
              .background(BlitzUI.quietFill)
              .clipShape(Capsule())
          }
          Text(
            L10n.format(
              "%@ · %@ · Local-first Mac utility",
              CompanyBrand.currentOSVersion, CompanyBrand.currentArchitecture, language: language)
          )
          .font(BlitzType.caption)
          .foregroundStyle(BlitzUI.secondaryText)
        }
        Spacer(minLength: 12)
        Button {
          copyDiagnostics()
        } label: {
          Label(
            copiedDiagnostics
              ? L10n.tr("Copied", language: language)
              : L10n.tr("Copy version info", language: language),
            systemImage: copiedDiagnostics ? "checkmark" : "doc.on.doc")
        }
        .blitzButton(.secondary)
        .controlSize(.small)
        .fixedSize()
        .help(L10n.tr("Copy app version and macOS environment for support.", language: language))
      }

      Text(
        L10n.tr(
          "Monitoring and cleanup run locally on your Mac. Optional AI Advisor diagnosis sends only your question and a sanitized system summary to your chosen provider.",
          language: language)
      )
      .font(BlitzType.caption)
      .foregroundStyle(BlitzUI.secondaryText)
      .fixedSize(horizontal: false, vertical: true)
    }
    .blitzCard(padding: 20)
  }

  // MARK: 2. Đmobi Company Card

  private var companyCard: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack(alignment: .center, spacing: 12) {
        VStack(alignment: .leading, spacing: 6) {
          DmobiWordmark(size: .standard)
          Text(CompanyBrand.legalName(in: language))
            .font(BlitzType.rowTitle)
            .foregroundStyle(BlitzUI.primaryText)
        }
        Spacer(minLength: 8)
        Text(L10n.format("Est. %d", CompanyBrand.foundedYear, language: language))
          .font(BlitzType.caption)
          .monospacedDigit()
          .foregroundStyle(BlitzUI.supportingText)
          .padding(.horizontal, 9)
          .padding(.vertical, 3)
          .background(BlitzUI.quietFill)
          .clipShape(Capsule())
      }

      Text(CompanyBrand.tagline(in: language))
        .font(BlitzType.body)
        .foregroundStyle(BlitzUI.supportingText)
        .fixedSize(horizontal: false, vertical: true)

      Text(
        L10n.format(
          "%@ · Tax ID %@", CompanyBrand.location(in: language), CompanyBrand.taxID,
          language: language)
      )
      .font(BlitzType.caption)
      .monospacedDigit()
      .foregroundStyle(BlitzUI.secondaryText)

      VStack(spacing: 0) {
        linkRow(
          symbol: "globe",
          title: L10n.tr("Official website", language: language),
          subtitle: CompanyBrand.domain,
          url: CompanyBrand.websiteURL)
        BlitzRowDivider(leading: 44)
        emailRow
        BlitzRowDivider(leading: 44)
        ecosystemRow
      }
      .padding(4)
      .blitzTable()
    }
    .blitzCard(padding: 20)
  }

  private func linkRow(symbol: String, title: String, subtitle: String, url: URL) -> some View {
    Button {
      NSWorkspace.shared.open(url)
    } label: {
      HStack(spacing: 12) {
        BlitzIconTile(symbol: symbol, tone: .muted, size: 28)
        VStack(alignment: .leading, spacing: 2) {
          Text(title).font(BlitzType.rowTitle)
          Text(subtitle).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
        }
        Spacer(minLength: 8)
        Text(L10n.tr("Visit", language: language))
          .font(BlitzType.caption)
          .foregroundStyle(BlitzUI.supportingText)
        Image(systemName: "arrow.up.right")
          .font(.system(size: 10, weight: .semibold))
          .foregroundStyle(BlitzUI.tertiaryText)
      }
      .padding(.horizontal, 12)
      .frame(minHeight: 50)
      .contentShape(Rectangle())
    }
    .buttonStyle(BlitzRowButtonStyle(radius: 8))
    .help(url.absoluteString)
  }

  private var emailRow: some View {
    HStack(spacing: 12) {
      BlitzIconTile(symbol: "envelope", tone: .muted, size: 28)
      VStack(alignment: .leading, spacing: 2) {
        Text(L10n.tr("Contact & support", language: language)).font(BlitzType.rowTitle)
        Text(CompanyBrand.contactEmail)
          .font(BlitzType.caption)
          .foregroundStyle(BlitzUI.secondaryText)
          .textSelection(.enabled)
      }
      Spacer(minLength: 8)
      Button {
        copyEmail()
      } label: {
        Label(
          copiedEmail
            ? L10n.tr("Copied", language: language)
            : L10n.tr("Copy", language: language),
          systemImage: copiedEmail ? "checkmark" : "doc.on.doc")
      }
      .blitzButton(.quiet)
      .controlSize(.small)
      .fixedSize()
      Button {
        NSWorkspace.shared.open(CompanyBrand.contactMailtoURL)
      } label: {
        Label(L10n.tr("Email", language: language), systemImage: "arrow.up.right")
      }
      .blitzButton(.secondary)
      .controlSize(.small)
      .fixedSize()
    }
    .padding(.horizontal, 12)
    .frame(minHeight: 50)
  }

  private var ecosystemRow: some View {
    HStack(spacing: 12) {
      BlitzIconTile(symbol: "square.grid.2x2", tone: .muted, size: 28)
      VStack(alignment: .leading, spacing: 2) {
        Text(L10n.tr("More from Đmobi", language: language)).font(BlitzType.rowTitle)
        Text(L10n.tr("Proprietary AI & cross-platform products", language: language))
          .font(BlitzType.caption)
          .foregroundStyle(BlitzUI.secondaryText)
      }
      Spacer(minLength: 8)
      HStack(spacing: 6) {
        ForEach(CompanyBrand.products) { product in
          Button {
            NSWorkspace.shared.open(product.url)
          } label: {
            Label(product.name(in: language), systemImage: product.symbol)
          }
          .blitzButton(.secondary)
          .controlSize(.small)
          .fixedSize()
          .help("\(product.name(in: language)) — \(product.tagline(in: language))")
        }
      }
    }
    .padding(.horizontal, 12)
    .frame(minHeight: 50)
  }

  // MARK: 2.5. Donate / Support Card (remote config from promo.dmobi.tech)

  private func donateCard(_ config: DonateConfig) -> some View {
    let vietnam = config.usableVietnam
    let paypal = config.usablePaypal
    let showsTabs = vietnam != nil && paypal != nil
    let activeTab: DonateTab =
      if showsTabs {
        donateTab
      } else if vietnam != nil {
        .vietnam
      } else {
        .paypal
      }

    return VStack(alignment: .leading, spacing: 14) {
      HStack(alignment: .center, spacing: 12) {
        BlitzIconTile(symbol: "heart.fill", tone: .good, size: 28)
        VStack(alignment: .leading, spacing: 2) {
          Text(L10n.tr("Support Đmobi", language: language)).font(BlitzType.section)
          Text(
            L10n.tr(
              "BlitzClean is free to use. If it saves you time, you can support ongoing development.",
              language: language)
          )
          .font(BlitzType.caption)
          .foregroundStyle(BlitzUI.secondaryText)
        }
        Spacer(minLength: 8)
      }

      if showsTabs {
        BlitzSegmentedPicker(
          title: L10n.tr("Donation method", language: language),
          options: DonateTab.allCases,
          selection: $donateTab,
          label: { $0.title(in: language) }
        )
        .frame(maxWidth: 380)
      }

      if activeTab == .vietnam, let vietnam {
        vietnamDonateContent(vietnam)
      } else if let paypal {
        paypalDonateContent(paypal)
      }
    }
    .blitzCard(padding: 20)
  }

  private func vietnamDonateContent(_ vietnam: DonateConfig.Vietnam) -> some View {
    HStack(alignment: .top, spacing: 16) {
      if let image = donate.qrImage {
        Image(nsImage: image)
          .resizable()
          .interpolation(.high)
          .scaledToFit()
          .frame(width: 156, height: 156)
          .padding(8)
          .background(Color.white)
          .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
          .accessibilityLabel(L10n.tr("Vietnam bank QR code", language: language))
      } else if vietnam.validatedQRURL != nil, donate.isLoading {
        VStack(spacing: 8) {
          ProgressView().controlSize(.small)
          Text(L10n.tr("Loading QR…", language: language))
            .font(BlitzType.caption)
            .foregroundStyle(BlitzUI.secondaryText)
        }
        .frame(width: 172, height: 172)
        .background(BlitzUI.quietFill)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
      } else if vietnam.validatedQRURL != nil, !vietnam.hasBankInfo {
        VStack(spacing: 8) {
          Image(systemName: "qrcode")
            .font(.system(size: 24))
            .foregroundStyle(BlitzUI.tertiaryText)
          Text(L10n.tr("QR unavailable offline", language: language))
            .font(BlitzType.caption)
            .foregroundStyle(BlitzUI.secondaryText)
          Button(L10n.tr("Retry", language: language)) {
            donate.refreshIfNeeded(force: true)
          }
          .blitzButton(.secondary)
          .controlSize(.small)
        }
        .frame(width: 172, height: 172)
        .background(BlitzUI.quietFill)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
      }

      VStack(alignment: .leading, spacing: 8) {
        Text(L10n.tr("Scan with any Vietnamese banking app", language: language))
          .font(BlitzType.rowTitle)
        if !vietnam.bankName.isEmpty {
          donateFieldRow(
            label: L10n.tr("Bank", language: language),
            value: vietnam.bankCode.isEmpty
              ? vietnam.bankName : "\(vietnam.bankName) (\(vietnam.bankCode))",
            copyKey: nil)
        }
        if !vietnam.accountName.isEmpty {
          donateFieldRow(
            label: L10n.tr("Account holder", language: language),
            value: vietnam.accountName,
            copyKey: nil)
        }
        if !vietnam.accountNumber.isEmpty {
          donateFieldRow(
            label: L10n.tr("Account number", language: language),
            value: vietnam.accountNumber,
            copyKey: "accountNumber")
        }
        if !vietnam.note.isEmpty {
          donateFieldRow(
            label: L10n.tr("Transfer note", language: language),
            value: vietnam.note,
            copyKey: "note")
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(14)
    .blitzTable()
  }

  private func donateFieldRow(label: String, value: String, copyKey: String?) -> some View {
    HStack(alignment: .center, spacing: 8) {
      VStack(alignment: .leading, spacing: 1) {
        Text(label).font(BlitzType.caption).foregroundStyle(BlitzUI.secondaryText)
        Text(value)
          .font(BlitzType.body)
          .monospacedDigit()
          .textSelection(.enabled)
      }
      Spacer(minLength: 8)
      if let copyKey {
        Button {
          copyBankField(value, key: copyKey)
        } label: {
          Label(
            copiedBankField == copyKey
              ? L10n.tr("Copied", language: language)
              : L10n.tr("Copy", language: language),
            systemImage: copiedBankField == copyKey ? "checkmark" : "doc.on.doc")
        }
        .blitzButton(.quiet)
        .controlSize(.small)
        .fixedSize()
      }
    }
  }

  private func paypalDonateContent(_ paypal: DonateConfig.Paypal) -> some View {
    HStack(alignment: .center, spacing: 14) {
      VStack(alignment: .leading, spacing: 4) {
        Text(
          paypal.label.isEmpty
            ? L10n.tr("International donation via PayPal", language: language)
            : paypal.label
        )
        .font(BlitzType.rowTitle)
        Text(
          paypal.note.isEmpty
            ? L10n.tr("Opens PayPal securely in your browser.", language: language)
            : paypal.note
        )
        .font(BlitzType.caption)
        .foregroundStyle(BlitzUI.secondaryText)
        .fixedSize(horizontal: false, vertical: true)
      }
      Spacer(minLength: 12)
      if let url = paypal.validatedURL {
        Button {
          NSWorkspace.shared.open(url)
        } label: {
          Label(L10n.tr("Donate via PayPal", language: language), systemImage: "arrow.up.right")
        }
        .blitzButton(.accent)
        .controlSize(.regular)
        .fixedSize()
        .help(url.absoluteString)
      }
    }
    .padding(14)
    .blitzTable()
  }

  // MARK: 3. Copyright & Open-Source Attribution

  private var legalAndLicensesCard: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .center, spacing: 8) {
        Text(L10n.tr("Copyright & licenses", language: language)).font(BlitzType.section)
        Spacer()
        Text("MIT License")
          .font(BlitzType.caption)
          .foregroundStyle(BlitzUI.secondaryText)
      }

      Text(CompanyBrand.copyrightNotice(in: language))
        .font(BlitzType.body)
        .foregroundStyle(BlitzUI.primaryText)

      Text(
        L10n.tr(
          "Built and customized by Đmobi on open-source MIT foundations. Original license notices and attributions are preserved below.",
          language: language)
      )
      .font(BlitzType.caption)
      .foregroundStyle(BlitzUI.secondaryText)
      .fixedSize(horizontal: false, vertical: true)

      DisclosureGroup(isExpanded: $showingLicenses) {
        VStack(spacing: 0) {
          ForEach(CompanyBrand.openSourceCredits) { credit in
            creditRow(credit)
            if credit.id != CompanyBrand.openSourceCredits.last?.id {
              BlitzRowDivider(leading: 12)
            }
          }
        }
        .padding(4)
        .blitzTable()
        .padding(.top, 8)
      } label: {
        Text(L10n.tr("Open-source acknowledgments", language: language))
          .font(BlitzType.callout)
          .foregroundStyle(BlitzUI.supportingText)
      }
      .tint(BlitzUI.secondaryText)
    }
    .blitzCard(padding: 20)
  }

  private func creditRow(_ credit: CompanyBrand.OpenSourceCredit) -> some View {
    let expanded = expandedLicenseIDs.contains(credit.id)
    return VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 12) {
        VStack(alignment: .leading, spacing: 2) {
          HStack(spacing: 6) {
            Text(credit.name).font(BlitzType.rowTitle)
            Text(credit.license)
              .font(BlitzType.caption)
              .foregroundStyle(BlitzUI.tertiaryText)
          }
          Text(credit.notice)
            .font(BlitzType.caption)
            .foregroundStyle(BlitzUI.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
        }
        Spacer(minLength: 8)
        Button {
          if expanded {
            expandedLicenseIDs.remove(credit.id)
          } else {
            expandedLicenseIDs.insert(credit.id)
          }
        } label: {
          Text(L10n.tr(expanded ? "Hide license" : "View license", language: language))
        }
        .blitzButton(.secondary)
        .controlSize(.small)

        Button {
          NSWorkspace.shared.open(credit.url)
        } label: {
          HStack(spacing: 4) {
            Text(credit.url.host() ?? "")
              .font(BlitzType.caption)
              .foregroundStyle(BlitzUI.tertiaryText)
            Image(systemName: "arrow.up.right")
              .font(.system(size: 10, weight: .semibold))
              .foregroundStyle(BlitzUI.tertiaryText)
          }
        }
        .buttonStyle(.plain)
        .help(credit.url.absoluteString)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 10)

      if expanded {
        ScrollView {
          Text(credit.resolvedLicenseText())
            .font(.system(size: 11, design: .monospaced))
            .foregroundStyle(BlitzUI.secondaryText)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
        }
        .frame(maxHeight: 180)
        .background(BlitzUI.quietFill)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
      }
    }
  }

  // MARK: Clipboard Helpers

  private func copyDiagnostics() {
    let summary = CompanyBrand.diagnosticSummary(language: language)
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(summary, forType: .string)
    copiedDiagnostics = true
    resetDiagnosticsTask?.cancel()
    resetDiagnosticsTask = Task {
      try? await Task.sleep(for: .seconds(2))
      guard !Task.isCancelled else { return }
      copiedDiagnostics = false
    }
  }

  private func copyEmail() {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(CompanyBrand.contactEmail, forType: .string)
    copiedEmail = true
    resetEmailTask?.cancel()
    resetEmailTask = Task {
      try? await Task.sleep(for: .seconds(2))
      guard !Task.isCancelled else { return }
      copiedEmail = false
    }
  }

  private func copyBankField(_ value: String, key: String) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(value, forType: .string)
    copiedBankField = key
    resetBankTask?.cancel()
    resetBankTask = Task {
      try? await Task.sleep(for: .seconds(2))
      guard !Task.isCancelled else { return }
      copiedBankField = nil
    }
  }
}
