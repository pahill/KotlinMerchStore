import SwiftUI

struct TicketSalesView: View {
    @EnvironmentObject private var store: CinemaStore

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        summaryCard(
                            title: "Tickets sold",
                            value: store.totalTicketsSold,
                            symbol: "ticket.fill",
                            color: .orange
                        )
                        summaryCard(
                            title: "# Sales today",
                            value: store.sales.count,
                            symbol: "chart.bar.fill",
                            color: .indigo
                        )
                    }
                    .padding(.vertical, 6)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(Color.clear)
                } header: {
                    Text("At a glance")
                }

                Section {
                    if store.sales.isEmpty {
                        if store.isLoadingSales {
                            ContentUnavailableView(
                                "Waiting for ticket sales",
                                systemImage: "ticket",
                                description: Text("New sales will appear here as they come in.")
                            )
                            .listRowBackground(Color.clear)
                        } else if let error = store.salesError {
                            ContentUnavailableView(
                                "Couldn't load sales",
                                systemImage: "ticket",
                                description: Text(error)
                            )
                            .listRowBackground(Color.clear)
                        } else {
                            ContentUnavailableView(
                                "No sales yet",
                                systemImage: "ticket",
                                description: Text("Ticket sales will show up here.")
                            )
                            .listRowBackground(Color.clear)
                        }
                    } else {
                        ForEach(store.sales) { sale in
                            saleRow(sale)
                        }
                    }
                } header: {
                    Text("Recent sales")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Ticket sales")
        }
    }

    private func summaryCard(title: String, value: Int, symbol: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundStyle(color)
            Text("\(value)")
                .font(.title2.weight(.bold))
                .contentTransition(.numericText())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func saleRow(_ sale: TicketSaleEntry) -> some View {
        HStack(spacing: 13) {
            Image(systemName: "ticket.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
                .frame(width: 42, height: 42)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 4) {
                Text(sale.film)
                    .font(.subheadline.weight(.semibold))
            }

            Spacer()

            Text("+\(sale.ticketCount)")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.green)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.green.opacity(0.1), in: Capsule())
        }
        .padding(.vertical, 4)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
