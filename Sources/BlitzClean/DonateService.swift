import AppKit
import Foundation

/// Public Donate configuration fetched from `https://promo.dmobi.tech/v1/donate.json`,
/// managed in `admin.dmobi.tech`.
struct DonateConfig: Codable, Equatable, Sendable {
  struct Vietnam: Codable, Equatable, Sendable {
    let qrImageUrl: String?
    let bankName: String
    let bankCode: String
    let accountNumber: String
    let accountName: String
    let note: String

    var validatedQRURL: URL? {
      guard let raw = qrImageUrl, let url = URL(string: raw),
        DonateTransportPolicy.isAllowedQRURL(url)
      else { return nil }
      return url
    }

    var hasBankInfo: Bool {
      !bankName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        || !accountNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var isUsable: Bool { validatedQRURL != nil || hasBankInfo }
  }

  struct Paypal: Codable, Equatable, Sendable {
    let url: String
    let label: String
    let note: String

    private static let allowedHosts: Set<String> = [
      "paypal.me", "www.paypal.me", "paypal.com", "www.paypal.com",
    ]

    var validatedURL: URL? {
      let raw = url.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !raw.isEmpty, !raw.contains("#"),
        !raw.unicodeScalars.contains(where: {
          CharacterSet.whitespacesAndNewlines.contains($0)
            || $0.value < 32 || $0.value == 127
        }),
        Self.matches(raw, #"(?i)^https://[^/\\?#@:]+(?:[/?#]|$)"#),
        let parsed = URL(string: raw),
        let parts = URLComponents(url: parsed, resolvingAgainstBaseURL: false),
        parsed.scheme?.lowercased() == "https",
        let host = parsed.host?.lowercased(), Self.allowedHosts.contains(host),
        parsed.user == nil, parsed.password == nil, parsed.port == nil
      else { return nil }
      var formParts = parts
      formParts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(
        of: "+", with: "%20")
      let query = formParts.queryItems ?? []
      for item in query {
        let value = item.value ?? ""
        if value.unicodeScalars.contains(where: { $0.value < 32 || $0.value == 127 })
          || Self.matches(value, #"(?i)^\s*(?:[a-z][a-z0-9+.-]*:|//|\\)"#)
          || value.contains("://")
        {
          return nil
        }
      }
      let path = parts.percentEncodedPath
      let nameAmount = #"[A-Za-z0-9]{1,20}(?:/[0-9]{1,7}(?:\.[0-9]{1,2})?(?:[A-Za-z]{3})?)?/?$"#
      if host == "paypal.me" || host == "www.paypal.me" {
        return parts.percentEncodedQuery == nil && Self.matches(path, "^/" + nameAmount)
          ? parsed : nil
      }
      func value(_ key: String) -> String { query.first { $0.name == key }?.value ?? "" }
      let button = Self.matches(value("hosted_button_id"), #"^[A-Za-z0-9]{6,40}$"#)
      let business = Self.matches(
        value("business"),
        #"^(?:[A-Za-z0-9]{6,40}|[^\s@]{1,64}@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+)$"#)
      let allowed =
        (Self.matches(path, #"^/donate/?$"#) && (button || business))
        || Self.matches(path, "^/paypalme/" + nameAmount)
        || Self.matches(path, #"^/ncp/payment/[A-Za-z0-9]{6,40}/?$"#)
        || (Self.matches(path, #"^/cgi-bin/webscr/?$"#)
          && ((value("cmd") == "_donations" && business)
            || (value("cmd") == "_s-xclick" && button)))
      return allowed ? parsed : nil
    }

    private static func matches(_ value: String, _ pattern: String) -> Bool {
      value.range(of: pattern, options: .regularExpression) != nil
    }

    var isUsable: Bool { validatedURL != nil }
  }

  let schemaVersion: Int
  let enabled: Bool
  let updatedAt: String
  let vietnam: Vietnam?
  let paypal: Paypal?

  var usableVietnam: Vietnam? {
    guard enabled, let vietnam, vietnam.isUsable else { return nil }
    return vietnam
  }

  var usablePaypal: Paypal? {
    guard enabled, let paypal, paypal.isUsable else { return nil }
    return paypal
  }

  var isVisible: Bool { usableVietnam != nil || usablePaypal != nil }
}

/// Strict HTTPS host and path allowlist enforced on initial requests, redirects, and final URLs.
enum DonateTransportPolicy {
  static let allowedHost = "promo.dmobi.tech"
  static let endpointPath = "/v1/donate.json"
  static let qrPathPrefix = "/donate/"

  private static func hasAllowedOrigin(_ url: URL) -> Bool {
    url.scheme?.lowercased() == "https"
      && url.host?.lowercased() == allowedHost
      && url.user == nil
      && url.password == nil
      && url.port == nil
  }

  static func isAllowedEndpointURL(_ url: URL) -> Bool {
    hasAllowedOrigin(url) && url.path == endpointPath
  }

  static func isAllowedQRURL(_ url: URL) -> Bool {
    hasAllowedOrigin(url) && url.path.hasPrefix(qrPathPrefix) && url.path.count > qrPathPrefix.count
  }

  static func isAllowedURL(_ url: URL) -> Bool {
    isAllowedEndpointURL(url) || isAllowedQRURL(url)
  }
}

/// Blocks any HTTP redirect that leaves the strict `promo.dmobi.tech` Donate allowlist.
final class DonateSessionDelegate: NSObject, URLSessionTaskDelegate, Sendable {
  func urlSession(
    _ session: URLSession,
    task: URLSessionTask,
    willPerformHTTPRedirection response: HTTPURLResponse,
    newRequest request: URLRequest,
    completionHandler: @escaping @Sendable (URLRequest?) -> Void
  ) {
    guard let nextURL = request.url, DonateTransportPolicy.isAllowedURL(nextURL) else {
      completionHandler(nil)
      return
    }
    completionHandler(request)
  }
}

/// Fetches, validates, and atomically caches the Đmobi Donate configuration and QR image locally.
@MainActor
final class DonateModel: ObservableObject {
  struct FetchResponse: Sendable {
    let statusCode: Int
    let data: Data
    let etag: String?
  }

  typealias DataLoader = @Sendable (URLRequest) async throws -> FetchResponse

  static let defaultEndpoint = URL(string: "https://promo.dmobi.tech/v1/donate.json")!
  static let maxQRBytes = 2 * 1_024 * 1_024
  private static let maxJSONBytes = 64 * 1_024
  /// Upper bound for the single atomic cache envelope holding JSON metadata + base64 QR bytes.
  private static let maxCacheEnvelopeBytes = maxJSONBytes + (maxQRBytes * 2)
  private static let refreshInterval: TimeInterval = 5 * 60

  @Published private(set) var config: DonateConfig?
  @Published private(set) var qrImage: NSImage?
  @Published private(set) var isLoading = false

  private let endpoint: URL
  private let cacheURL: URL
  private let loader: DataLoader
  private var etag: String?
  private var cachedQRSource: String?
  private var cachedQRData: Data?
  private var lastFetchedAt: Date?
  private var activeTask: Task<Void, Never>?

  /// Config, ETag, QR source URL, and QR image bytes are persisted together in one atomic file
  /// so a crash or concurrent write can never pair old bank details with a new QR image.
  private struct CacheEnvelope: Codable {
    let etag: String?
    let qrSource: String?
    let qrImageData: Data?
    let config: DonateConfig
  }

  private static let liveSession: URLSession = {
    let config = URLSessionConfiguration.ephemeral
    config.urlCache = nil
    config.requestCachePolicy = .reloadIgnoringLocalCacheData
    return URLSession(configuration: config, delegate: DonateSessionDelegate(), delegateQueue: nil)
  }()

  init(
    endpoint: URL = DonateModel.defaultEndpoint,
    cacheURL: URL = AppData.file("donate-cache.json"),
    loader: @escaping DataLoader = DonateModel.liveLoader
  ) {
    self.endpoint = endpoint
    self.cacheURL = cacheURL
    self.loader = loader
    loadDiskCache()
  }

  var isVisible: Bool { config?.isVisible == true }

  func refreshIfNeeded(force: Bool = false) {
    guard activeTask == nil else { return }
    if !force, let lastFetchedAt, Date.now.timeIntervalSince(lastFetchedAt) < Self.refreshInterval {
      return
    }
    isLoading = true
    let endpoint = endpoint
    let currentETag = etag
    let loader = loader
    activeTask = Task { [weak self] in
      defer {
        self?.isLoading = false
        self?.activeTask = nil
      }
      var request = URLRequest(url: endpoint)
      request.timeoutInterval = 8
      request.cachePolicy = .reloadIgnoringLocalCacheData
      if let currentETag {
        request.setValue(currentETag, forHTTPHeaderField: "If-None-Match")
      }
      do {
        let response = try await loader(request)
        guard let self else { return }
        self.lastFetchedAt = .now
        if response.statusCode == 304 {
          if let qrURL = self.config?.usableVietnam?.validatedQRURL,
            self.qrImage == nil || self.cachedQRSource != qrURL.absoluteString
          {
            await self.loadQRImage(from: qrURL)
            self.saveDiskCache()
          }
          return
        }
        guard response.statusCode == 200, response.data.count <= Self.maxJSONBytes else { return }
        let decoded = try JSONDecoder().decode(DonateConfig.self, from: response.data)
        guard decoded.schemaVersion == 1 else { return }
        self.etag = response.etag
        self.config = decoded
        if let qrURL = decoded.usableVietnam?.validatedQRURL {
          if self.cachedQRSource != qrURL.absoluteString {
            // Invalidate stale QR in memory before fetching the replacement.
            self.qrImage = nil
            self.cachedQRSource = nil
            self.cachedQRData = nil
          }
          if self.qrImage == nil {
            await self.loadQRImage(from: qrURL)
          }
        } else {
          self.qrImage = nil
          self.cachedQRSource = nil
          self.cachedQRData = nil
        }
        self.saveDiskCache()
      } catch {
        // Offline or unreachable: stay quiet and keep any valid cached config.
      }
    }
  }

  private func loadQRImage(from url: URL) async {
    var request = URLRequest(url: url)
    request.timeoutInterval = 10
    do {
      let response = try await loader(request)
      guard response.statusCode == 200, !response.data.isEmpty,
        response.data.count <= Self.maxQRBytes,
        let image = NSImage(data: response.data)
      else { return }
      self.qrImage = image
      self.cachedQRSource = url.absoluteString
      self.cachedQRData = response.data
    } catch {
      // Keep any matching cached QR image or fall back cleanly to bank details.
    }
  }

  private func loadDiskCache() {
    guard let data = try? Data(contentsOf: cacheURL), data.count <= Self.maxCacheEnvelopeBytes,
      let envelope = try? JSONDecoder().decode(CacheEnvelope.self, from: data),
      envelope.config.schemaVersion == 1
    else { return }
    etag = envelope.etag
    config = envelope.config
    if let qrURL = envelope.config.usableVietnam?.validatedQRURL,
      envelope.qrSource == qrURL.absoluteString,
      let qrData = envelope.qrImageData,
      qrData.count <= Self.maxQRBytes,
      let image = NSImage(data: qrData)
    {
      cachedQRSource = envelope.qrSource
      cachedQRData = qrData
      qrImage = image
    } else {
      cachedQRSource = nil
      cachedQRData = nil
      qrImage = nil
    }
  }

  private func saveDiskCache() {
    guard let config else { return }
    let matchingQRSource: String?
    let matchingQRData: Data?
    if let qrURL = config.usableVietnam?.validatedQRURL,
      cachedQRSource == qrURL.absoluteString,
      let qrData = cachedQRData,
      qrData.count <= Self.maxQRBytes
    {
      matchingQRSource = cachedQRSource
      matchingQRData = qrData
    } else {
      matchingQRSource = nil
      matchingQRData = nil
    }
    let envelope = CacheEnvelope(
      etag: etag, qrSource: matchingQRSource, qrImageData: matchingQRData, config: config)
    guard let data = try? JSONEncoder().encode(envelope) else { return }
    try? FileManager.default.createDirectory(
      at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? data.write(to: cacheURL, options: .atomic)
  }

  nonisolated static func makeLiveLoader(session: URLSession) -> DataLoader {
    { request in
      guard let requestURL = request.url, DonateTransportPolicy.isAllowedURL(requestURL) else {
        throw URLError(.unsupportedURL)
      }
      let (data, response) = try await session.data(for: request)
      guard let http = response as? HTTPURLResponse,
        let finalURL = http.url,
        DonateTransportPolicy.isAllowedURL(finalURL)
      else {
        throw URLError(.unsupportedURL)
      }
      // Reject unfollowed redirects (3xx other than 304) cleanly instead of treating them as data.
      if (300..<400).contains(http.statusCode), http.statusCode != 304 {
        throw URLError(.httpTooManyRedirects)
      }
      return FetchResponse(
        statusCode: http.statusCode,
        data: data,
        etag: http.value(forHTTPHeaderField: "ETag"))
    }
  }

  nonisolated static func liveLoader(_ request: URLRequest) async throws -> FetchResponse {
    try await makeLiveLoader(session: liveSession)(request)
  }
}
