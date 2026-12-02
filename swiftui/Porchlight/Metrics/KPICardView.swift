import SwiftUI

struct KPICardView: View {
    let kpi: KPI
    var compact: Bool = false
    var selected: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(kpi.tint.gradient)
                        .frame(width: 30, height: 30)
                    Image(systemName: kpi.symbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
                Text(kpi.title)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                TrendBadge(trend: kpi.trend)
            }

            Text(Format.kpi(kpi))
                .font(compact ? .title3.weight(.bold) : .title2.weight(.bold))
                .monospacedDigit()
                .contentTransition(.numericText())

            if !compact {
                SparklineView(values: kpi.sparkline, tint: kpi.tint)
                    .frame(height: 34)
            }

            HStack(spacing: 4) {
                Image(systemName: "clock")
                Text("vs. previous period")
            }
            .font(.caption2)
            .foregroundStyle(.tertiary)
        }
        .elevatedCard(tint: kpi.tint)
        .highlighted(selected, tint: kpi.tint)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(kpi.title) \(Format.kpi(kpi)) \(kpi.trend.label)")
    }
}

struct TrendBadge: View {
    let trend: Trend

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: trend.symbol)
                .font(.system(size: 9, weight: .bold))
            Text(trend.label)
                .font(.caption2.weight(.semibold).monospacedDigit())
        }
        .pill(trend.tint)
    }
}

/// A KPI rendered as a compact row, for the summary list.
struct KPIRowView: View {
    let kpi: KPI

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: kpi.symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(kpi.tint)
                .frame(width: 28, height: 28)
                .background(kpi.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(kpi.title)
                    .font(.subheadline.weight(.medium))
                Text(kpi.trend.label + " this period")
                    .font(.caption)
                    .foregroundStyle(kpi.trend.tint)
            }
            Spacer()
            SparklineView(values: kpi.sparkline, tint: kpi.tint, showsEndDot: false, lineWidth: 1.5)
                .frame(width: 56, height: 22)
            Text(Format.kpi(kpi))
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .frame(minWidth: 64, alignment: .trailing)
        }
        .padding(.vertical, 6)
    }
}

/// A grid of KPI cards that switches column count with width.
struct KPIGrid: View {
    let kpis: [KPI]
    @Binding var selection: Int?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(kpis) { kpi in
                Button {
                    withAnimation(.snappy) { selection = selection == kpi.id ? nil : kpi.id }
                } label: {
                    KPICardView(kpi: kpi, selected: selection == kpi.id)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
