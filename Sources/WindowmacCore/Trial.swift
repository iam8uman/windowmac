import Foundation

/// Where a copy of Windowmac stands: paid, in its free trial, or trial over.
public enum LicenseStatus: Equatable, Sendable {
    /// Licensing isn't set up in this build (no Dodo Payments checkout link): everything is free.
    case free
    /// A Dodo Payments license key is active on this Mac.
    case licensed
    /// Inside the free trial, with whole days left (at least 1).
    case trial(daysLeft: Int)
    /// Trial used up and no license.
    case expired

    /// Window actions are allowed.
    public var canUseWindowmac: Bool {
        if case .expired = self { return false }
        return true
    }
}

public enum TrialPolicy {
    public static let length: TimeInterval = 3 * 24 * 60 * 60

    /// How much of the trial is left, from 1 (just started) to 0 (over), for the menu's progress bar.
    public static func fractionLeft(trialStart: Date, now: Date) -> Double {
        let elapsed = max(0, now.timeIntervalSince(trialStart))
        return min(1, max(0, (length - elapsed) / length))
    }

    public static func status(trialStart: Date, now: Date, hasEntitlement: Bool, licensingEnabled: Bool = true) -> LicenseStatus {
        guard licensingEnabled else { return .free }
        if hasEntitlement { return .licensed }
        // A clock set back before the trial started doesn't add days.
        let elapsed = max(0, now.timeIntervalSince(trialStart))
        let remaining = length - elapsed
        guard remaining > 0 else { return .expired }
        return .trial(daysLeft: max(1, Int((remaining / 86_400).rounded(.up))))
    }
}

/// Stops a clock set back from handing the trial or the offline grace period back.
/// Windowmac remembers the latest time it has seen (in the Keychain) and never counts time from
/// earlier than that.
public enum ClockGuard {
    /// The later of the system clock and the latest time seen.
    public static func effectiveNow(now: Date, latestSeen: Date?) -> Date {
        guard let latestSeen else { return now }
        return max(now, latestSeen)
    }
}
