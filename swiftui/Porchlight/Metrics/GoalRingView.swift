import SwiftUI

/// A circular progress gauge with a gradient stroke and the percentage in the middle.
struct GoalRingView: View {
    let progress: Double
    var tint: Color = .accentColor
    var lineWidth: CGFloat = 9
    var label: String? = nil

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress.clamped01)
                .stroke(
                    AngularGradient(colors: [tint.opacity(0.6), tint], center: .center,
                                    startAngle: .degrees(0), endAngle: .degrees(360 * progress.clamped01)),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text(Format.percent(progress, digits: 0))
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .monospacedDigit()
                if let label {
                    Text(label)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(lineWidth / 2)
    }
}

/// A goal card: the ring, its name and due date.
struct GoalCardView: View {
    let goal: Goal

    var body: some View {
        VStack(spacing: 10) {
            GoalRingView(progress: goal.progress, tint: goal.tint, label: "done")
                .frame(width: 76, height: 76)
            VStack(spacing: 2) {
                Text(goal.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Label("Due \(goal.due)", systemImage: "calendar")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .elevatedCard(tint: goal.tint)
        .accessibilityElement(children: .combine)
    }
}

/// A linear gauge with tick marks, for targets.
struct TargetGauge: View {
    let value: Double
    let target: Double
    var tint: Color = .accentColor

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(tint.gradient)
                    .frame(width: width * CGFloat(value.clamped01))
                ForEach(1..<4) { tick in
                    Rectangle()
                        .fill(Color.primary.opacity(0.12))
                        .frame(width: 1)
                        .offset(x: width * CGFloat(tick) / 4)
                }
                Rectangle()
                    .fill(Color.primary)
                    .frame(width: 2, height: geo.size.height + 6)
                    .offset(x: width * CGFloat(target.clamped01) - 1, y: 0)
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
