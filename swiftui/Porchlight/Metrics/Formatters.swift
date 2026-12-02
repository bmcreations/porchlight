import Foundation
import SwiftUI

enum Format {
    static func currency(_ value: Double, compact: Bool = false) -> String {
        if compact {
            let magnitude = abs(value)
            if magnitude >= 1_000_000 {
                return "$" + (value / 1_000_000).formatted(.number.precision(.fractionLength(0...1))) + "M"
            }
            if magnitude >= 1_000 {
                return "$" + (value / 1_000).formatted(.number.precision(.fractionLength(0...1))) + "K"
            }
            return value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
        }
        return value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    static func count(_ value: Int) -> String {
        value.formatted(.number.notation(.compactName))
    }

    static func percent(_ value: Double, digits: Int = 1) -> String {
        value.formatted(.percent.precision(.fractionLength(digits)))
    }

    static func duration(seconds: Double) -> String {
        let minutes = Int(seconds) / 60
        let rest = Int(seconds) % 60
        return "\(minutes)m \(rest)s"
    }

    static func relative(minutes: Int) -> String {
        switch minutes {
        case ..<1: return "just now"
        case ..<60: return "\(minutes)m ago"
        case ..<1440: return "\(minutes / 60)h ago"
        default: return "\(minutes / 1440)d ago"
        }
    }

    static func kpi(_ kpi: KPI) -> String {
        switch kpi.unit {
        case .currency: return currency(kpi.value, compact: true)
        case .count: return count(Int(kpi.value))
        case .percent: return percent(kpi.value)
        case .duration: return duration(seconds: kpi.value)
        }
    }

    static func signedPercent(_ value: Double) -> String {
        (value >= 0 ? "+" : "") + percent(value)
    }

    static let shortDay: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    static let weekday: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
}

extension Color {
    /// A stable colour for a name, used for avatars.
    static func avatar(hue: Double) -> Color {
        Color(hue: hue, saturation: 0.55, brightness: 0.85)
    }

    static func level(_ value: Double) -> Color {
        switch value {
        case ..<0.2: return .red
        case ..<0.45: return .orange
        case ..<0.7: return .yellow
        default: return .green
        }
    }
}

extension Double {
    var clamped01: Double { Swift.min(1, Swift.max(0, self)) }
}
