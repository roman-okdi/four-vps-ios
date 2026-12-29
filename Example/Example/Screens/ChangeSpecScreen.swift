import SwiftUI
import FourVPS

struct ChangeSpecScreen: View {

    let service: FourVPSService
    let server: Server
    let dataCenter: DataCenter?

    @State private var cores = 0
    @State private var ramGb = 0
    @State private var diskGb = 0
    @State private var notice: String?

    var body: some View {
        WithLoadingView { provider in
            List {
                Section("Add") {
                    Stepper("CPU: +\(cores)", value: $cores, in: 0...64)
                    Stepper("RAM: +\(ramGb) GB", value: $ramGb, in: 0...256)
                    Stepper("Disk: +\(diskGb) GB", value: $diskGb, in: 0...2000, step: 10)
                }
                if let dataCenter {
                    let rows = [
                        ("CPU", Self.limitText(price: dataCenter.corePrice, max: dataCenter.maxCore)),
                        ("RAM", Self.limitText(price: dataCenter.ramPrice, max: dataCenter.maxRam, unit: "GB")),
                        ("Disk", Self.limitText(price: dataCenter.diskPrice, max: dataCenter.maxDisk, unit: "GB"))
                    ].compactMap { label, value in value.map { (label, $0) } }
                    if !rows.isEmpty {
                        Section("Data center prices and limits") {
                            ForEach(rows, id: \.0) { label, value in
                                LabeledContent(label, value: value)
                            }
                        }
                    }
                }
                Section {
                    ConfirmButton(
                        title: "Add resources",
                        systemImage: "plus.circle",
                        message: "\(server.name): +\(cores) CPU, +\(ramGb) GB RAM, +\(diskGb) GB disk. "
                            + "The cost will be charged from your balance."
                    ) {
                        provider {
                            try await service.changeSpec(
                                serverId: server.id,
                                additionalCores: cores,
                                additionalRamGb: ramGb,
                                additionalDiskGb: diskGb
                            )
                            (cores, ramGb, diskGb) = (0, 0, 0)
                            notice = "Resources added"
                        }
                    }
                    .disabled(cores + ramGb + diskGb == 0)
                }
            }
        }
        .navigationTitle("Add resources")
        .notice($notice)
    }

    private static func limitText(price: String?, max: String?, unit: String? = nil) -> String? {
        var parts: [String] = []
        if let price {
            parts.append("\(price) ₽")
        }
        if let max {
            parts.append(unit.map { "max \(max) \($0)" } ?? "max \(max)")
        }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}
