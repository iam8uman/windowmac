import Foundation

/// Dodo Payments license keys, without any networking, so it can be unit-tested.
///
/// Windowmac sells a one-time product on Dodo Payments with a License Key entitlement. Dodo emails
/// the key to the buyer, who pastes it into Windowmac. The app then calls Dodo's *public* license
/// endpoints (`/licenses/activate`, `/licenses/validate`, `/licenses/deactivate`), which need no API
/// key, so no secret ever ships in the app.
public enum DodoEnvironment: String, Sendable, Equatable {
    case test = "test_mode"
    case live = "live_mode"

    public init?(setting: String?) {
        guard let raw = setting?.trimmingCharacters(in: .whitespaces).lowercased(), !raw.isEmpty else { return nil }
        switch raw {
        case "test", "test_mode", "testmode": self = .test
        case "live", "live_mode", "livemode": self = .live
        default: return nil
        }
    }

    public var apiBase: URL {
        switch self {
        case .test: return URL(string: "https://test.dodopayments.com")!
        case .live: return URL(string: "https://live.dodopayments.com")!
        }
    }
}

public enum DodoLicenseEndpoint: String, Sendable {
    case activate, validate, deactivate

    public func url(in environment: DodoEnvironment) -> URL {
        environment.apiBase.appendingPathComponent("licenses").appendingPathComponent(rawValue)
    }
}

/// What Windowmac keeps on this Mac after a successful activation (stored in the Keychain).
public struct StoredLicense: Codable, Equatable, Sendable {
    public var key: String
    /// The license key instance Dodo created for this Mac. Validation and deactivation need it.
    public var instanceID: String
    public var lastValidatedAt: Date
    /// The Dodo product the key was activated for (missing in licenses saved before this was checked).
    public var productID: String?
    /// The buyer's email from the activation reply, shown as "Licensed to …".
    public var licensedTo: String?

    public init(key: String, instanceID: String, lastValidatedAt: Date, productID: String? = nil, licensedTo: String? = nil) {
        self.key = key
        self.instanceID = instanceID
        self.lastValidatedAt = lastValidatedAt
        self.productID = productID
        self.licensedTo = licensedTo
    }

    /// "••••-WXYZ": enough to recognise the key without showing it.
    public var maskedKey: String {
        let tail = key.suffix(4)
        return tail.count < key.count ? "••••\(tail)" : key
    }
}

public enum DodoLicenseError: Error, Equatable, Sendable {
    case emptyKey
    /// 404: no such key.
    case notFound
    /// 403: the key exists but is disabled (refunded, revoked or expired).
    case inactive
    /// 422 on activate: the key is already active on its maximum number of Macs.
    case activationLimitReached
    case offline
    case server(status: Int)
    case unexpectedResponse
    /// The key is valid, but for a different Dodo product (another app).
    case wrongProduct

    public var message: String {
        switch self {
        case .emptyKey: return "Paste the license key from your Dodo Payments receipt email."
        case .notFound: return "That license key wasn't found. Check it against your receipt email."
        case .inactive: return "That license key is no longer active (it may have been refunded or revoked)."
        case .activationLimitReached: return "This key is already active on its maximum number of Macs. Deactivate it on another Mac (Settings → License) and try again."
        case .offline: return "You seem to be offline. Check your connection and try again."
        case .server(let status): return "Dodo Payments returned an error (\(status)). Try again in a moment."
        case .unexpectedResponse: return "Got an unexpected reply from Dodo Payments. Try again in a moment."
        case .wrongProduct: return "That key is for a different app. Use the key from your Windowmac receipt email."
        }
    }
}

/// What a successful activation tells us.
public struct DodoActivation: Equatable, Sendable {
    public let instanceID: String
    public let productID: String?
    public let customerEmail: String?

    public init(instanceID: String, productID: String?, customerEmail: String? = nil) {
        self.instanceID = instanceID
        self.productID = productID
        self.customerEmail = customerEmail
    }

    /// True when the key belongs to `expected`. With no expected product configured, any key is accepted.
    /// A key that isn't tied to any product is rejected when a product is expected.
    public func matches(expectedProductID expected: String?) -> Bool {
        guard let expected, !expected.isEmpty else { return true }
        return productID == expected
    }
}

public enum DodoLicenseAPI {
    /// Keys are pasted from email, so drop surrounding whitespace and stray line breaks.
    public static func clean(_ key: String) -> String {
        key.components(separatedBy: .whitespacesAndNewlines).joined()
    }

    public static func activateBody(key: String, deviceName: String) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["license_key": key, "name": deviceName], options: [.sortedKeys])
    }

    public static func validateBody(key: String, instanceID: String) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["license_key": key, "license_key_instance_id": instanceID], options: [.sortedKeys])
    }

    public static func deactivateBody(key: String, instanceID: String) throws -> Data {
        try validateBody(key: key, instanceID: instanceID)
    }

    /// The instance ID and product from a `/licenses/activate` reply (201).
    /// Dodo puts the product in `product.product_id` when the key is tied to a product.
    public static func parseActivation(status: Int, data: Data) -> Result<DodoActivation, DodoLicenseError> {
        switch status {
        case 200..<300:
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let id = json["id"] as? String, !id.isEmpty else { return .failure(.unexpectedResponse) }
            let product = (json["product"] as? [String: Any])?["product_id"] as? String
            let email = (json["customer"] as? [String: Any])?["email"] as? String
            return .success(DodoActivation(instanceID: id, productID: product, customerEmail: email))
        case 403: return .failure(.inactive)
        case 404: return .failure(.notFound)
        case 422: return .failure(.activationLimitReached)
        default: return .failure(.server(status: status))
        }
    }

    /// `valid` from a `/licenses/validate` reply (200). A 404 counts as invalid, not as an error.
    public static func parseValidation(status: Int, data: Data) -> Result<Bool, DodoLicenseError> {
        switch status {
        case 200..<300:
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let valid = json["valid"] as? Bool else { return .failure(.unexpectedResponse) }
            return .success(valid)
        case 403, 404: return .success(false)
        default: return .failure(.server(status: status))
        }
    }
}

/// How long a stored license keeps working when Dodo can't be reached.
/// Only a connection failure earns the grace period; an explicit "not valid" ends the license at once.
public enum LicenseGrace {
    public static let length: TimeInterval = 30 * 24 * 60 * 60

    public static func stillValid(lastValidatedAt: Date, now: Date) -> Bool {
        // A clock set back before the last check doesn't count as time passing, and doesn't add days either.
        let elapsed = max(0, now.timeIntervalSince(lastValidatedAt))
        return elapsed < length
    }
}

public enum DodoCheckout {
    /// Adds the optional `redirect_url` to a Dodo static payment link
    /// (`https://checkout.dodopayments.com/buy/pdt_…?quantity=1`).
    public static func url(base: URL, redirect: URL?) -> URL {
        guard let redirect, var parts = URLComponents(url: base, resolvingAgainstBaseURL: false) else { return base }
        var items = parts.queryItems ?? []
        if !items.contains(where: { $0.name == "redirect_url" }) {
            items.append(URLQueryItem(name: "redirect_url", value: redirect.absoluteString))
        }
        parts.queryItems = items
        return parts.url ?? base
    }
}
