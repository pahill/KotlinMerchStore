import Shared
import Inventory
import RunningFilms
import Staff
import TicketSales
import Charts
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: CinemaStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    heroCard
                    
                    let filmsRunning: Int32 = getNumberOfRunningFilms() ?? 0
                    let cinemaName: String = getCinemaName()

                    HStack(spacing: 14) {
                        metricCard(
                            title: "Films showing",
                            value: "\(filmsRunning)",
                            symbol: "film"
                        )
                        metricCard(
                            title: "Tickets sold",
                            value: "\(store.totalTicketsSold)",
                            symbol: "ticket.fill"
                        )
                    }

                    salesDashboard

                    VStack(alignment: .leading, spacing: 14) {
                        sectionHeading("Now showing", detail: "")

                        if store.isLoadingFilms && store.films.isEmpty {
                            ProgressView("Finding your next favorite…")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                        } else if store.films.isEmpty {
                            Text(store.filmError ?? "Check back soon for the latest films.")
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 4)
                        } else {
                            ForEach(store.films.prefix(3), id: \.self) { film in
                                HStack(spacing: 12) {
                                    Image(systemName: "play.rectangle.fill")
                                        .font(.title3)
                                        .foregroundStyle(.indigo)
                                        .frame(width: 42, height: 42)
                                        .background(.indigo.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                                    Text(film)
                                        .font(.body.weight(.medium))
                                    Spacer()
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        sectionHeading("Latest sale", detail: "")
                        if let sale = store.sales.first {
                            HStack(spacing: 14) {
                                Image(systemName: "ticket.fill")
                                    .font(.title3)
                                    .foregroundStyle(.orange)
                                    .frame(width: 46, height: 46)
                                    .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(sale.film)
                                        .font(.subheadline.weight(.semibold))
                                    Text("\(sale.ticketCount) \(sale.ticketCount == 1 ? "ticket" : "tickets")")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .padding(16)
                            .background(.background, in: RoundedRectangle(cornerRadius: 18))
                        } else {
                            Text("The next ticket sale will appear here.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 4)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 30)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Home")
        }
    }

    private var heroCard: some View {
        ZStack(alignment: .leading) {
            LinearGradient(
                colors: [Color.indigo, Color(red: 0.34, green: 0.25, blue: 0.66), Color(red: 0.54, green: 0.32, blue: 0.7)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 10) {
                Text("COMPILED FOR THE BIG SCREEN")
                    .font(.caption.weight(.bold))
                    .tracking(1.1)
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(getCinemaName())
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                Text("Your Favourite Films. Written in Kotlin.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(22)
        }
        .frame(maxWidth: .infinity, minHeight: 174, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Image("KodeeJumping")
                .resizable()
                .scaledToFit()
                .frame(width: 120, height: 120)
                .background(
                    Circle()
                        .fill(.white.opacity(0.9))
                        .overlay(Circle().stroke(Color(.systemGray3), lineWidth: 3))
                        .frame(width: 92, height: 92)
                )
                .accessibilityHidden(true)
                .offset(x: 18, y: -26)
        }
        .shadow(color: .indigo.opacity(0.2), radius: 16, x: 0, y: 8)
    }

    private var salesDashboard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeading("Sales dashboard", detail: "")

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Estimated revenue")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(store.estimatedRevenue.formatted(.currency(code: "EUR")))
                        .font(.largeTitle.weight(.bold).monospacedDigit())
                        .contentTransition(.numericText())
                }

                HStack(spacing: 12) {
                    dashboardMetric(title: "Tickets", value: store.ticketRevenue.formatted(.currency(code: "EUR")), symbol: "ticket.fill", color: .indigo)
                    dashboardMetric(title: "Snacks", value: store.snackRevenue.formatted(.currency(code: "EUR")), symbol: "popcorn.fill", color: .purple)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Revenue over time")
                        .font(.subheadline.weight(.semibold))

                    if store.salesTimeline.isEmpty {
                        Text("Revenue trends will appear as sales arrive.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, minHeight: 150, alignment: .center)
                    } else {
                        Chart(store.salesTimeline) { point in
                            LineMark(
                                x: .value("Time", point.timestamp),
                                y: .value("Tickets", point.ticketRevenue),
                                series: .value("Revenue type", "Tickets")
                            )
                            .foregroundStyle(.indigo)
                            .interpolationMethod(.catmullRom)

                            LineMark(
                                x: .value("Time", point.timestamp),
                                y: .value("Snacks", point.snackRevenue),
                                series: .value("Revenue type", "Snacks")
                            )
                            .foregroundStyle(.purple)
                            .interpolationMethod(.catmullRom)
                        }
                        .chartLegend(position: .bottom, alignment: .leading)
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 3)) {
                                AxisGridLine()
                                AxisValueLabel(format: .dateTime.hour().minute().second())
                            }
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading) { value in
                                AxisGridLine()
                                AxisValueLabel {
                                    if let amount = value.as(Double.self) {
                                        Text(amount, format: .currency(code: "EUR").precision(.fractionLength(0)))
                                    }
                                }
                            }
                        }
                        .frame(height: 190)
                        .accessibilityLabel("Cumulative ticket and snack revenue over time")
                    }
                }

                VStack(alignment: .leading, spacing: 9) {
                    Text("Snack payment mix")
                        .font(.subheadline.weight(.semibold))
                    GeometryReader { geometry in
                        let total = store.cardSnackSalesCount + store.cashSnackSalesCount
                        let cardWidth = total == 0 ? 0 : geometry.size.width * CGFloat(store.cardSnackSalesCount) / CGFloat(total)
                        if total == 0 {
                            Capsule()
                                .fill(Color(.tertiarySystemFill))
                        } else {
                            HStack(spacing: 0) {
                                Rectangle()
                                    .fill(.indigo)
                                    .frame(width: cardWidth)
                                Rectangle()
                                    .fill(.orange)
                            }
                            .clipShape(Capsule())
                        }
                    }
                    .frame(height: 10)

                    HStack {
                        Label("Card · \(store.cardSnackSalesCount)", systemImage: "creditcard.fill")
                            .foregroundStyle(.indigo)
                        Spacer()
                        Label("Cash · \(store.cashSnackSalesCount)", systemImage: "banknote.fill")
                            .foregroundStyle(.orange)
                    }
                    .font(.caption.weight(.medium))
                }
            }
            .padding(16)
            .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func dashboardMetric(title: String, value: String, symbol: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.headline.weight(.bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func metricCard(title: String, value: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundStyle(.indigo)
                .frame(width: 38, height: 38)
                .background(.indigo.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
            Text(value)
                .font(.title2.weight(.bold))
                .contentTransition(.numericText())
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func sectionHeading(_ title: String, detail: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.weight(.bold))
            Spacer()
            Text(detail)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }
}
