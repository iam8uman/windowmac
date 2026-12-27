import AppKit
import SwiftUI
import WindowmacCore

/// The license block at the top of the menu bar menu: trial progress, trial ended, or the license
/// owner, the way polished Mac apps show it. Built fresh each time the menu opens.
struct LicenseMenuHeader: View {
    let status: LicenseStatus
    let fractionLeft: Double
    let licensedTo: String?

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 30, height: 30)
                if status == .licensed {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(.white, .green)
                        .offset(x: 3, y: 3)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                switch status {
                case .licensed:
                    Text("Windowmac Pro").font(.system(size: 13, weight: .semibold))
                    Text(licensedTo.map { "Licensed to \($0)" } ?? "Lifetime license")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                case .trial(let days):
                    HStack(spacing: 4) {
                        Text("Free Trial").font(.system(size: 13, weight: .semibold))
                        Spacer(minLength: 6)
                        Text(days == 1 ? "Last day" : "\(days) days left")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(days == 1 ? Color.orange : .secondary)
                    }
                    ProgressView(value: fractionLeft)
                        .progressViewStyle(.linear)
                        .tint(days == 1 ? .orange : .accentColor)
                        .controlSize(.small)
                case .expired:
                    Text("Free trial ended").font(.system(size: 13, weight: .semibold)).foregroundStyle(.orange)
                    Text("Buy a license to keep using Windowmac.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                case .free:
                    EmptyView()
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .frame(width: 270, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// A non-clickable menu item that hosts the header.
    static func menuItem(status: LicenseStatus, fractionLeft: Double, licensedTo: String?) -> NSMenuItem {
        let host = NSHostingView(rootView: LicenseMenuHeader(status: status, fractionLeft: fractionLeft, licensedTo: licensedTo))
        host.frame = CGRect(origin: .zero, size: host.fittingSize)
        let item = NSMenuItem()
        item.view = host
        item.isEnabled = false
        return item
    }
}
