import SwiftUI

/// One row of the activity feed: avatar, a sentence, its amount and tags. Tapping expands it.
struct ActivityRowView: View {
    let item: ActivityItem
    var showsDivider: Bool = true
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                AvatarBadge(initials: item.initials, kind: item.kind)

                VStack(alignment: .leading, spacing: 4) {
                    sentence
                        .font(.subheadline)
                        .lineLimit(expanded ? nil : 2)

                    HStack(spacing: 6) {
                        Text("#\(item.id)")
                            .font(.caption2.monospacedDigit().weight(.semibold))
                            .foregroundStyle(.secondary)
                        Label(item.kind.rawValue, systemImage: item.kind.symbol)
                            .labelStyle(.titleAndIcon)
                            .pill(item.kind.tint)
                        Text("via " + item.channel)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        ForEach(item.tags, id: \.self) { tag in
                            Text(tag)
                                .pill(.purple)
                        }
                    }

                    if expanded {
                        VStack(alignment: .leading, spacing: 6) {
                            LabeledValueRow(label: "Channel", symbol: "antenna.radiowaves.left.and.right") {
                                Text(item.channel)
                            }
                            LabeledValueRow(label: "Reference", symbol: "number") {
                                Text("ACT-\(1000 + item.id)")
                            }
                            if let amount = item.amount {
                                LabeledValueRow(label: "Amount", symbol: "creditcard") {
                                    Text(Format.currency(amount))
                                }
                            }
                            HStack {
                                Button("Open") {}
                                    .buttonStyle(PressableButtonStyle(tint: item.kind.tint))
                                Button("Mute") {}
                                    .buttonStyle(ChipButtonStyle(selected: false))
                            }
                        }
                        .padding(10)
                        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 4) {
                    if let amount = item.amount {
                        Text((item.kind == .refund ? "-" : "") + Format.currency(amount))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(item.kind == .refund ? Color.pink : Color.primary)
                    }
                    Text(Format.relative(minutes: item.minutesAgo))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.snappy) { expanded.toggle() }
            }

            if showsDivider {
                Divider()
                    .padding(.leading, 52)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var verb: String {
        switch item.kind {
        case .order: return "ordered"
        case .refund: return "refunded"
        case .signup: return "signed up for"
        case .review: return "reviewed"
        case .alert: return "triggered an alert on"
        }
    }

    private var sentence: Text {
        Text(item.actor).fontWeight(.semibold)
            + Text(" \(verb) ")
            + Text(item.subject).foregroundColor(item.kind.tint)
    }
}

/// An initials avatar with the activity kind's symbol in its corner.
struct AvatarBadge: View {
    let initials: String
    let kind: ActivityKind

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Circle()
                .fill(
                    LinearGradient(colors: [kind.tint.opacity(0.85), kind.tint.opacity(0.45)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .frame(width: 40, height: 40)
                .overlay {
                    Text(initials)
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.white)
                }
            Image(systemName: kind.symbol)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white)
                .padding(3)
                .background(kind.tint, in: Circle())
                .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 1.5))
                .offset(x: 3, y: 3)
        }
    }
}

/// The filter chips above the feed.
struct ActivityFilterBar: View {
    @Binding var filter: ActivityKind?
    let counts: [ActivityKind: Int]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button("All") { filter = nil }
                    .buttonStyle(ChipButtonStyle(selected: filter == nil))
                ForEach(ActivityKind.allCases) { kind in
                    Button {
                        filter = filter == kind ? nil : kind
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: kind.symbol)
                            Text("\(kind.rawValue) \(counts[kind] ?? 0)")
                        }
                    }
                    .buttonStyle(ChipButtonStyle(selected: filter == kind, tint: kind.tint))
                }
            }
            .padding(.vertical, 2)
        }
    }
}
