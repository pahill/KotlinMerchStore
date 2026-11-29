import Shared
import Inventory
import RunningFilms
import Staff
import TicketSales
import SwiftUI

struct ContentView: View {
    @StateObject private var store = CinemaStore()

    var body: some View {
        TabView {
            HomeView()
                .environmentObject(store)
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            RunningFilmsView()
                .environmentObject(store)
                .tabItem {
                    Label("Films", systemImage: "film.stack")
                }

            TicketSalesView()
                .environmentObject(store)
                .tabItem {
                    Label("Tickets", systemImage: "ticket.fill")
                }
                .badge(store.sales.count)

            StaffView()
                .environmentObject(store)
                .tabItem {
                    Label("Staff", systemImage: "person.3.fill")
                }

            InventoryView()
                .environmentObject(store)
                .tabItem {
                    Label("Inventory", systemImage: "shippingbox.fill")
                }
        }
        .task {
            await store.load()
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
