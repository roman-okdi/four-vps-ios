import SwiftUI
import FourVPS

struct ChangeTariffScreen: View {

    let service: FourVPSService
    let server: Server

    @State private var presets: [AvailableUpgradePreset]?
    @State private var notice: String?

    var body: some View {
        WithLoadingView { provider in
            List(presets ?? [], id: \.id) { preset in
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent(preset.nameFull, value: preset.price.rubles)
                    Text("\(preset.cpuNumber) CPU · \(preset.ram) GB RAM · \(preset.rom) GB disk")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ConfirmButton(
                        title: "Switch to \(preset.name)",
                        systemImage: "arrow.up.circle",
                        message: "The new price of \(server.name) is \(preset.price.rubles). "
                            + "The difference may be charged from your balance."
                    ) {
                        provider {
                            try await service.changeTariff(serverId: server.id, presetId: preset.id)
                            notice = "Tariff changed to \(preset.nameFull)"
                        }
                    }
                    .buttonStyle(.borderless)
                }
            }
            .task {
                guard presets == nil else { return }
                provider {
                    presets = try await service.getAvailableUpgradePresets(serverId: server.id)
                        .sortedById.map(\.value)
                }
            }
        }
        .navigationTitle("Change tariff")
        .notice($notice)
    }
}
