import SwiftUI
import FourVPS

struct UpcomingChargesSection: View {

    let service: FourVPSService
    @Binding var balance: Double?

    @State private var servers: [Server]?
    @State private var isLoading = false
    @State private var loadingError: Error?

    var body: some View {
        let upcoming = servers.map { UpcomingCharges(servers: $0, balance: balance) }
        Section {
            LabeledContent("Next \(UpcomingCharges.horizonDays) days") {
                HStack(spacing: 12) {
                    Text(upcoming.map(makeTotal) ?? "Not loaded")
                        .monospacedDigit()
                    RefreshButton(title: "Refresh upcoming charges", isLoading: isLoading, action: load)
                }
            }
            .errorAlert($loadingError)
            if let upcoming {
                if let shortfall = upcoming.shortfall, shortfall > 0 {
                    LabeledContent("Not enough on balance") {
                        Text(shortfall.rubles)
                            .bold()
                            .foregroundStyle(.red)
                    }
                }
                ForEach(upcoming.charges) { charge in
                    LabeledContent {
                        Text(charge.server.price?.rubles ?? "Unknown price")
                            .foregroundStyle(charge.isCovered == false ? .red : .secondary)
                    } label: {
                        Text(charge.server.name)
                        Text(charge.date, format: .dateTime.day().month().hour().minute())
                    }
                }
                ForEach(upcoming.expiring) { server in
                    LabeledContent {
                        Text("Autoprolong off")
                            .foregroundStyle(.orange)
                    } label: {
                        Text(server.name)
                        if let date = server.expiresAt {
                            Text("Ends \(date, format: .dateTime.day().month().hour().minute())")
                        }
                    }
                }
            }
        } header: {
            Text("Upcoming charges")
        } footer: {
            if upcoming != nil {
                Text("Estimate by the current server prices. Servers without autoprolong are not in the total.")
            }
        }
    }

    private func makeTotal(_ upcoming: UpcomingCharges) -> String {
        if upcoming.charges.isEmpty {
            return "No charges"
        }
        return (upcoming.hasUnknownPrices ? "From " : "") + upcoming.total.rubles
    }

    private func load() {
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                let balance = try await service.getBalance()
                // The API does not say whether a panel lists only its own servers, hence the deduplication.
                var servers: [Int: Server] = [:]
                for panel in try await service.getPanels() {
                    for server in try await service.getServers(panelId: panel.id) {
                        servers[server.id] = server
                    }
                }
                self.balance = balance
                self.servers = Array(servers.values)
            } catch {
                loadingError = error
            }
        }
    }
}
