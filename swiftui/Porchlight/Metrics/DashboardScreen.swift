import SwiftUI
import Charts

// MARK: - Local enums

enum RegionSort: String, CaseIterable, Identifiable {
    case share = "Share"
    case growth = "Growth"
    case name = "Name"

    var id: String { rawValue }
}

enum OrdersChartStyle: String, CaseIterable, Identifiable {
    case stacked = "Stacked"
    case grouped = "Grouped"

    var id: String { rawValue }
}

enum InventoryFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case low = "Low"
    case healthy = "Healthy"

    var id: String { rawValue }

    func includes(_ item: InventoryItem) -> Bool {
        switch self {
        case .all: return true
        case .low: return item.level < 0.45
        case .healthy: return item.level >= 0.45
        }
    }
}

// MARK: - Screen

/// The heavy screen: a long dashboard of charts, cards, a feed and a 1,000-cell grid.
struct DashboardScreen: View {
    @Environment(DashboardModel.self) private var model

    @State private var pinCount = 0
    @State private var selectedKPI: Int? = nil
    @State private var expandedInsight: Int? = nil
    @State private var showTargets = true
    @State private var activityFilter: ActivityKind? = nil
    @State private var regionSort: RegionSort = .share
    @State private var chartStyle: OrdersChartStyle = .stacked
    @State private var inventoryFilter: InventoryFilter = .all
    @State private var showsFunnelPercent = true
    @State private var showsAllTeam = false
    @Namespace private var rangeNamespace

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                headerSection
                kpiSection
                revenueSection
                ordersSection
                insightsSection
                regionsSection
                funnelSection
                shipmentsSection
                goalsSection
                teamSection
                activitySection
                inventorySection
                footerSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.visible)
        .background(DashboardBackground())
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Text("Updated \(Format.shortDay.string(from: model.lastUpdated))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    pinCount += 1
                } label: {
                    Label("Pins \(pinCount)", systemImage: "pin.fill")
                        .labelStyle(.titleAndIcon)
                        .font(.footnote.weight(.semibold))
                }
            }
        }
    }

    // MARK: Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Good morning, Ada")
                        .font(.largeTitle.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("Here is how the store did over the last \(model.range.days) days.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                TeamAvatarStack(members: Array(model.team.prefix(4)), maxVisible: 3, size: 30)
            }

            RangeSelector(selection: Binding(get: { model.range }, set: { model.range = $0 }),
                          namespace: rangeNamespace)

            HeaderSummaryPanel(total: model.totalRevenue, target: model.totalTarget,
                               attainment: model.attainment, lowStock: model.lowStockCount,
                               online: model.onlineCount)

            HStack(spacing: 8) {
                Label("\(model.insights.count) insights", systemImage: "sparkles")
                    .pill(.purple)
                Label("\(model.lowStockCount) low stock", systemImage: "shippingbox")
                    .pill(.orange)
                Label("\(model.onlineCount) online", systemImage: "person.2")
                    .pill(.green)
                Spacer(minLength: 0)
            }
        }
    }

    // MARK: KPIs

    private var kpiSection: some View {
        DashboardSection(title: "Key metrics", subtitle: "Tap a card to compare", tint: .blue) {
            Button {
                selectedKPI = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .opacity(selectedKPI == nil ? 0 : 1)
        } content: {
            KPIGrid(kpis: model.kpis, selection: $selectedKPI)

            if let selectedKPI, let kpi = model.kpis.first(where: { $0.id == selectedKPI }) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Compared with the previous period")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                    KPIRowView(kpi: kpi)
                    MiniBars(values: kpi.sparkline, tint: kpi.tint)
                        .frame(height: 40)
                }
                .cardSurface(tint: kpi.tint)
                .transition(.opacity.combined(with: .scale(scale: 0.97)))
            }

            VStack(spacing: 0) {
                ForEach(model.kpis.prefix(3)) { kpi in
                    KPIRowView(kpi: kpi)
                    if kpi.id != 2 {
                        Divider()
                    }
                }
            }
            .cardSurface()
        }
    }

    // MARK: Revenue chart

    private var revenueSection: some View {
        DashboardSection(title: "Revenue", subtitle: "Daily, against target", tint: .blue) {
            Toggle(isOn: $showTargets) {
                Text("Target")
                    .font(.caption.weight(.medium))
            }
            .toggleStyle(.button)
            .buttonStyle(.bordered)
            .controlSize(.small)
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline, spacing: 18) {
                    CaptionedMetric(caption: "Total") {
                        Text(Format.currency(model.totalRevenue, compact: true))
                    }
                    CaptionedMetric(caption: "Target") {
                        Text(Format.currency(model.totalTarget, compact: true))
                            .foregroundStyle(.orange)
                    }
                    CaptionedMetric(caption: "Attainment") {
                        Text(Format.percent(model.attainment, digits: 0))
                            .foregroundStyle(model.attainment >= 1 ? Color.green : Color.primary)
                    }
                    Spacer(minLength: 0)
                }

                revenueChart
                    .frame(height: 220)

                RevenueLegend(showTargets: showTargets)
            }
            .elevatedCard(tint: .blue)
        }
    }

    private var revenueChart: some View {
        let best = model.revenue.max(by: { $0.revenue < $1.revenue })
        return Chart {
            ForEach(model.revenue) { point in
                AreaMark(
                    x: .value("Day", point.day, unit: .day),
                    y: .value("Revenue", point.revenue)
                )
                .foregroundStyle(
                    LinearGradient(colors: [Color.blue.opacity(0.32), Color.blue.opacity(0.02)],
                                   startPoint: .top, endPoint: .bottom)
                )
                .interpolationMethod(.catmullRom)

                LineMark(
                    x: .value("Day", point.day, unit: .day),
                    y: .value("Revenue", point.revenue),
                    series: .value("Series", "Revenue")
                )
                .foregroundStyle(Color.blue)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                .interpolationMethod(.catmullRom)
            }

            if showTargets {
                ForEach(model.revenue) { point in
                    LineMark(
                        x: .value("Day", point.day, unit: .day),
                        y: .value("Target", point.target),
                        series: .value("Series", "Target")
                    )
                    .foregroundStyle(Color.orange)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                }
            }

            if let best {
                RuleMark(x: .value("Best", best.day, unit: .day))
                    .foregroundStyle(Color.secondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    .annotation(position: .top, alignment: .center, spacing: 4) {
                        VStack(spacing: 1) {
                            Text("Best day")
                                .font(.caption2.weight(.semibold))
                            Text(Format.currency(best.revenue))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 6))
                    }

                PointMark(
                    x: .value("Day", best.day, unit: .day),
                    y: .value("Revenue", best.revenue)
                )
                .foregroundStyle(Color.blue)
                .symbolSize(60)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3]))
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text(Format.currency(v, compact: true))
                            .font(.caption2)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
            }
        }
        .chartPlotStyle { plot in
            plot
                .background(Color.blue.opacity(0.03))
                .border(Color.primary.opacity(0.06), width: 1)
        }
        .accessibilityLabel("Revenue chart")
    }

    // MARK: Orders chart

    private var ordersSection: some View {
        DashboardSection(title: "Orders", subtitle: "By channel, last 12 weeks", tint: .indigo) {
            Picker("Style", selection: $chartStyle) {
                ForEach(OrdersChartStyle.allCases) { style in
                    Text(style.rawValue).tag(style)
                }
            }
            .pickerStyle(.menu)
            .font(.caption)
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                Chart(model.orders) { bar in
                    if chartStyle == .stacked {
                        BarMark(
                            x: .value("Week", bar.weekLabel),
                            y: .value("Orders", bar.count)
                        )
                        .foregroundStyle(by: .value("Channel", bar.category))
                        .cornerRadius(4)
                    } else {
                        BarMark(
                            x: .value("Week", bar.weekLabel),
                            y: .value("Orders", bar.count)
                        )
                        .foregroundStyle(by: .value("Channel", bar.category))
                        .position(by: .value("Channel", bar.category))
                        .cornerRadius(3)
                    }
                }
                .chartForegroundStyleScale([
                    "Online": Color.indigo,
                    "Retail": Color.teal,
                    "Wholesale": Color.pink,
                ])
                .chartLegend(position: .bottom, alignment: .leading, spacing: 10)
                .chartYAxis {
                    AxisMarks(position: .trailing) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        AxisValueLabel()
                    }
                }
                .frame(height: 230)

                HStack(spacing: 0) {
                    ForEach(["Online", "Retail", "Wholesale"], id: \.self) { category in
                        CaptionedMetric(caption: category, alignment: .center) {
                            Text(Format.count(model.ordersTotal(for: category)))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 4)
            }
            .elevatedCard(tint: .indigo)
        }
    }

    // MARK: Insights

    private var insightsSection: some View {
        DashboardSection(title: "Insights", subtitle: "What changed and what to do next", tint: .purple) {
            Text("\(model.insights.count)")
                .font(.caption.weight(.bold).monospacedDigit())
                .pill(.purple, filled: true)
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                InsightSeverityStrip(insights: model.insights)

                ForEach(model.insights) { insight in
                    let expanded = expandedInsight == insight.id
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top, spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(insight.severity.tint.opacity(0.15))
                                    .frame(width: 34, height: 34)
                                Image(systemName: insight.severity.symbol)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(insight.severity.tint)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text(insight.severity.title)
                                        .pill(insight.severity.tint)
                                    Text(insight.metric)
                                        .font(.caption2.weight(.medium))
                                        .foregroundStyle(.secondary)
                                    Spacer(minLength: 0)
                                    Text(Format.signedPercent(insight.change))
                                        .font(.caption.weight(.bold).monospacedDigit())
                                        .foregroundStyle(insight.change >= 0 ? Color.green : Color.red)
                                }
                                Text(insight.title)
                                    .font(.subheadline.weight(.semibold))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        if expanded {
                            Text(insight.detail)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)

                            VStack(alignment: .leading, spacing: 6) {
                                ForEach(0..<3) { step in
                                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                                        Text("\(step + 1)")
                                            .font(.caption2.weight(.bold))
                                            .frame(width: 18, height: 18)
                                            .background(insight.severity.tint.opacity(0.15), in: Circle())
                                        Text(["Check the segment breakdown",
                                              "Compare with the same week last year",
                                              "Share with the owning team"][step])
                                            .font(.caption)
                                    }
                                }
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                        }

                        FlowLayout(spacing: 6, lineSpacing: 6) {
                            ForEach(insight.tags, id: \.self) { tag in
                                Text("#" + tag)
                                    .font(.caption2.weight(.medium))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Color.primary.opacity(0.06), in: Capsule())
                            }
                        }

                        Divider()

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.turn.down.right")
                                        .font(.caption2)
                                        .foregroundStyle(insight.severity.tint)
                                    Text("Suggested next step")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(insight.severity.tint)
                                }
                                Text(insight.severity == .critical ? "Page the on-call owner" : "Review in the weekly sync")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            Button(expanded ? "Less" : "More") {
                                withAnimation(.snappy) {
                                    expandedInsight = expanded ? nil : insight.id
                                }
                            }
                            .buttonStyle(ChipButtonStyle(selected: expanded, tint: insight.severity.tint))
                            Button {
                                pinCount += 1
                            } label: {
                                Image(systemName: "pin")
                            }
                            .buttonStyle(ChipButtonStyle(selected: false))
                        }
                    }
                    .elevatedCard(tint: insight.severity.tint, accentEdge: true)
                    .highlighted(expanded, tint: insight.severity.tint)
                }
            }
        }
    }

    // MARK: Regions

    private var sortedRegions: [Region] {
        switch regionSort {
        case .share: return model.regions.sorted { $0.share > $1.share }
        case .growth: return model.regions.sorted { $0.growth > $1.growth }
        case .name: return model.regions.sorted { $0.name < $1.name }
        }
    }

    private var regionsSection: some View {
        DashboardSection(title: "Regions", subtitle: "Share of revenue and growth", tint: .teal) {
            Picker("Sort", selection: $regionSort) {
                ForEach(RegionSort.allCases) { sort in
                    Text(sort.rawValue).tag(sort)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 190)
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 16) {
                    CaptionedMetric(caption: "Regions") {
                        Text("\(model.regions.count)")
                    }
                    CaptionedMetric(caption: "Growing") {
                        Text("\(model.regions.filter { $0.growth > 0 }.count)")
                            .foregroundStyle(.green)
                    }
                    CaptionedMetric(caption: "Stores") {
                        Text("\(model.regions.reduce(0) { $0 + $1.stores })")
                    }
                    Spacer(minLength: 0)
                }

                VStack(spacing: 0) {
                    ForEach(sortedRegions) { region in
                        RegionRow(region: region, maxShare: model.regions.map(\.share).max() ?? 1)
                        if region.id != sortedRegions.last?.id {
                            Divider()
                        }
                    }
                }

                HStack(spacing: 12) {
                    Label("Share", systemImage: "square.fill")
                        .foregroundStyle(.teal)
                    Label("Target", systemImage: "line.diagonal")
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("Sorted by \(regionSort.rawValue.lowercased())")
                        .foregroundStyle(.secondary)
                }
                .font(.caption2)
            }
            .elevatedCard(tint: .teal)
        }
    }

    // MARK: Funnel

    private var funnelSection: some View {
        DashboardSection(title: "Conversion funnel", subtitle: "Visitors to paid orders", tint: .orange) {
            Toggle("%", isOn: $showsFunnelPercent)
                .toggleStyle(.button)
                .buttonStyle(.bordered)
                .controlSize(.small)
        } content: {
            VStack(spacing: 6) {
                ForEach(Array(model.funnel.enumerated()), id: \.element.id) { index, stage in
                    let first = Double(model.funnel.first?.users ?? 1)
                    let fraction = Double(stage.users) / first
                    let next = index + 1 < model.funnel.count ? Double(model.funnel[index + 1].users) / first : fraction
                    FunnelStageRow(stage: stage, fraction: fraction, nextFraction: next,
                                   showsPercent: showsFunnelPercent,
                                   tint: Color.orange.opacity(1 - Double(index) * 0.14))
                }
            }
            .elevatedCard(tint: .orange)
        }
    }

    // MARK: Activity

    /// The feed: stat tiles, filter chips, 25 rows and a summary card whose layout depends on the
    /// filter. One long body, as feed screens tend to grow.
    private var activitySection: some View {
        let all = model.activity
        let items = Array(model.activity(for: activityFilter).prefix(25))
        let counts = Dictionary(grouping: all, by: \.kind).mapValues(\.count)
        let total = all.count
        let ordered = all.filter { $0.kind == .order }.compactMap(\.amount).reduce(0, +)
        let refunded = all.filter { $0.kind == .refund }.compactMap(\.amount).reduce(0, +)
        let lastHour = all.filter { $0.minutesAgo < 60 }.count
        let channels = Dictionary(grouping: all, by: \.channel).mapValues(\.count)
        let busiestChannel = channels.max(by: { $0.value < $1.value })?.key ?? "-"
        let filtered = activityFilter.map { kind in all.filter { $0.kind == kind } } ?? all
        let filteredAmount = filtered.compactMap(\.amount).reduce(0, +)
        return DashboardSection(title: "Activity", subtitle: "Latest events across channels", tint: .indigo) {
            HStack(spacing: 6) {
                KindPresenceDots(counts: counts)
                Text("\(items.count)")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .pill(.indigo)
            }
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    FeedStatTile(symbol: "bolt.fill", caption: "Last hour", tint: .orange) {
                        Text("\(lastHour)")
                    }
                    FeedStatTile(symbol: "cart.fill", caption: "Ordered", tint: .indigo) {
                        Text(Format.currency(ordered, compact: true))
                    }
                    FeedStatTile(symbol: "arrow.uturn.backward", caption: "Refunded", tint: .pink) {
                        Text(Format.currency(refunded, compact: true))
                    }
                }

                ActivityFilterBar(filter: $activityFilter, counts: counts)

                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(items) { item in
                        ActivityRowView(item: item, showsDivider: item.id != items.last?.id)
                    }
                }
                .elevatedCard()

                VStack(alignment: .leading, spacing: 10) {
                    switch activityFilter {
                    case nil:
                        HStack(alignment: .firstTextBaseline) {
                            Text("Feed summary")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(total) events")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        KindBreakdownBar(counts: counts)
                        HStack(spacing: 12) {
                            ForEach(ActivityKind.allCases) { kind in
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(kind.tint)
                                        .frame(width: 6, height: 6)
                                    Text("\(counts[kind] ?? 0)")
                                        .font(.caption2.monospacedDigit())
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        ActivityHourChart(items: all)
                            .frame(height: 80)
                        HStack(spacing: 8) {
                            Image(systemName: "person.2.fill")
                                .font(.caption)
                                .foregroundStyle(.indigo)
                            TopActorsStrip(items: all)
                        }
                        Divider()
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "info.circle")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Feed covers all channels")
                                    .font(.caption.weight(.semibold))
                                Text("Busiest: \(busiestChannel), \(channels[busiestChannel] ?? 0) events")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            Button {
                                pinCount += 1
                            } label: {
                                Label("Pin", systemImage: "pin")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(ChipButtonStyle(selected: false, tint: .indigo))
                        }
                    case .order?:
                        HStack(alignment: .firstTextBaseline) {
                            Text("Orders in the feed")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(Format.currency(filteredAmount))
                                .font(.caption.weight(.semibold).monospacedDigit())
                        }
                        ActivityHourChart(items: all, highlight: .order)
                            .frame(height: 80)
                        VStack(spacing: 6) {
                            ForEach(filtered.prefix(4)) { item in
                                HStack {
                                    Text(item.actor)
                                        .font(.caption)
                                    Spacer()
                                    Text(item.amount.map { Format.currency($0) } ?? "-")
                                        .font(.caption.monospacedDigit())
                                }
                            }
                        }
                        .padding(10)
                        .background(Color.indigo.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                        Text("Average order \(Format.currency(filteredAmount / Double(max(1, filtered.count))))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    case .refund?:
                        HStack(alignment: .firstTextBaseline) {
                            Text("Refunds in the feed")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("-" + Format.currency(filteredAmount))
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.pink)
                        }
                        TargetGauge(value: refunded / max(1, ordered), target: 0.05, tint: .pink)
                        Text("Refund rate \(Format.percent(refunded / max(1, ordered), digits: 1)) against a 5% ceiling")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        FlowLayout(spacing: 6, lineSpacing: 6) {
                            ForEach(Array(Set(filtered.flatMap(\.tags))).sorted(), id: \.self) { tag in
                                Text(tag)
                                    .pill(.pink)
                            }
                        }
                    case .signup?:
                        HStack(alignment: .firstTextBaseline) {
                            Text("New signups")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(filtered.count)")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.teal)
                        }
                        ActivityHourChart(items: all, highlight: .signup)
                            .frame(height: 80)
                        HStack(spacing: 8) {
                            ForEach(Array(channels.keys.sorted().prefix(3)), id: \.self) { channel in
                                VStack(spacing: 2) {
                                    Text("\(filtered.filter { $0.channel == channel }.count)")
                                        .font(.headline.monospacedDigit())
                                    Text(channel)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(Color.teal.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    case .review?:
                        HStack(alignment: .firstTextBaseline) {
                            Text("Reviews")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            HStack(spacing: 1) {
                                ForEach(0..<5) { star in
                                    Image(systemName: star < 4 ? "star.fill" : "star.leadinghalf.filled")
                                        .font(.caption2)
                                        .foregroundStyle(.yellow)
                                }
                            }
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(filtered.prefix(3)) { item in
                                HStack(alignment: .top, spacing: 8) {
                                    AvatarBadge(initials: item.initials, kind: item.kind)
                                        .scaleEffect(0.7)
                                        .frame(width: 30, height: 30)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.actor)
                                            .font(.caption.weight(.semibold))
                                        Text(item.subject)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        Text("\(filtered.count) reviews in the window")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    case .alert?:
                        HStack(alignment: .firstTextBaseline) {
                            Label("Alerts", systemImage: "exclamationmark.triangle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.red)
                            Spacer()
                            Text("\(filtered.count) open")
                                .font(.caption.weight(.semibold).monospacedDigit())
                        }
                        ForEach(filtered.prefix(3)) { item in
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.red.gradient)
                                    .frame(width: 4, height: 28)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.subject)
                                        .font(.caption.weight(.medium))
                                    Text(Format.relative(minutes: item.minutesAgo))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Ack") {}
                                    .buttonStyle(ChipButtonStyle(selected: false, tint: .red))
                            }
                        }
                        Text("Alerts page the owner after 15 minutes")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .elevatedCard(tint: .indigo)
            }
        }
    }

    // MARK: Shipments

    private var shipmentsSection: some View {
        let late = Shipment.sample.filter { $0.hours > 36 }.count
        return DashboardSection(title: "Shipments", subtitle: "Delivery time against the 36 h SLA", tint: .mint) {
            Text(late == 0 ? "On time" : "\(late) late")
                .font(.caption.weight(.semibold))
                .pill(late == 0 ? .green : .red)
        } content: {
            ShipmentTimelineCard(shipments: Shipment.sample)
        }
    }

    // MARK: Goals

    private var goalsSection: some View {
        DashboardSection(title: "Goals", subtitle: "This quarter", tint: .green) {
            VStack(alignment: .leading, spacing: 14) {
                HorizontalCarousel(data: model.goals, cellWidth: 150) { goal in
                    GoalCardView(goal: goal)
                }
                VStack(spacing: 10) {
                    ForEach(model.regions.prefix(4)) { region in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(region.name)
                                    .font(.caption.weight(.medium))
                                Spacer()
                                Text("\(Format.percent(region.share * 3, digits: 0)) of \(Format.percent(region.target, digits: 0))")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            TargetGauge(value: region.share * 3, target: region.target, tint: .green)
                        }
                    }
                }
                .cardSurface(tint: .green)
            }
        }
    }

    // MARK: Team

    private var teamSection: some View {
        DashboardSection(title: "Team", subtitle: "\(model.onlineCount) of \(model.team.count) online", tint: .pink) {
            Button(showsAllTeam ? "Show less" : "Show all") {
                withAnimation(.snappy) { showsAllTeam.toggle() }
            }
            .font(.caption.weight(.semibold))
        } content: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    TeamAvatarStack(members: model.team, maxVisible: 6)
                    Spacer()
                    Button("Message") {}
                        .buttonStyle(PressableButtonStyle(tint: .pink))
                }
                VStack(spacing: 0) {
                    ForEach(model.team.prefix(showsAllTeam ? model.team.count : 5)) { member in
                        TeamMemberRow(member: member)
                        Divider()
                            .padding(.leading, 48)
                    }
                }
            }
            .elevatedCard(tint: .pink)
        }
    }

    // MARK: Inventory

    private var inventoryColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 52, maximum: 80), spacing: 6)]
    }

    private var inventorySection: some View {
        let items = model.inventory.filter { inventoryFilter.includes($0) }
        return DashboardSection(title: "Inventory", subtitle: "\(items.count) SKUs by stock level", tint: .red) {
            Picker("Filter", selection: $inventoryFilter) {
                ForEach(InventoryFilter.allCases) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 170)
        } content: {
            VStack(alignment: .leading, spacing: 10) {
                InventoryLegend()
                LazyVGrid(columns: inventoryColumns, spacing: 6) {
                    ForEach(items) { item in
                        InventoryCell(item: item)
                    }
                }
            }
            .cardSurface(tint: .red, padding: 10)
        }
    }

    // MARK: Footer

    private var footerSection: some View {
        VStack(spacing: 12) {
            Divider()
            FooterLinks()
            Text("Data refreshes every 15 minutes. Figures are in USD.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Background

private struct DashboardBackground: View {
    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
            GeometryReader { geo in
                Circle()
                    .fill(Color.blue.opacity(0.10))
                    .frame(width: geo.size.width * 0.9)
                    .blur(radius: 60)
                    .offset(x: -geo.size.width * 0.3, y: -geo.size.height * 0.15)
                Circle()
                    .fill(Color.purple.opacity(0.08))
                    .frame(width: geo.size.width * 0.8)
                    .blur(radius: 70)
                    .offset(x: geo.size.width * 0.4, y: geo.size.height * 0.1)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Header pieces

private struct RangeSelector: View {
    @Binding var selection: DashboardRange
    let namespace: Namespace.ID

    var body: some View {
        HStack(spacing: 4) {
            ForEach(DashboardRange.allCases) { range in
                Button {
                    withAnimation(.snappy) { selection = range }
                } label: {
                    Text(range.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(selection == range ? Color.white : Color.primary)
                        .background {
                            if selection == range {
                                Capsule()
                                    .fill(Color.accentColor.gradient)
                                    .matchedGeometryEffect(id: "range", in: namespace)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.primary.opacity(0.06), in: Capsule())
    }
}

private struct HeaderSummaryPanel: View {
    let total: Double
    let target: Double
    let attainment: Double
    let lowStock: Int
    let online: Int

    var body: some View {
        HStack(spacing: 16) {
            GoalRingView(progress: attainment, tint: attainment >= 1 ? .green : .blue, lineWidth: 8, label: "of target")
                .frame(width: 78, height: 78)
            VStack(alignment: .leading, spacing: 8) {
                MetricPair {
                    Text("Revenue")
                } trailing: {
                    Text(Format.currency(total, compact: true))
                        .fontWeight(.semibold)
                }
                MetricPair {
                    Text("Target")
                } trailing: {
                    Text(Format.currency(target, compact: true))
                        .foregroundStyle(.orange)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.08))
                        Capsule()
                            .fill(
                                LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                            )
                            .frame(width: geo.size.width * CGFloat(attainment.clamped01))
                    }
                }
                .frame(height: 6)
            }
        }
        .glassPanel(cornerRadius: 20)
        .modifier(SoftShadow(radius: 14, y: 6, opacity: 0.06))
    }
}

/// A label on the left and a value on the right, generic over both.
private struct MetricPair<Leading: View, Trailing: View>: View {
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack {
            leading()
                .font(.footnote)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            trailing()
                .font(.footnote.monospacedDigit())
        }
    }
}

// MARK: - Revenue pieces

private struct RevenueLegend: View {
    let showTargets: Bool

    var body: some View {
        HStack(spacing: 14) {
            legendItem(color: .blue, label: "Revenue", dashed: false)
            if showTargets {
                legendItem(color: .orange, label: "Target", dashed: true)
            }
            legendItem(color: .secondary, label: "Best day", dashed: true)
            Spacer(minLength: 0)
        }
        .font(.caption2)
    }

    private func legendItem(color: Color, label: String, dashed: Bool) -> some View {
        HStack(spacing: 5) {
            Capsule()
                .stroke(color, style: StrokeStyle(lineWidth: 2, dash: dashed ? [3, 2] : []))
                .frame(width: 16, height: 2)
            Text(label)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Insight pieces

private struct InsightSeverityStrip: View {
    let insights: [Insight]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(InsightSeverity.allCases, id: \.self) { severity in
                let count = insights.filter { $0.severity == severity }.count
                VStack(spacing: 4) {
                    Image(systemName: severity.symbol)
                        .font(.footnote)
                        .foregroundStyle(severity.tint)
                    Text("\(count)")
                        .font(.headline.monospacedDigit())
                    Text(severity.title)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(severity.tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }
}

// MARK: - Region pieces

private struct RegionRow: View {
    let region: Region
    let maxShare: Double
    @State private var showsDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(region.code)
                    .font(.caption2.weight(.bold).monospaced())
                    .frame(width: 36)
                    .pill(.teal)
                Text(region.name)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text(Format.signedPercent(region.growth))
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(region.growth >= 0 ? Color.green : Color.red)
                Text(Format.percent(region.share, digits: 0))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .frame(width: 44, alignment: .trailing)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.teal.opacity(0.12))
                    Capsule()
                        .fill(
                            LinearGradient(colors: [Color.teal, Color.teal.opacity(0.6)],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: geo.size.width * CGFloat(region.share / maxShare))
                    Rectangle()
                        .fill(Color.primary.opacity(0.7))
                        .frame(width: 2, height: 12)
                        .offset(x: geo.size.width * CGFloat(region.target) - 1)
                }
            }
            .frame(height: 8)
            if showsDetail {
                HStack(spacing: 12) {
                    Label("\(region.stores) stores", systemImage: "building.2")
                    Label("Target \(Format.percent(region.target, digits: 0))", systemImage: "scope")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.snappy) { showsDetail.toggle() }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Funnel pieces

/// A trapezoid whose top edge spans `top` and bottom edge spans `bottom`, both fractions of the width.
private struct FunnelShape: Shape {
    var top: Double
    var bottom: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(top, bottom) }
        set {
            top = newValue.first
            bottom = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let topInset = rect.width * CGFloat(1 - top) / 2
        let bottomInset = rect.width * CGFloat(1 - bottom) / 2
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + topInset, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - topInset, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - bottomInset, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + bottomInset, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct FunnelStageRow: View {
    let stage: FunnelStage
    let fraction: Double
    let nextFraction: Double
    let showsPercent: Bool
    let tint: Color

    var body: some View {
        ZStack {
            FunnelShape(top: fraction, bottom: nextFraction)
                .fill(tint.gradient)
                .shadow(color: tint.opacity(0.25), radius: 3, y: 2)
            HStack {
                Text(stage.name)
                    .font(.caption.weight(.semibold))
                Spacer()
                Text(showsPercent ? Format.percent(fraction, digits: 1) : Format.count(stage.users))
                    .font(.caption.weight(.bold).monospacedDigit())
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 28)
        }
        .frame(height: 40)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Inventory pieces

private struct InventoryLegend: View {
    var body: some View {
        HStack(spacing: 10) {
            ForEach([(0.1, "Critical"), (0.3, "Low"), (0.6, "OK"), (0.9, "Healthy")], id: \.1) { level, label in
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.level(level).gradient)
                        .frame(width: 12, height: 12)
                    Text(label)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

/// One cell of the 1,000-SKU grid. Tapping flags it.
private struct InventoryCell: View {
    let item: InventoryItem
    @State private var flagged = false

    var body: some View {
        VStack(spacing: 1) {
            Text(item.shortCode)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
            Text(Format.percent(item.level, digits: 0))
                .font(.system(size: 9, weight: .medium))
                .opacity(0.85)
        }
        .foregroundStyle(item.level < 0.45 ? Color.white : Color.black.opacity(0.75))
        .frame(maxWidth: .infinity, minHeight: 40)
        .padding(2)
        .background {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color.level(item.level).gradient)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(Color.white.opacity(0.35), lineWidth: 2)
        }
        .overlay(alignment: .topTrailing) {
            if flagged {
                Image(systemName: "flag.fill")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(3)
                    .background(Color.black.opacity(0.6), in: Circle())
                    .offset(x: 3, y: -3)
            } else if item.trend != 0 {
                Image(systemName: item.trend > 0 ? "arrow.up" : "arrow.down")
                    .font(.system(size: 7, weight: .heavy))
                    .padding(2)
                    .opacity(0.7)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            flagged.toggle()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.sku) \(Format.percent(item.level, digits: 0))\(flagged ? " flagged" : "")")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Footer pieces

private struct FooterLinks: View {
    var body: some View {
        HStack(spacing: 18) {
            ForEach(["Export", "Share", "Settings", "Help"], id: \.self) { title in
                Button(title) {}
                    .font(.footnote.weight(.medium))
            }
        }
        .frame(maxWidth: .infinity)
    }
}
