import SwiftUI

/// A titled dashboard section with an optional trailing accessory.
struct DashboardSection<Accessory: View, Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var tint: Color = .accentColor
    @ViewBuilder var accessory: () -> Accessory
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .sectionTitle(tint: tint)
                    if let subtitle {
                        Text(subtitle)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 12)
                    }
                }
                Spacer(minLength: 8)
                accessory()
            }
            content()
        }
    }
}

extension DashboardSection where Accessory == EmptyView {
    init(title: String, subtitle: String? = nil, tint: Color = .accentColor,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.tint = tint
        self.accessory = { EmptyView() }
        self.content = content
    }
}

/// A horizontally scrolling row of cells.
struct HorizontalCarousel<Data: RandomAccessCollection, Cell: View>: View where Data.Element: Identifiable {
    let data: Data
    var spacing: CGFloat = 12
    var cellWidth: CGFloat = 160
    @ViewBuilder var cell: (Data.Element) -> Cell

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: spacing) {
                ForEach(data) { element in
                    cell(element)
                        .frame(width: cellWidth)
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 2)
        }
    }
}

/// A two-column row of a label and any value view.
struct LabeledValueRow<Value: View>: View {
    let label: String
    var symbol: String? = nil
    @ViewBuilder var value: () -> Value

    var body: some View {
        HStack(spacing: 10) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(width: 18)
            }
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 12)
            value()
                .font(.subheadline.monospacedDigit())
        }
        .padding(.vertical, 4)
    }
}

/// Lays children out in two columns when there is room, one otherwise.
struct AdaptiveColumns<Content: View>: View {
    var minColumnWidth: CGFloat = 160
    var spacing: CGFloat = 12
    @ViewBuilder var content: () -> Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: spacing) {
                content()
                    .frame(minWidth: minColumnWidth)
            }
            VStack(alignment: .leading, spacing: spacing) {
                content()
            }
        }
    }
}

/// Wraps its children onto new lines, like text.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    var lineSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        var maxX: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: min(maxX, width), height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

/// A metric with a caption underneath, generic over the value view.
struct CaptionedMetric<Value: View>: View {
    let caption: String
    var alignment: HorizontalAlignment = .leading
    @ViewBuilder var value: () -> Value

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            value()
                .font(.title3.weight(.bold).monospacedDigit())
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
