import Combine
import Foundation
import Shared
import Inventory
import RunningFilms
import Staff
import TicketSales
import SwiftUI

struct TicketSaleEntry: Identifiable {
    let id = UUID()
    let film: String
    let ticketCount: Int

    init?(sale: TicketSale) {
        guard !sale.film.isEmpty, sale.tickets > 0 else {
            return nil
        }

        film = sale.film
        ticketCount = Int(sale.tickets)
    }
}

extension SnackSale: Identifiable {}

struct SalesTimelinePoint: Identifiable {
    let id = UUID()
    let timestamp: Date
    let ticketRevenue: Double
    let snackRevenue: Double
}

extension SnackStock: Identifiable {
    public var id: String { item.name }
}

@MainActor
final class CinemaStore: ObservableObject {
    @Published private(set) var films: [String] = []
    @Published private(set) var sales: [TicketSaleEntry] = []
    @Published private(set) var snackInventory: SnackInventory = getInitialSnackInventory()
    @Published private(set) var staffActivities: [String: StaffActivity] = [:]
    @Published private(set) var salesTimeline: [SalesTimelinePoint] = []
    @Published private(set) var isLoadingFilms = true
    @Published private(set) var isLoadingSales = true
    @Published private(set) var isLoadingSnackSales = true
    @Published private(set) var filmError: String?
    @Published private(set) var salesError: String?
    @Published private(set) var snackSalesError: String?
    @Published private(set) var staffActivityError: String?

    static let ticketPrice = 12.00

    var totalTicketsSold: Int {
        sales.reduce(0) { $0 + $1.ticketCount }
    }

    var ticketRevenue: Double {
        Double(totalTicketsSold) * Self.ticketPrice
    }

    var snackSales: [SnackSale] { snackInventory.recentSales }
    var totalSnacksSold: Int { Int(snackInventory.totalSnacksSold) }
    var snackRevenue: Double { snackInventory.snackRevenue }
    var cardSnackSalesCount: Int { Int(snackInventory.cardSalesCount) }
    var cashSnackSalesCount: Int { Int(snackInventory.cashSalesCount) }

    var estimatedRevenue: Double {
        ticketRevenue + snackRevenue
    }

    func ticketsSold(for film: String) -> Int {
        sales.filter { $0.film == film }.reduce(0) { $0 + $1.ticketCount }
    }

    func load() async {
        async let filmsTask: Void = loadFilms()
        async let salesTask: Void = loadSales()
        async let snackSalesTask: Void = loadSnackSales()
        async let staffTask: Void = loadStaffActivity()
        _ = await (filmsTask, salesTask, snackSalesTask, staffTask)
    }

    private func loadFilms() async {
        do {
            films = try await getRunningFilms()
        } catch {
            filmError = error.localizedDescription
        }
        isLoadingFilms = false
    }

private func loadSales() async {
    do {
        for try await ticketSale in getTicketsSold(times: 5).asAsyncSequence() {
            guard let sale = TicketSaleEntry(sale: ticketSale) else { continue }
            withAnimation(.snappy) {
                sales.insert(sale, at: 0)
                appendSalesTimelinePoint()
            }
        }
    } catch {
        salesError = error.localizedDescription
    }
    isLoadingSales = false
}

    private func loadSnackSales() async {
        do {
            for try await inventory in getSnackInventoryUpdates().asAsyncSequence() {
                withAnimation(.snappy) {
                    snackInventory = inventory
                    appendSalesTimelinePoint()
                }
            }
        } catch {
            snackSalesError = error.localizedDescription
        }
        isLoadingSnackSales = false
    }

    private func loadStaffActivity() async {
        do {
            for try await updates in getStaffActivityUpdates().asAsyncSequence() {
                withAnimation(.snappy) {
                    staffActivities = Dictionary(
                        updates.map { ($0.staffMember, $0.activity) },
                        uniquingKeysWith: { _, last in last }
                    )
                }
            }
        } catch {
            staffActivityError = error.localizedDescription
        }
    }

    private func appendSalesTimelinePoint() {
        salesTimeline.append(
            SalesTimelinePoint(timestamp: Date(), ticketRevenue: ticketRevenue, snackRevenue: snackRevenue)
        )
    }
}
