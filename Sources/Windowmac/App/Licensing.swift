import AppKit
import Combine
import Security
import WindowmacCore

/// Dodo Payments settings, read from Info.plist.
///
/// - `DodoCheckoutURL`: the static payment link of the Windowmac product, for example
///   `https://checkout.dodopayments.com/buy/pdt_…?quantity=1`. Leave it empty to ship Windowmac free.
/// - `DodoEnvironment`: `live_mode` or `test_mode`. Defaults to live in release builds and test in debug.
/// - `DodoDisplayPrice`: the price shown on the Buy button (Dodo has no public price lookup).
///
/// Debug builds (`swift run`, which has no Info.plist) can set `WINDOWMAC_DODO_CHECKOUT_URL`
/// and `WINDOWMAC_DODO_ENVIRONMENT` in the environment instead.
enum DodoConfig {
    static let fallbackPrice = "$19.99"

    private static func setting(_ plistKey: String, env: String) -> String? {
        #if DEBUG
        if let value = DebugEnv.values[env], !value.isEmpty { return value }
        #endif
        guard let value = Bundle.main.object(forInfoDictionaryKey: plistKey) as? String,
              !value.isEmpty, !value.hasPrefix("$(") else { return nil }
        return value
    }

    /// The Windowmac product in Dodo's test mode. Debug builds use it, so they never touch live keys.
    static let testProductID = "pdt_0Ns4noth6a8TnQ0hmOlBm"
    static let testCheckoutURL = URL(string: "https://test.checkout.dodopayments.com/buy/pdt_0Ns4noth6a8TnQ0hmOlBm?quantity=1")!

    static var checkoutURL: URL? {
        #if DEBUG
        // Debug builds stay free unless asked: WINDOWMAC_LICENSING=1 uses the built-in test product,
        // WINDOWMAC_DODO_CHECKOUT_URL points at any other link.
        if let url = DebugEnv.values["WINDOWMAC_DODO_CHECKOUT_URL"].flatMap(URL.init(string:)) { return url }
        return DebugEnv.values["WINDOWMAC_LICENSING"] == "1" ? testCheckoutURL : nil
        #else
        return setting("DodoCheckoutURL", env: "WINDOWMAC_DODO_CHECKOUT_URL").flatMap(URL.init(string:))
        #endif
    }

    /// Keys for any other Dodo product are refused. Empty means no product check.
    static var productID: String? {
        #if DEBUG
        return DebugEnv.values["WINDOWMAC_DODO_PRODUCT_ID"] ?? testProductID
        #else
        return setting("DodoProductID", env: "WINDOWMAC_DODO_PRODUCT_ID")
        #endif
    }

    static var environment: DodoEnvironment {
        #if DEBUG
        // Always test mode unless WINDOWMAC_DODO_ENVIRONMENT says otherwise; Info.plist doesn't count here.
        return DodoEnvironment(setting: DebugEnv.values["WINDOWMAC_DODO_ENVIRONMENT"]) ?? .test
        #else
        return DodoEnvironment(setting: setting("DodoEnvironment", env: "WINDOWMAC_DODO_ENVIRONMENT")) ?? .live
        #endif
    }

    static var price: String {
        setting("DodoDisplayPrice", env: "WINDOWMAC_DODO_PRICE") ?? fallbackPrice
    }

    /// Where the browser lands after paying.
    static let thanksURL = URL(string: "https://www.windowmac.app/activate/")!
}

/// Talks to Dodo Payments' public license endpoints. No API key: these endpoints are public by design.
struct DodoLicenseClient {
    var environment: DodoEnvironment

    private func post(_ endpoint: DodoLicenseEndpoint, body: Data) async throws -> (Int, Data) {
        var request = URLRequest(url: endpoint.url(in: environment), timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Windowmac/\(AppInfo.version)", forHTTPHeaderField: "User-Agent")
        request.httpBody = body
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            return ((response as? HTTPURLResponse)?.statusCode ?? 0, data)
        } catch {
            throw DodoLicenseError.offline
        }
    }

    func activate(key: String, deviceName: String) async throws -> DodoActivation {
        let (status, data) = try await post(.activate, body: try DodoLicenseAPI.activateBody(key: key, deviceName: deviceName))
        return try DodoLicenseAPI.parseActivation(status: status, data: data).get()
    }

    func validate(_ license: StoredLicense) async throws -> Bool {
        let body = try DodoLicenseAPI.validateBody(key: license.key, instanceID: license.instanceID)
        let (status, data) = try await post(.validate, body: body)
        return try DodoLicenseAPI.parseValidation(status: status, data: data).get()
    }

    func deactivate(_ license: StoredLicense) async throws {
        let body = try DodoLicenseAPI.deactivateBody(key: license.key, instanceID: license.instanceID)
        let (status, _) = try await post(.deactivate, body: body)
        // 404 means it's already gone, which is what we wanted.
        guard (200..<300).contains(status) || status == 404 else { throw DodoLicenseError.server(status: status) }
    }
}

/// Trial + lifetime license, backed by a Dodo Payments license key.
/// Used from the main thread only (menu, settings, event tap all run on the main run loop).
final class LicenseManager: ObservableObject {
    static let shared = LicenseManager()

    @Published private(set) var status: LicenseStatus = .free
    @Published private(set) var price = DodoConfig.price
    @Published private(set) var isWorking = false
    @Published private(set) var license: StoredLicense?
    @Published var message: String?

    private var started = false
    private var lastCheck = Date.distantPast
    /// A stored license was out of its offline grace period at launch; wait for Dodo before the paywall.
    private var launchCheckPending = false
    private lazy var paywall = PaywallController(manager: self)
    private lazy var client = DodoLicenseClient(environment: DodoConfig.environment)

    var licensingEnabled: Bool { DodoConfig.checkoutURL != nil }

    // MARK: Start

    func start() {
        guard !started else { return }
        started = true
        guard licensingEnabled else {
            status = .free
            return
        }
        // Decide from the Keychain before showing anything. With a stored license, the paywall
        // only appears if the check with Dodo actually fails, never as a flash on launch.
        license = LicenseStore.load()
        recompute()
        if license != nil {
            launchCheckPending = status == .expired
        } else if status == .expired {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                if self?.status == .expired, self?.license == nil { self?.showPaywall() }
            }
        }
        refresh(force: true)

        // Back from the browser checkout, or the Mac woke up: re-check now and then.
        NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            self?.refresh()
        }
        // The trial (or the offline grace period) runs out while the app stays open.
        Timer.scheduledTimer(withTimeInterval: 60 * 60, repeats: true) { [weak self] _ in
            self?.recompute()
            self?.refresh()
        }
    }

    // MARK: State

    /// How much of the free trial is left (1 → 0), for the menu's progress bar.
    var trialFractionLeft: Double { TrialPolicy.fractionLeft(trialStart: TrialClock.startDate(), now: now()) }

    /// The later of the system clock and the latest time seen, so setting the clock back gains nothing.
    private func now() -> Date { ClockStore.effectiveNow() }

    private var hasValidLicense: Bool {
        guard let license else { return false }
        if let expected = DodoConfig.productID, !expected.isEmpty,
           let product = license.productID, product != expected { return false }
        return LicenseGrace.stillValid(lastValidatedAt: license.lastValidatedAt, now: now())
    }

    private func recompute() {
        status = TrialPolicy.status(trialStart: TrialClock.startDate(), now: now(),
                                    hasEntitlement: hasValidLicense, licensingEnabled: licensingEnabled)
        if status == .licensed { paywall.close() }
    }

    private func save(_ new: StoredLicense?) {
        license = new
        if let new { LicenseStore.save(new) } else { LicenseStore.delete() }
        recompute()
    }

    /// Re-validates the stored key with Dodo. Checks at most every 6 hours unless forced.
    func refresh(force: Bool = false) {
        guard licensingEnabled, let current = license else { return }
        guard force || Date().timeIntervalSince(lastCheck) > 6 * 60 * 60 else { return }
        lastCheck = Date()
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                if try await self.client.validate(current) {
                    var updated = current
                    updated.lastValidatedAt = self.now()
                    self.save(updated)
                    self.launchCheckPending = false
                } else {
                    // Refunded, revoked, or deactivated elsewhere: fail closed, no grace period.
                    self.save(nil)
                    self.message = "Your Windowmac license is no longer active on this Mac."
                    if self.status == .expired { self.showPaywall() }
                    self.launchCheckPending = false
                }
            } catch {
                // Offline or Dodo hiccup: keep the license within the grace period.
                self.recompute()
                if self.launchCheckPending, self.status == .expired { self.showPaywall() }
                self.launchCheckPending = false
            }
        }
    }

    // MARK: Gate

    /// True when Windowmac may move windows. When the trial is over, shows the paywall instead.
    func allowAction() -> Bool {
        if status.canUseWindowmac { return true }
        showPaywall()
        return false
    }

    func showPaywall() {
        paywall.show()
    }

    var statusLine: String {
        switch status {
        case .free: return ""
        case .licensed: return "Windowmac Pro: lifetime license"
        case .trial(let days): return days == 1 ? "Free trial: last day" : "Free trial: \(days) days left"
        case .expired: return "Free trial ended"
        }
    }

    // MARK: Buy / activate / deactivate

    func buy() {
        guard let base = DodoConfig.checkoutURL else { return }
        message = nil
        NSWorkspace.shared.open(DodoCheckout.url(base: base, redirect: DodoConfig.thanksURL))
        message = "Finish checkout in your browser. Dodo Payments emails you a license key: paste it here to unlock Windowmac."
    }

    func activate(key raw: String) {
        let key = DodoLicenseAPI.clean(raw)
        guard !key.isEmpty else {
            message = DodoLicenseError.emptyKey.message
            return
        }
        message = nil
        isWorking = true
        let deviceName = Host.current().localizedName ?? "Mac"
        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.isWorking = false }
            do {
                let activation = try await self.client.activate(key: key, deviceName: deviceName)
                guard activation.matches(expectedProductID: DodoConfig.productID) else {
                    // A real key, but for another product: free the slot it just used, then explain.
                    let stray = StoredLicense(key: key, instanceID: activation.instanceID, lastValidatedAt: Date())
                    try? await self.client.deactivate(stray)
                    self.message = DodoLicenseError.wrongProduct.message
                    return
                }
                self.save(StoredLicense(key: key, instanceID: activation.instanceID, lastValidatedAt: self.now(),
                                        productID: activation.productID, licensedTo: activation.customerEmail))
                self.message = "License activated. Thank you for buying Windowmac!"
            } catch let error as DodoLicenseError {
                self.message = error.message
            } catch {
                self.message = error.localizedDescription
            }
        }
    }

    /// Frees this Mac's activation so the key can be used on another Mac.
    func deactivate() {
        guard let current = license else { return }
        message = nil
        isWorking = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.isWorking = false }
            do {
                try await self.client.deactivate(current)
                self.save(nil)
                self.message = "License removed from this Mac. You can activate it on another Mac now."
            } catch let error as DodoLicenseError {
                self.message = error.message
            } catch {
                self.message = error.localizedDescription
            }
        }
    }
}

/// The activated license, kept in the Keychain.
enum LicenseStore {
    private static let service = "com.iam8uman.windowmac.license" + KeychainNamespace.suffix
    private static let account = "dodo"

    private static var match: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    static func load() -> StoredLicense? {
        var query = match
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode(StoredLicense.self, from: data)
    }

    static func save(_ license: StoredLicense) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        guard let data = try? encoder.encode(license) else { return }
        SecItemDelete(match as CFDictionary)
        var attributes = match
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(attributes as CFDictionary, nil)
    }

    static func delete() {
        SecItemDelete(match as CFDictionary)
    }
}

/// When the free trial started. Kept in the Keychain so reinstalling Windowmac doesn't restart it.
enum TrialClock {
    // Keeps the original Swoop name on purpose, so the rename doesn't hand out a fresh trial.
    private static let service = "com.iam8uman.swoop.trial" + KeychainNamespace.suffix
    private static let account = "trialStart"

    static func startDate() -> Date {
        #if DEBUG
        // WINDOWMAC_TRIAL_EXPIRED=1 swift run  → see the "trial ended" paywall right away.
        if DebugEnv.values["WINDOWMAC_TRIAL_EXPIRED"] == "1" {
            return Date().addingTimeInterval(-TrialPolicy.length - 60)
        }
        #endif
        if let stored = read() { return stored }
        let now = Date()
        write(now)
        return now
    }

    private static func read() -> Date? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
           let data = item as? Data, let text = String(data: data, encoding: .utf8),
           let seconds = TimeInterval(text) {
            return Date(timeIntervalSince1970: seconds)
        }
        // Fallback if the Keychain isn't available.
        let fallback = UserDefaults.standard.double(forKey: "WindowmacTrialStart" + KeychainNamespace.suffix)
        return fallback > 0 ? Date(timeIntervalSince1970: fallback) : nil
    }

    private static func write(_ date: Date) {
        let text = String(date.timeIntervalSince1970)
        UserDefaults.standard.set(date.timeIntervalSince1970, forKey: "WindowmacTrialStart" + KeychainNamespace.suffix)
        let match: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(match as CFDictionary)
        var attributes = match
        attributes[kSecValueData as String] = Data(text.utf8)
        SecItemAdd(attributes as CFDictionary, nil)
    }
}

/// The latest time Windowmac has seen, kept in the Keychain next to the trial start, so setting the
/// Mac's clock back can't give the trial or the offline grace period back.
enum ClockStore {
    private static let service = "com.iam8uman.windowmac.clock" + KeychainNamespace.suffix
    private static let account = "latestSeen"
    private static var cached: Date?

    private static var match: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    /// `max(now, latest seen)`, recording `now` when the clock has moved on.
    static func effectiveNow(now: Date = KeychainNamespace.now()) -> Date {
        let latest = cached ?? read()
        let effective = ClockGuard.effectiveNow(now: now, latestSeen: latest)
        // Write only when time has moved on by a minute, to keep Keychain traffic low.
        if latest == nil || effective.timeIntervalSince(latest!) > 60 { write(effective) }
        return effective
    }

    private static func read() -> Date? {
        var query = match
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data, let text = String(data: data, encoding: .utf8),
              let seconds = TimeInterval(text) else { return nil }
        let date = Date(timeIntervalSince1970: seconds)
        cached = date
        return date
    }

    private static func write(_ date: Date) {
        cached = date
        SecItemDelete(match as CFDictionary)
        var attributes = match
        attributes[kSecValueData as String] = Data(String(date.timeIntervalSince1970).utf8)
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(attributes as CFDictionary, nil)
    }
}

/// Debug builds can keep their Keychain items (and the trial fallback in UserDefaults) apart from
/// the installed app's, so testing never touches a real trial or license:
/// `WINDOWMAC_KEYCHAIN_SUFFIX=.test`. Always empty in release builds.
enum KeychainNamespace {
    /// The system clock, shifted in debug builds by `WINDOWMAC_CLOCK_OFFSET_DAYS` to test trial expiry
    /// and clock rollback without changing the Mac's date.
    static func now() -> Date {
        #if DEBUG
        if let days = DebugEnv.values["WINDOWMAC_CLOCK_OFFSET_DAYS"].flatMap(Double.init) {
            return Date().addingTimeInterval(days * 86_400)
        }
        #endif
        return Date()
    }

    static let suffix: String = {
        #if DEBUG
        return DebugEnv.values["WINDOWMAC_KEYCHAIN_SUFFIX"] ?? ""
        #else
        return ""
        #endif
    }()
}

/// Debug-only settings: the process environment, plus `license-test.env` (KEY=value lines) next to
/// the .app, so a test build opened from Finder can be pointed at a scenario without a terminal.
/// Release builds never read the file.
enum DebugEnv {
    static let values: [String: String] = {
        var merged: [String: String] = [:]
        #if DEBUG
        let file = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("license-test.env")
        if let text = try? String(contentsOf: file, encoding: .utf8) {
            for line in text.split(whereSeparator: \.isNewline) {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                guard !trimmed.hasPrefix("#"), let eq = trimmed.firstIndex(of: "=") else { continue }
                merged[String(trimmed[..<eq])] = String(trimmed[trimmed.index(after: eq)...])
            }
        }
        #endif
        // The real environment wins over the file.
        merged.merge(ProcessInfo.processInfo.environment) { _, env in env }
        return merged
    }()
}
