import Shared
import Inventory
import RunningFilms
import Staff
import TicketSales
import SwiftUI

struct InventoryView: View {
    @EnvironmentObject private var store: CinemaStore

    var body: some View {
        NavigationStack {
            List {
                Section("In stock") {
                    ForEach(store.snackInventory.stock) { stock in
                        stockRow(stock)
                    }
                }

                Section {
                    if store.snackSales.isEmpty {
                        if store.isLoadingSnackSales {
                            HStack(spacing: 10) {
                                ProgressView()
                                Text("Waiting for the first snack sale…")
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        } else if let error = store.snackSalesError {
                            Text(error)
                                .foregroundStyle(.secondary)
                        } else {
                            ContentUnavailableView(
                                "No snack sales yet",
                                systemImage: "basket",
                                description: Text("Recent snack purchases will appear here.")
                            )
                        }
                    } else {
                        ForEach(store.snackSales) { sale in
                            saleRow(sale)
                        }
                    }
                } header: {
                    Text("Last 10 sales")
                } 
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Inventory")
        }
    }

    private func stockRow(_ stock: SnackStock) -> some View {
        let item = stock.item
        let remaining = Int(stock.remaining)
        let color = stockColor(for: stock)

        return HStack(spacing: 13) {
            Image(systemName: item.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(color)
                .frame(width: 44, height: 44)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 13))

            Text(item.name)
                .font(.body.weight(.medium))

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(remaining)")
                    .font(.title3.weight(.bold).monospacedDigit())
                    .contentTransition(.numericText())
                Text(stock.isSoldOut ? "Sold out" : (stock.isLowStock ? "Low stock" : "remaining"))
                    .font(.caption2)
                    .foregroundStyle(stock.isSoldOut || stock.isLowStock ? color : Color.secondary)
            }
            .foregroundStyle(color)
        }
        .padding(.vertical, 3)
    }

    private func saleRow(_ sale: SnackSale) -> some View {
        HStack(spacing: 12) {
            Image(systemName: store.snackInventory.symbolFor(snack: sale.snack) ?? "basket.fill")
                .font(.headline)
                .foregroundStyle(.indigo)
                .frame(width: 38, height: 38)
                .background(.indigo.opacity(0.1), in: RoundedRectangle(cornerRadius: 11))

            VStack(alignment: .leading, spacing: 5) {
                Text(sale.snack)
                    .font(.subheadline.weight(.semibold))
                Label(sale.paidByCard ? "Card" : "Cash", systemImage: sale.paidByCard ? "creditcard.fill" : "banknote.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("×\(sale.quantity)")
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(.indigo)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.indigo.opacity(0.1), in: Capsule())
                .accessibilityLabel("\(sale.quantity) sold")
        }
        .padding(.vertical, 3)
    }

    private func stockColor(for stock: SnackStock) -> Color {
        if stock.isSoldOut {
            return .red
        } else if stock.isLowStock {
            return .orange
        }
        return .primary
    }
}
