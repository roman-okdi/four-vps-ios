import SwiftUI
import FourVPS

/// Tariff details and the order form.
struct TariffScreen: View {

    let service: FourVPSService
    let panel: Panel
    let dataCenter: DataCenter

    @State private var preset: TarifPreset
    @State private var images: [(id: Int, value: String)] = []
    @State private var imageId: Int?
    @State private var name = ""
    @State private var domain = ""
    @State private var period = RentPeriod.month
    @State private var order: ServerOrder?

    init(service: FourVPSService, panel: Panel, dataCenter: DataCenter, preset: TarifPreset) {
        self.service = service
        self.panel = panel
        self.dataCenter = dataCenter
        _preset = State(initialValue: preset)
    }

    var body: some View {
        WithLoadingView { provider in
            List {
                Section("Tariff") {
                    LabeledContent("ID", value: "\(preset.id)")
                    LabeledContent("Resources", value: preset.summary)
                    LabeledContent("Price per month", value: preset.monthlyPrice?.rubles ?? "Unknown")
                    Button("Get tariff info") {
                        provider {
                            if let info = try await service.getTariffInfo(
                                tariffId: preset.id,
                                dataCenterId: dataCenter.id,
                                panelId: panel.id
                            ) {
                                preset = info
                            }
                        }
                    }
                }
                Section {
                    TextField("Server name", text: $name)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    TextField("Domain (optional)", text: $domain)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Picker("OS", selection: $imageId) {
                        Text("Not selected").tag(Int?.none)
                        ForEach(images, id: \.id) { image in
                            Text(image.value).tag(Int?.some(image.id))
                        }
                    }
                    Picker("Period", selection: $period) {
                        ForEach(RentPeriod.allCases, id: \.self) { period in
                            Text(period.title).tag(period)
                        }
                    }
                    ConfirmButton(
                        title: "Order server",
                        systemImage: "cart",
                        message: "\(preset.title), \(period.title). The monthly price is "
                            + "\(preset.monthlyPrice?.rubles ?? "unknown"); the whole period will be charged "
                            + "from your balance."
                    ) {
                        guard let imageId else { return }
                        provider {
                            order = try await service.buyServer(
                                tariffId: preset.id,
                                dataCenterId: dataCenter.id,
                                imageId: imageId,
                                name: name,
                                domain: domain.isEmpty ? nil : domain,
                                period: period,
                                panelId: panel.id
                            )
                        }
                    }
                    .disabled(imageId == nil || !isNameValid)
                } header: {
                    Text("Order")
                } footer: {
                    Text("Server name: 3–125 Latin letters, digits, “-” or “_”.")
                }
                if let order {
                    Section("Ordered server") {
                        LabeledContent("ID", value: "\(order.serverId)")
                        LabeledContent("Password", value: order.password)
                    }
                    .textSelection(.enabled)
                }
            }
            .task {
                guard images.isEmpty else { return }
                provider {
                    images = try await service.getImages(
                        tariffId: preset.id,
                        dataCenterId: dataCenter.id,
                        panelId: panel.id
                    ).sortedById
                }
            }
        }
        .navigationTitle(preset.title)
    }

    private var isNameValid: Bool {
        name.wholeMatch(of: /[0-9A-Za-z_\-]{3,125}/) != nil
    }
}

private extension RentPeriod {
    var title: String {
        switch self {
        case .month: "1 month"
        case .threeMonths: "3 months"
        case .sixMonths: "6 months"
        case .year: "12 months"
        }
    }
}
