import Shared
import SwiftUI

struct StaffView: View {
    @EnvironmentObject private var store: CinemaStore
    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    private let staffMembers: [StaffMember] = ShopConfigKt.getInitialStaffActivities().map { update in
        StaffMember(name: update.staffMember, activity: update.activity)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(staffMembers) { member in
                        staffCard(member)
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Staff")
        }
    }

    private func staffCard(_ member: StaffMember) -> some View {
        let activity = store.staffActivities[member.name] ?? member.activity

        return VStack(alignment: .leading, spacing: 12) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [activity.color.opacity(0.85), activity.color],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    Image(systemName: activity.symbol)
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(.white)
                }
                .frame(height: 92)

            VStack(alignment: .leading, spacing: 5) {
                Text(member.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(activity.displayTitle)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                if let watching = activity as? StaffActivity.WatchingFilm {
                    Label(watching.film, systemImage: "play.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.indigo)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .animation(.snappy, value: activity.displayTitle)
    }
}

private struct StaffMember: Identifiable {
    let name: String
    let activity: StaffActivity

    var id: String { name }
}

private extension StaffActivity {
    var displayTitle: String {
        switch self {
        case is StaffActivity.WatchingFilm:
            return "Watching film"
        case is StaffActivity.GreetingCustomers:
            return "Greeting customers"
        case is StaffActivity.SellingTickets:
            return "Selling tickets"
        case is StaffActivity.ManagingCinema:
            return "Managing cinema"
        case is StaffActivity.SellingSnacks:
            return "Selling snacks"
        default:
            return "Unknown snack"
        }
    }

    var symbol: String {
        switch self {
        case is StaffActivity.WatchingFilm:
            return "film"
        case is StaffActivity.GreetingCustomers:
            return "hand.wave.fill"
        case is StaffActivity.SellingTickets:
            return "ticket.fill"
        case is StaffActivity.ManagingCinema:
            return "briefcase.fill"
        case is StaffActivity.SellingSnacks:
            return "popcorn.fill"
        default:
            return "film"
        }
    }

    var color: Color {
        switch self {
        case is StaffActivity.WatchingFilm:
            return .indigo
        case is StaffActivity.GreetingCustomers:
            return Color(red: 0.62, green: 0.42, blue: 0.86)
        case is StaffActivity.SellingTickets:
            return .purple
        case is StaffActivity.ManagingCinema:
            return Color(red: 0.36, green: 0.18, blue: 0.56)
        case is StaffActivity.SellingSnacks:
            return Color(red: 0.72, green: 0.33, blue: 0.82)
        default:
            return .indigo
        }
    }
}
