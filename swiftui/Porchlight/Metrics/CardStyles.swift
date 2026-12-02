import SwiftUI

// MARK: - Card modifiers

/// The base surface every dashboard card sits on.
struct CardSurface: ViewModifier {
    var cornerRadius: CGFloat = 18
    var padding: CGFloat = 14
    var tint: Color = .clear

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(tint.opacity(0.06))
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            }
    }
}

/// A two-layer shadow, used on top of `CardSurface`.
struct SoftShadow: ViewModifier {
    var radius: CGFloat = 10
    var y: CGFloat = 4
    var opacity: Double = 0.08

    func body(content: Content) -> some View {
        content
            .shadow(color: .black.opacity(opacity), radius: radius, x: 0, y: y)
            .shadow(color: .black.opacity(opacity / 2), radius: 1, x: 0, y: 1)
    }
}

/// `CardSurface` and `SoftShadow` together, with an optional accent edge.
struct ElevatedCard: ViewModifier {
    var tint: Color = .clear
    var accentEdge: Bool = false

    func body(content: Content) -> some View {
        content
            .modifier(CardSurface(tint: tint))
            .overlay(alignment: .leading) {
                if accentEdge {
                    UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 18, style: .continuous)
                        .fill(tint.gradient)
                        .frame(width: 4)
                }
            }
            .modifier(SoftShadow())
    }
}

/// Frosted material panel, for overlays and headers.
struct GlassPanel: ViewModifier {
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.05)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1)
            }
    }
}

/// Section title typography with a trailing rule.
struct SectionTitleStyle: ViewModifier {
    var tint: Color = .accentColor

    func body(content: Content) -> some View {
        HStack(spacing: 8) {
            Capsule()
                .fill(tint.gradient)
                .frame(width: 4, height: 18)
            content
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(height: 1)
        }
    }
}

/// A small coloured pill.
struct PillStyle: ViewModifier {
    var tint: Color
    var filled: Bool = false

    func body(content: Content) -> some View {
        content
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(filled ? Color.white : tint)
            .background {
                Capsule().fill(filled ? AnyShapeStyle(tint.gradient) : AnyShapeStyle(tint.opacity(0.14)))
            }
    }
}

/// Highlights a card with a glowing border when `active`.
struct HighlightBorder: ViewModifier {
    var active: Bool
    var tint: Color

    func body(content: Content) -> some View {
        content
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(tint.opacity(active ? 0.9 : 0), lineWidth: active ? 2 : 0)
                    .shadow(color: tint.opacity(active ? 0.5 : 0), radius: 6)
            }
            .animation(.easeOut(duration: 0.2), value: active)
    }
}

// MARK: - Button styles

struct PressableButtonStyle: ButtonStyle {
    var tint: Color = .accentColor

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .foregroundStyle(.white)
            .background(tint.gradient, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

struct ChipButtonStyle: ButtonStyle {
    var selected: Bool
    var tint: Color = .accentColor

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(selected ? Color.white : Color.primary)
            .background {
                Capsule()
                    .fill(selected ? AnyShapeStyle(tint.gradient) : AnyShapeStyle(Color.primary.opacity(0.06)))
            }
            .overlay {
                Capsule().strokeBorder(Color.primary.opacity(selected ? 0 : 0.1), lineWidth: 1)
            }
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
    }
}

// MARK: - Conveniences

extension View {
    func cardSurface(tint: Color = .clear, padding: CGFloat = 14) -> some View {
        modifier(CardSurface(padding: padding, tint: tint))
    }

    func elevatedCard(tint: Color = .clear, accentEdge: Bool = false) -> some View {
        modifier(ElevatedCard(tint: tint, accentEdge: accentEdge))
    }

    func glassPanel(cornerRadius: CGFloat = 16) -> some View {
        modifier(GlassPanel(cornerRadius: cornerRadius))
    }

    func sectionTitle(tint: Color = .accentColor) -> some View {
        modifier(SectionTitleStyle(tint: tint))
    }

    func pill(_ tint: Color, filled: Bool = false) -> some View {
        modifier(PillStyle(tint: tint, filled: filled))
    }

    func highlighted(_ active: Bool, tint: Color) -> some View {
        modifier(HighlightBorder(active: active, tint: tint))
    }

    @ViewBuilder
    func `if`<T: View>(_ condition: Bool, transform: (Self) -> T) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}
