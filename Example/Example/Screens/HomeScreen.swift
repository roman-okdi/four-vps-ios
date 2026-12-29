import SwiftUI
import FourVPS

/// Root of the API tab: balance, upcoming charges, messages and the list of panels.
struct HomeScreen: View {

    let service: FourVPSService

    @State private var balance: Double?
    @State private var panels: [Panel]?

    var body: some View {
        WithLoadingView { provider in
            List {
                Section("Account") {
                    BalanceRow(service: service, balance: $balance)
                    NavigationLink("Messages") {
                        MessagesScreen(service: service)
                    }
                }
                UpcomingChargesSection(service: service, balance: $balance)
                Section("Panels") {
                    ForEach(panels ?? []) { panel in
                        NavigationLink {
                            PanelScreen(service: service, panel: panel)
                        } label: {
                            LabeledContent {
                                Text("ID \(panel.id)")
                            } label: {
                                Text(panel.name)
                                Text(panel.vmLink)
                            }
                        }
                    }
                    Button(panels == nil ? "Get panels" : "Reload panels") {
                        provider { panels = try await service.getPanels() }
                    }
                }
            }
            .task {
                guard panels == nil else { return }
                provider { panels = try await service.getPanels() }
            }
        }
        .navigationTitle("FourVPS")
    }
}

#Preview {
    NavigationStack {
        HomeScreen(service: FourVPSService(apiKey: nil))
    }
}
