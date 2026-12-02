import SwiftUI
import Charts

struct Shipment: Identifiable {
    enum Stage: Int, CaseIterable {
        case packed, shipped, inTransit, outForDelivery, delivered

        var title: String {
            switch self {
            case .packed: return "Packed"
            case .shipped: return "Shipped"
            case .inTransit: return "In transit"
            case .outForDelivery: return "Out for delivery"
            case .delivered: return "Delivered"
            }
        }

        var symbol: String {
            switch self {
            case .packed: return "shippingbox"
            case .shipped: return "airplane.departure"
            case .inTransit: return "truck.box"
            case .outForDelivery: return "figure.walk"
            case .delivered: return "checkmark.seal.fill"
            }
        }
    }

    let id: Int
    let carrier: String
    let destination: String
    let stage: Stage
    let hours: Double

    static let sample: [Shipment] = {
        let carriers = ["UPS", "DHL", "FedEx", "USPS"]
        let cities = ["Austin", "Berlin", "Lisbon", "Osaka", "Toronto", "Nairobi", "Lima", "Oslo"]
        return (0..<8).map { i in
            Shipment(id: i, carrier: carriers[i % carriers.count], destination: cities[i % cities.count],
                     stage: Stage(rawValue: (i * 3) % 5) ?? .packed, hours: 18 + Double((i * 37) % 60))
        }
    }()
}

/// Average delivery hours per day of the last two weeks.
struct DeliveryTimeChart: View {
    private let points: [(day: Int, hours: Double)] = (0..<14).map { d in
        (day: d, hours: 30 + 10 * sin(Double(d) / 2) + Double((d * 7) % 5))
    }

    var body: some View {
        Chart {
            ForEach(points, id: \.day) { point in
                LineMark(x: .value("Day", point.day), y: .value("Hours", point.hours))
                    .interpolationMethod(.monotone)
                    .foregroundStyle(Color.mint)
                PointMark(x: .value("Day", point.day), y: .value("Hours", point.hours))
                    .symbolSize(18)
                    .foregroundStyle(Color.mint)
            }
            RuleMark(y: .value("SLA", 36))
                .foregroundStyle(Color.red.opacity(0.6))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                .annotation(position: .top, alignment: .trailing) {
                    Text("SLA 36h")
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
        }
        .chartYScale(domain: 15...50)
        .chartXAxis(.hidden)
    }
}

/// One shipment: its carrier, destination and a five-step progress track.
struct ShipmentRow: View {
    let shipment: Shipment

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: shipment.stage.symbol)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.mint)
                    .frame(width: 28, height: 28)
                    .background(Color.mint.opacity(0.14), in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(shipment.carrier) to \(shipment.destination)")
                        .font(.subheadline.weight(.medium))
                    Text(shipment.stage.title)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(Format.duration(seconds: shipment.hours * 3600))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(shipment.hours > 36 ? Color.red : Color.secondary)
            }
            GeometryReader { geo in
                let step = geo.size.width / CGFloat(Shipment.Stage.allCases.count - 1)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                        .frame(height: 4)
                    Capsule()
                        .fill(Color.mint.gradient)
                        .frame(width: step * CGFloat(shipment.stage.rawValue), height: 4)
                    ForEach(Shipment.Stage.allCases, id: \.rawValue) { stage in
                        Circle()
                            .fill(stage.rawValue <= shipment.stage.rawValue ? Color.mint : Color(uiColor: .systemBackground))
                            .overlay(Circle().stroke(Color.mint, lineWidth: 1.5))
                            .frame(width: 10, height: 10)
                            .offset(x: step * CGFloat(stage.rawValue) - 5)
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 12)
        }
        .padding(.vertical, 6)
    }
}

/// The shipments card: the delivery-time chart over the latest shipments.
struct ShipmentTimelineCard: View {
    let shipments: [Shipment]
    @State private var showsAll = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            DeliveryTimeChart()
                .frame(height: 110)
            ForEach(shipments.prefix(showsAll ? shipments.count : 3)) { shipment in
                ShipmentRow(shipment: shipment)
                if shipment.id != shipments.prefix(showsAll ? shipments.count : 3).last?.id {
                    Divider()
                }
            }
            Button(showsAll ? "Show fewer" : "Show all \(shipments.count)") {
                withAnimation(.snappy) { showsAll.toggle() }
            }
            .font(.caption.weight(.semibold))
        }
        .elevatedCard(tint: .mint)
    }
}
