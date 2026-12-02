import SwiftUI
import Charts

/// Events per hour over the last day, stacked by kind.
struct ActivityHourChart: View {
    let items: [ActivityItem]
    var highlight: ActivityKind? = nil

    private struct Bucket: Identifiable {
        let hour: Int
        let kind: ActivityKind
        let count: Int
        var id: String { "\(hour)-\(kind.rawValue)" }
    }

    private var buckets: [Bucket] {
        var counts: [Int: [ActivityKind: Int]] = [:]
        for item in items {
            let hour = min(23, item.minutesAgo / 60)
            counts[hour, default: [:]][item.kind, default: 0] += 1
        }
        var out: [Bucket] = []
        for hour in 0..<24 {
            for kind in ActivityKind.allCases {
                out.append(Bucket(hour: hour, kind: kind, count: counts[hour]?[kind] ?? 0))
            }
        }
        return out
    }

    var body: some View {
        Chart(buckets) { bucket in
            BarMark(
                x: .value("Hours ago", bucket.hour),
                y: .value("Events", bucket.count),
                width: .ratio(0.7)
            )
            .foregroundStyle(by: .value("Kind", bucket.kind.rawValue))
            .opacity(highlight == nil || highlight == bucket.kind ? 1 : 0.25)
        }
        .chartForegroundStyleScale(
            domain: ActivityKind.allCases.map(\.rawValue),
            range: ActivityKind.allCases.map(\.tint)
        )
        .chartXScale(domain: 0...23)
        .chartXAxis {
            AxisMarks(values: [0, 6, 12, 18, 23]) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let hour = value.as(Int.self) {
                        Text(hour == 0 ? "now" : "\(hour)h")
                            .font(.caption2)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3))
        }
        .chartLegend(.hidden)
    }
}

/// A single bar split into one segment per kind, sized by its share of events.
struct KindBreakdownBar: View {
    let counts: [ActivityKind: Int]
    var height: CGFloat = 12

    private var total: Int { max(1, counts.values.reduce(0, +)) }

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 2) {
                ForEach(ActivityKind.allCases) { kind in
                    let share = CGFloat(counts[kind] ?? 0) / CGFloat(total)
                    if share > 0 {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(kind.tint.gradient)
                            .frame(width: max(4, (geo.size.width - 8) * share))
                    }
                }
            }
        }
        .frame(height: height)
        .clipShape(Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Breakdown by kind")
    }
}

/// A legend row for `KindBreakdownBar`: dot, name, count and share.
struct KindLegendRow: View {
    let kind: ActivityKind
    let count: Int
    let total: Int

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(kind.tint)
                .frame(width: 8, height: 8)
            Text(kind.rawValue)
                .font(.caption)
            Spacer(minLength: 4)
            Text("\(count)")
                .font(.caption.monospacedDigit().weight(.semibold))
            Text(Format.percent(Double(count) / Double(max(1, total)), digits: 0))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
    }
}

/// A compact tile with an icon, a value and a caption, used in the feed summary.
struct FeedStatTile<Value: View>: View {
    let symbol: String
    let caption: String
    var tint: Color = .accentColor
    @ViewBuilder var value: () -> Value

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 26, height: 26)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            value()
                .font(.headline.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(caption)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// The busiest actors in the feed, as chips with counts.
struct TopActorsStrip: View {
    let items: [ActivityItem]
    var limit: Int = 4

    private struct Actor {
        let name: String
        let initials: String
        let count: Int
    }

    private var top: [Actor] {
        let grouped = Dictionary(grouping: items, by: \.actor)
        var actors: [Actor] = []
        for (name, rows) in grouped {
            actors.append(Actor(name: name, initials: rows.first?.initials ?? "?", count: rows.count))
        }
        actors.sort { a, b in a.count == b.count ? a.name < b.name : a.count > b.count }
        return Array(actors.prefix(limit))
    }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(top, id: \.name) { actor in
                HStack(spacing: 5) {
                    Text(actor.initials)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(Color.avatar(hue: Double(actor.name.count % 12) / 12), in: Circle())
                    Text("\(actor.count)")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                }
                .padding(.leading, 3)
                .padding(.trailing, 8)
                .padding(.vertical, 3)
                .background(Color.primary.opacity(0.06), in: Capsule())
            }
            Spacer(minLength: 0)
        }
    }
}

/// A row of five small squares, one per kind, filled when that kind has events in the window.
struct KindPresenceDots: View {
    let counts: [ActivityKind: Int]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(ActivityKind.allCases) { kind in
                RoundedRectangle(cornerRadius: 2)
                    .fill((counts[kind] ?? 0) > 0 ? AnyShapeStyle(kind.tint.gradient) : AnyShapeStyle(Color.primary.opacity(0.08)))
                    .frame(width: 10, height: 10)
            }
        }
    }
}
