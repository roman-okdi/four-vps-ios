import SwiftUI
import FourVPS

struct DataCenterScreen: View {

    let service: FourVPSService
    let panel: Panel
    let dataCenter: DataCenter

    @State private var presets: [TarifPreset]?

    var body: some View {
        WithLoadingView { provider in
            List {
                Section("Data center") {
                    LabeledContent("ID", value: "\(dataCenter.id)")
                    let location = [dataCenter.country, dataCenter.city].compactMap(\.self).joined(separator: ", ")
                    if !location.isEmpty {
                        LabeledContent("Location", value: location)
                    }
                    let cpu = [dataCenter.cpuName, dataCenter.frequency].compactMap(\.self).joined(separator: ", ")
                    if !cpu.isEmpty {
                        LabeledContent("CPU", value: cpu)
                    }
                    if let eth = dataCenter.eth {
                        LabeledContent("Network", value: eth)
                    }
                    if let needVerification = dataCenter.needVerification {
                        LabeledContent("Verification", value: needVerification ? "Required" : "Not required")
                    }
                    LabeledContent("New orders", value: dataCenter.isOrderable ? "Accepted" : "Not accepted")
                }
                Section("Tariffs") {
                    ForEach(presets ?? [], id: \.id) { preset in
                        NavigationLink {
                            TariffScreen(service: service, panel: panel, dataCenter: dataCenter, preset: preset)
                        } label: {
                            LabeledContent {
                                Text(preset.monthlyPrice?.rubles ?? "")
                            } label: {
                                Text(preset.title)
                                Text(preset.summary)
                            }
                        }
                    }
                    if presets?.isEmpty == true {
                        Text("No tariffs")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .task {
                guard presets == nil else { return }
                provider {
                    presets = try await service.getTariffs(panelId: panel.id)["\(dataCenter.id)"]?
                        .presets.sortedById.map(\.value) ?? []
                }
            }
        }
        .navigationTitle(dataCenter.dataCenterName ?? dataCenter.name)
    }
}

extension TarifPreset {

    var title: String {
        nameFull ?? name ?? "ID \(id)"
    }

    var monthlyPrice: Double? {
        price ?? commentParsed.price
    }

    var summary: String {
        "\(cpuNumber) CPU · \((Double(ramMib) / 1024).formatted(.number.precision(.fractionLength(0...1)))) GB RAM"
            + " · \(rom / 1024) GB disk"
    }
}
