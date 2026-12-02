import SwiftUI

/// A line through normalised values, 0...1.
struct SparklineShape: Shape {
    var values: [Double]
    var smooth: Bool = true

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard values.count > 1 else { return path }
        let step = rect.width / CGFloat(values.count - 1)
        let points = values.enumerated().map { i, v in
            CGPoint(x: rect.minX + CGFloat(i) * step, y: rect.maxY - CGFloat(v.clamped01) * rect.height)
        }
        path.move(to: points[0])
        for i in 1..<points.count {
            if smooth {
                let prev = points[i - 1]
                let cur = points[i]
                let mid = CGPoint(x: (prev.x + cur.x) / 2, y: (prev.y + cur.y) / 2)
                path.addQuadCurve(to: mid, control: prev)
                if i == points.count - 1 {
                    path.addQuadCurve(to: cur, control: cur)
                }
            } else {
                path.addLine(to: points[i])
            }
        }
        return path
    }
}

/// The area under a sparkline, closed along the bottom edge.
struct SparklineArea: Shape {
    var values: [Double]

    func path(in rect: CGRect) -> Path {
        var path = SparklineShape(values: values).path(in: rect)
        guard values.count > 1 else { return path }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct SparklineView: View {
    let values: [Double]
    var tint: Color = .accentColor
    var showsEndDot: Bool = true
    var lineWidth: CGFloat = 2

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                SparklineArea(values: values)
                    .fill(
                        LinearGradient(colors: [tint.opacity(0.28), tint.opacity(0.0)],
                                       startPoint: .top, endPoint: .bottom)
                    )
                SparklineShape(values: values)
                    .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
                if showsEndDot, let last = values.last {
                    Circle()
                        .fill(tint)
                        .frame(width: 6, height: 6)
                        .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 1.5))
                        .position(x: geo.size.width, y: geo.size.height - CGFloat(last.clamped01) * geo.size.height)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// A row of thin bars, for compact distributions.
struct MiniBars: View {
    let values: [Double]
    var tint: Color = .accentColor
    var spacing: CGFloat = 2

    var body: some View {
        GeometryReader { geo in
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(Array(values.enumerated()), id: \.offset) { _, value in
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(tint.opacity(0.35 + 0.65 * value.clamped01))
                        .frame(height: max(2, geo.size.height * CGFloat(value.clamped01)))
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .accessibilityHidden(true)
    }
}
