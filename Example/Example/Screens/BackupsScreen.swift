import SwiftUI
import FourVPS

struct BackupsScreen: View {

    let service: FourVPSService
    let server: Server

    @State private var prices: [BackupPeriod: Double]?
    @State private var notice: String?

    var body: some View {
        WithLoadingView { provider in
            List(BackupPeriod.allCases, id: \.self) { period in
                Section(period.title) {
                    if let price = prices?[period] {
                        LabeledContent("Price", value: price.rubles)
                    }
                    ConfirmButton(
                        title: "Order backups",
                        systemImage: "externaldrive.badge.plus",
                        message: "\(period.title) backups of \(server.name): "
                            + "\(prices?[period]?.rubles ?? "the price") will be charged from your balance."
                    ) {
                        provider {
                            try await service.buyBackup(serverId: server.id, period: period)
                            notice = "\(period.title) backups ordered"
                        }
                    }
                    ConfirmButton(
                        title: "Cancel backups",
                        systemImage: "externaldrive.badge.minus",
                        role: .destructive,
                        message: "\(period.title) backups of \(server.name) will be cancelled."
                    ) {
                        provider {
                            try await service.deleteBackup(serverId: server.id, period: period)
                            notice = "\(period.title) backups cancelled"
                        }
                    }
                }
            }
            .task {
                guard prices == nil else { return }
                provider { prices = try await service.getBackupPeriods() }
            }
        }
        .navigationTitle("Backups")
        .notice($notice)
    }
}

private extension BackupPeriod {
    var title: String {
        switch self {
        case .daily: "Daily"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        }
    }
}
