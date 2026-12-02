import SwiftUI
import Observation

// MARK: - Deterministic random numbers

/// xorshift64*, seeded, so every launch shows the same data.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = (seed &* 0x9E37_79B9_7F4A_7C15) | 1
    }

    mutating func next() -> UInt64 {
        state ^= state >> 12
        state ^= state << 25
        state ^= state >> 27
        return state &* 0x2545_F491_4F6C_DD1D
    }
}

// MARK: - Value types

enum DashboardRange: String, CaseIterable, Identifiable {
    case week = "7D"
    case month = "30D"
    case quarter = "90D"

    var id: String { rawValue }

    var days: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        }
    }
}

enum Trend: Equatable {
    case up(Double)
    case down(Double)
    case flat

    var symbol: String {
        switch self {
        case .up: return "arrow.up.right"
        case .down: return "arrow.down.right"
        case .flat: return "arrow.right"
        }
    }

    var tint: Color {
        switch self {
        case .up: return .green
        case .down: return .red
        case .flat: return .secondary
        }
    }

    var label: String {
        switch self {
        case .up(let v): return "+" + v.formatted(.percent.precision(.fractionLength(1)))
        case .down(let v): return "-" + v.formatted(.percent.precision(.fractionLength(1)))
        case .flat: return "0%"
        }
    }
}

struct KPI: Identifiable {
    let id: Int
    let title: String
    let value: Double
    let unit: KPIUnit
    let trend: Trend
    let symbol: String
    let tint: Color
    let sparkline: [Double]
}

enum KPIUnit {
    case currency
    case count
    case percent
    case duration
}

struct RevenuePoint: Identifiable {
    let id: Int
    let day: Date
    let revenue: Double
    let target: Double
}

struct OrderBar: Identifiable {
    let id: Int
    let week: Int
    let category: String
    let count: Int

    var weekLabel: String { "W\(week)" }
}

enum InsightSeverity: Int, CaseIterable {
    case info
    case opportunity
    case warning
    case critical

    var title: String {
        switch self {
        case .info: return "Info"
        case .opportunity: return "Opportunity"
        case .warning: return "Warning"
        case .critical: return "Critical"
        }
    }

    var tint: Color {
        switch self {
        case .info: return .blue
        case .opportunity: return .green
        case .warning: return .orange
        case .critical: return .red
        }
    }

    var symbol: String {
        switch self {
        case .info: return "info.circle.fill"
        case .opportunity: return "lightbulb.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .critical: return "flame.fill"
        }
    }
}

struct Insight: Identifiable {
    let id: Int
    let title: String
    let detail: String
    let severity: InsightSeverity
    let metric: String
    let change: Double
    let tags: [String]
}

struct Region: Identifiable {
    let id: Int
    let name: String
    let code: String
    let share: Double
    let growth: Double
    let target: Double
    let stores: Int
}

enum ActivityKind: String, CaseIterable, Identifiable {
    case order = "Order"
    case refund = "Refund"
    case signup = "Signup"
    case review = "Review"
    case alert = "Alert"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .order: return "cart.fill"
        case .refund: return "arrow.uturn.backward.circle.fill"
        case .signup: return "person.crop.circle.badge.plus"
        case .review: return "star.bubble.fill"
        case .alert: return "bell.badge.fill"
        }
    }

    var tint: Color {
        switch self {
        case .order: return .indigo
        case .refund: return .pink
        case .signup: return .teal
        case .review: return .yellow
        case .alert: return .red
        }
    }
}

struct ActivityItem: Identifiable {
    let id: Int
    let actor: String
    let initials: String
    let kind: ActivityKind
    let subject: String
    let minutesAgo: Int
    let amount: Double?
    let channel: String
    let tags: [String]
}

struct Goal: Identifiable {
    let id: Int
    let name: String
    let progress: Double
    let tint: Color
    let due: String
}

struct TeamMember: Identifiable {
    let id: Int
    let name: String
    let initials: String
    let role: String
    let online: Bool
    let hue: Double
}

struct InventoryItem: Identifiable {
    let id: Int
    let sku: String
    let level: Double
    let trend: Int

    var shortCode: String { String(sku.suffix(4)) }
}

struct FunnelStage: Identifiable {
    let id: Int
    let name: String
    let users: Int
}

// MARK: - Model

@Observable
final class DashboardModel {
    var range: DashboardRange = .month
    var kpis: [KPI] = []
    var revenue: [RevenuePoint] = []
    var orders: [OrderBar] = []
    var insights: [Insight] = []
    var regions: [Region] = []
    var activity: [ActivityItem] = []
    var goals: [Goal] = []
    var team: [TeamMember] = []
    var inventory: [InventoryItem] = []
    var funnel: [FunnelStage] = []
    var lastUpdated: Date

    init() {
        lastUpdated = Date(timeIntervalSince1970: 1_796_000_000)
        var rng = SeededGenerator(seed: 42)
        kpis = Self.makeKPIs(&rng)
        revenue = Self.makeRevenue(&rng, start: lastUpdated)
        orders = Self.makeOrders(&rng)
        insights = Self.makeInsights(&rng)
        regions = Self.makeRegions(&rng)
        activity = Self.makeActivity(&rng)
        goals = Self.makeGoals()
        team = Self.makeTeam(&rng)
        inventory = Self.makeInventory(&rng)
        funnel = Self.makeFunnel()
    }

    var totalRevenue: Double { revenue.reduce(0) { $0 + $1.revenue } }
    var totalTarget: Double { revenue.reduce(0) { $0 + $1.target } }
    var attainment: Double { totalTarget == 0 ? 0 : totalRevenue / totalTarget }
    var lowStockCount: Int { inventory.filter { $0.level < 0.2 }.count }
    var onlineCount: Int { team.filter(\.online).count }

    func activity(for kind: ActivityKind?) -> [ActivityItem] {
        guard let kind else { return activity }
        return activity.filter { $0.kind == kind }
    }

    func ordersTotal(for category: String) -> Int {
        orders.filter { $0.category == category }.reduce(0) { $0 + $1.count }
    }

    // MARK: Generators

    private static func makeKPIs(_ rng: inout SeededGenerator) -> [KPI] {
        let specs: [(String, KPIUnit, String, Color, Double)] = [
            ("Revenue", .currency, "dollarsign.circle.fill", .blue, 182_400),
            ("Orders", .count, "shippingbox.fill", .indigo, 4_212),
            ("Conversion", .percent, "arrow.triangle.branch", .green, 0.034),
            ("Avg. session", .duration, "clock.fill", .orange, 312),
            ("Refunds", .currency, "arrow.uturn.backward", .pink, 6_120),
            ("New customers", .count, "person.2.fill", .teal, 918),
        ]
        return specs.enumerated().map { index, spec in
            let delta = Double.random(in: -0.08...0.16, using: &rng)
            let trend: Trend = abs(delta) < 0.005 ? .flat : (delta > 0 ? .up(delta) : .down(-delta))
            var value = 0.5
            let spark: [Double] = (0..<16).map { _ in
                value = min(1, max(0, value + Double.random(in: -0.15...0.17, using: &rng)))
                return value
            }
            return KPI(id: index, title: spec.0, value: spec.4, unit: spec.1, trend: trend,
                       symbol: spec.2, tint: spec.3, sparkline: spark)
        }
    }

    private static func makeRevenue(_ rng: inout SeededGenerator, start: Date) -> [RevenuePoint] {
        var value = 5_200.0
        return (0..<30).map { i in
            value = max(2_000, value + Double.random(in: -700...820, using: &rng))
            let day = Calendar(identifier: .gregorian).date(byAdding: .day, value: i - 29, to: start) ?? start
            return RevenuePoint(id: i, day: day, revenue: value, target: 5_400 + Double(i) * 35)
        }
    }

    private static func makeOrders(_ rng: inout SeededGenerator) -> [OrderBar] {
        let categories = ["Online", "Retail", "Wholesale"]
        var out: [OrderBar] = []
        for week in 1...12 {
            for (c, category) in categories.enumerated() {
                let base = [220, 140, 60][c]
                out.append(OrderBar(id: week * 10 + c, week: week, category: category,
                                    count: base + Int.random(in: -40...60, using: &rng)))
            }
        }
        return out
    }

    private static func makeInsights(_ rng: inout SeededGenerator) -> [Insight] {
        let titles = [
            "Checkout drop-off rose on Android",
            "Wholesale orders beat forecast",
            "Refund rate climbing in EU West",
            "Search-to-cart is the best in a year",
            "Two SKUs will stock out this week",
            "Returning customers spend 18% more",
            "Weekend traffic shifted to mobile web",
            "Payment retries recovered $4.2k",
        ]
        let tags = ["checkout", "mobile", "eu", "inventory", "retention", "payments", "search", "growth"]
        return titles.enumerated().map { i, title in
            let severity = InsightSeverity(rawValue: i % 4) ?? .info
            let change = Double.random(in: -0.2...0.3, using: &rng)
            let picked = (0..<3).map { tags[(i + $0 * 3) % tags.count] }
            return Insight(id: i, title: title,
                           detail: "Compared with the previous period, this metric moved outside its usual band. "
                               + "The change started on day \(i + 3) and has held since.",
                           severity: severity, metric: ["Conversion", "Orders", "Refunds", "AOV"][i % 4],
                           change: change, tags: picked)
        }
    }

    private static func makeRegions(_ rng: inout SeededGenerator) -> [Region] {
        let names = [("North America", "NA"), ("EU West", "EUW"), ("EU North", "EUN"), ("UK & Ireland", "UKI"),
                     ("Japan", "JP"), ("Australia", "AU"), ("Brazil", "BR"), ("India", "IN")]
        return names.enumerated().map { i, n in
            Region(id: i, name: n.0, code: n.1, share: Double.random(in: 0.04...0.32, using: &rng),
                   growth: Double.random(in: -0.1...0.25, using: &rng),
                   target: Double.random(in: 0.5...1.0, using: &rng), stores: Int.random(in: 3...48, using: &rng))
        }
    }

    private static func makeActivity(_ rng: inout SeededGenerator) -> [ActivityItem] {
        let people = ["Ada Morgan", "Ben Ortiz", "Chloe Park", "Dev Patel", "Elena Rossi", "Femi Ade",
                      "Grace Liu", "Hugo Brandt", "Iris Novak", "Jonas Berg"]
        let subjects = ["Order #18422", "Wireless earbuds", "Annual plan", "Desk lamp", "Gift card",
                        "Running shoes", "Coffee grinder", "Backpack", "Monitor arm", "Water bottle"]
        let channels = ["web", "iOS", "Android", "store", "phone"]
        return (0..<40).map { i in
            let kind = ActivityKind.allCases[Int.random(in: 0..<ActivityKind.allCases.count, using: &rng)]
            let person = people[i % people.count]
            let initials = person.split(separator: " ").compactMap(\.first).map(String.init).joined()
            let amount: Double? = (kind == .order || kind == .refund) ? Double.random(in: 12...640, using: &rng) : nil
            return ActivityItem(id: i, actor: person, initials: initials, kind: kind,
                                subject: subjects[(i * 7) % subjects.count], minutesAgo: i * 6 + 2,
                                amount: amount, channel: channels[i % channels.count],
                                tags: i % 3 == 0 ? ["priority"] : (i % 5 == 0 ? ["vip", "repeat"] : []))
        }
    }

    private static func makeGoals() -> [Goal] {
        [
            Goal(id: 0, name: "Q4 revenue", progress: 0.72, tint: .blue, due: "Dec 31"),
            Goal(id: 1, name: "NPS 60+", progress: 0.54, tint: .green, due: "Jan 15"),
            Goal(id: 2, name: "Churn < 2%", progress: 0.88, tint: .orange, due: "Dec 20"),
            Goal(id: 3, name: "Ship v5", progress: 0.35, tint: .purple, due: "Feb 2"),
        ]
    }

    private static func makeTeam(_ rng: inout SeededGenerator) -> [TeamMember] {
        let names = ["Ada Morgan", "Ben Ortiz", "Chloe Park", "Dev Patel", "Elena Rossi", "Femi Ade",
                     "Grace Liu", "Hugo Brandt", "Iris Novak", "Jonas Berg", "Kai Tanaka", "Lena Fox"]
        let roles = ["Design", "iOS", "Android", "Backend", "Data", "Support"]
        return names.enumerated().map { i, name in
            TeamMember(id: i, name: name,
                       initials: name.split(separator: " ").compactMap(\.first).map(String.init).joined(),
                       role: roles[i % roles.count], online: Bool.random(using: &rng),
                       hue: Double(i) / Double(names.count))
        }
    }

    private static func makeInventory(_ rng: inout SeededGenerator) -> [InventoryItem] {
        (0..<1000).map { i in
            InventoryItem(id: i, sku: String(format: "SKU-%04d", i), level: Double.random(in: 0...1, using: &rng),
                          trend: Int.random(in: -3...3, using: &rng))
        }
    }

    private static func makeFunnel() -> [FunnelStage] {
        [
            FunnelStage(id: 0, name: "Visited", users: 48_200),
            FunnelStage(id: 1, name: "Viewed product", users: 21_900),
            FunnelStage(id: 2, name: "Added to cart", users: 6_480),
            FunnelStage(id: 3, name: "Checkout", users: 2_910),
            FunnelStage(id: 4, name: "Paid", users: 1_640),
        ]
    }
}
