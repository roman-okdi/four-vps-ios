import SwiftUI
import FourVPS

struct ServerScreen: View {

    let service: FourVPSService
    let panel: Panel
    let onDelete: () -> Void

    @State private var server: Server
    @State private var info: ServerInfo?
    @State private var notice: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    init(service: FourVPSService, panel: Panel, server: Server, onDelete: @escaping () -> Void) {
        self.service = service
        self.panel = panel
        self.onDelete = onDelete
        _server = State(initialValue: server)
    }

    var body: some View {
        WithLoadingView { provider in
            List {
                Section("Power") {
                    ConfirmButton(
                        title: "Reboot",
                        systemImage: "arrow.clockwise",
                        message: "\(target) will be unavailable while it restarts."
                    ) {
                        provider {
                            try await service.reboot(serverId: server.id)
                            notice = "Reboot requested"
                        }
                    }
                    Button("Power on", systemImage: "power") {
                        provider {
                            try await service.powerOn(serverId: server.id)
                            notice = "Power on requested"
                        }
                    }
                    ConfirmButton(
                        title: "Shut down",
                        systemImage: "poweroff",
                        role: .destructive,
                        message: "\(target) will be unavailable until you power it on."
                    ) {
                        provider {
                            try await service.shutdown(serverId: server.id)
                            notice = "Shutdown requested"
                        }
                    }
                }
                makeInfoSection()
                Section("Manage") {
                    Button("Open VM panel", systemImage: "safari") {
                        provider {
                            let link = try await service.getVMLink(serverId: server.id)
                            if let url = URL(string: link) {
                                openURL(url)
                            }
                        }
                    }
                    NavigationLink("IP addresses") {
                        IPAddressesScreen(service: service, server: server, price: info?.ipPrice)
                    }
                    NavigationLink("Change tariff") {
                        ChangeTariffScreen(service: service, server: server)
                    }
                    NavigationLink("Add resources") {
                        ChangeSpecScreen(service: service, server: server, dataCenter: info?.dataCenter)
                    }
                    NavigationLink("Backups") {
                        BackupsScreen(service: service, server: server)
                    }
                    NavigationLink("Reinstall OS") {
                        ReinstallScreen(service: service, panel: panel, server: server)
                    }
                }
                Section("Rent") {
                    ConfirmButton(
                        title: "Prolong for a month",
                        systemImage: "calendar.badge.plus",
                        message: "\(server.price?.rubles ?? "The monthly price") will be charged from your balance."
                    ) {
                        provider {
                            try await service.prolong(serverId: server.id)
                            notice = "Server prolonged"
                            try await reload()
                        }
                    }
                    ConfirmButton(
                        title: "Switch autoprolong",
                        systemImage: "repeat",
                        message: server.isAutoprolongEnabled
                            ? "It is on. After switching it off, the server is lost when the rent expires."
                            : "It is off. After switching it on, your balance is charged when the rent expires."
                    ) {
                        provider {
                            let isEnabled = try await service.toggleAutoprolong(serverId: server.id)
                            notice = "Autoprolong is \(isEnabled ? "on" : "off")"
                            try await reload()
                        }
                    }
                }
                Section {
                    ConfirmButton(
                        title: "Delete server",
                        systemImage: "trash",
                        role: .destructive,
                        message: "\(target) and all its data will be deleted forever. Type the server name to confirm.",
                        requiredText: server.name
                    ) {
                        provider {
                            try await service.deleteServer(serverId: server.id)
                            onDelete()
                            dismiss()
                        }
                    }
                }
            }
            .toolbar {
                Button("Reload", systemImage: "arrow.clockwise") {
                    provider { try await reload() }
                }
            }
            .task {
                guard info == nil else { return }
                provider { try await reload() }
            }
        }
        .navigationTitle(server.name)
        .notice($notice)
    }

    /// Names the server in confirmations, so that a wrong one is not acted on.
    private var target: String {
        "\(server.name) (\(server.ipv4 ?? "ID \(server.id)"))"
    }

    private func reload() async throws {
        let info = try await service.getServerInfo(serverId: server.id)
        self.info = info
        server = info.server
    }

    private func makeInfoSection() -> some View {
        Section("Server") {
            LabeledContent("ID", value: "\(server.id)")
            makeRow("Status", server.status)
            makeRow("IPv4", server.ipv4)
            makeRow("OS", server.image)
            makeRow("Data center", info?.dataCenter?.dataCenterName)
            makeRow("Tariff", server.tariffName)
            makeRow("CPU", server.cpuNumber.map { "\($0)" })
            makeRow("RAM", server.ramGb.map { "\($0.formatted()) GB" })
            makeRow("Disk", server.diskGb.map { "\($0.formatted()) GB" })
            makeRow("Price", server.price?.rubles)
            makeRow("Expires", server.expiresAt?.formatted(date: .abbreviated, time: .shortened))
            LabeledContent("Autoprolong", value: server.isAutoprolongEnabled ? "On" : "Off")
        }
    }

    @ViewBuilder
    private func makeRow(_ title: String, _ value: String?) -> some View {
        if let value {
            LabeledContent(title, value: value)
                .textSelection(.enabled)
        }
    }
}
