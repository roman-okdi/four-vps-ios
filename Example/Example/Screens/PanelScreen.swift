import SwiftUI
import FourVPS

/// Everything that belongs to one panel: rented servers and the data centers to order new ones in.
struct PanelScreen: View {

    let service: FourVPSService
    let panel: Panel

    @State private var servers: [Server]?
    @State private var isServersListOutdated = false
    @State private var dataCenters: [DataCenter]?

    var body: some View {
        WithLoadingView { provider in
            List {
                Section("Panel") {
                    LabeledContent("ID", value: "\(panel.id)")
                    LabeledContent("Address", value: panel.vmLink)
                }
                Section("My servers") {
                    ForEach(servers ?? []) { server in
                        NavigationLink {
                            ServerScreen(service: service, panel: panel, server: server) {
                                isServersListOutdated = true
                            }
                        } label: {
                            ServerRow(server: server)
                        }
                    }
                    if servers?.isEmpty == true {
                        Text("No servers")
                            .foregroundStyle(.secondary)
                    }
                    Button(servers == nil ? "Get servers" : "Reload servers") {
                        provider { servers = try await service.getServers(panelId: panel.id) }
                    }
                }
                Section("Data centers") {
                    ForEach(dataCenters ?? [], id: \.id) { dataCenter in
                        NavigationLink {
                            DataCenterScreen(service: service, panel: panel, dataCenter: dataCenter)
                        } label: {
                            VStack(alignment: .leading) {
                                Text(dataCenter.dataCenterName ?? dataCenter.name)
                                if let cpuName = dataCenter.cpuName {
                                    Text(cpuName)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    Button(dataCenters == nil ? "Get data centers" : "Reload data centers") {
                        provider {
                            dataCenters = try await service.getDataCenters(panelId: panel.id)
                                .sortedById.map(\.value)
                        }
                    }
                }
            }
            // Runs on every appearance, including the return from a deleted server. The list must not
            // change earlier: removing the row would pop the server screen in addition to its `dismiss`.
            .task {
                guard servers == nil || isServersListOutdated else { return }
                provider {
                    servers = try await service.getServers(panelId: panel.id)
                    isServersListOutdated = false
                }
            }
        }
        .navigationTitle(panel.name)
    }
}

private struct ServerRow: View {

    let server: Server

    var body: some View {
        LabeledContent {
            Text(server.status ?? "")
        } label: {
            Text(server.name)
            Text([server.ipv4, server.tariffName].compactMap(\.self).joined(separator: " · "))
        }
    }
}
