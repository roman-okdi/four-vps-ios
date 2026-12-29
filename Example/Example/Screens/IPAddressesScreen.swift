import SwiftUI
import FourVPS

struct IPAddressesScreen: View {

    let service: FourVPSService
    let server: Server
    let price: Double?

    @State private var addresses: [IPAddress]?
    @State private var count = 1
    @State private var notice: String?

    /// 64 per server, one of which is the main address.
    private static let limit = 63

    var body: some View {
        WithLoadingView { provider in
            List {
                Section("Additional addresses") {
                    ForEach(addresses ?? []) { address in
                        HStack {
                            Text(address.name)
                                .textSelection(.enabled)
                            Spacer()
                            ConfirmButton(
                                title: "Delete",
                                systemImage: "trash",
                                role: .destructive,
                                message: "\(address.name) will be removed from \(server.name)."
                            ) {
                                provider {
                                    try await service.deleteIPAddress(serverId: server.id, ipId: address.id)
                                    notice = "\(address.name) deleted"
                                    try await reload()
                                }
                            }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                        }
                    }
                    if addresses?.isEmpty == true {
                        Text("No additional addresses")
                            .foregroundStyle(.secondary)
                    }
                }
                Section("Order") {
                    Stepper("Count: \(count)", value: $count, in: 1...Self.limit)
                    if let price {
                        LabeledContent("Price", value: (price * Double(count)).rubles)
                    }
                    ConfirmButton(
                        title: "Order addresses",
                        systemImage: "cart",
                        message: "\(count) × \(price?.rubles ?? "IP price") will be charged from your balance."
                    ) {
                        provider {
                            try await service.buyIPAddresses(serverId: server.id, count: count)
                            notice = "Addresses ordered"
                            try await reload()
                        }
                    }
                }
            }
            .task {
                guard addresses == nil else { return }
                provider { try await reload() }
            }
        }
        .navigationTitle("IP addresses")
        .notice($notice)
    }

    private func reload() async throws {
        addresses = try await service.getIPAddresses(serverId: server.id)
    }
}
