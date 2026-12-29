import SwiftUI
import FourVPS

struct ReinstallScreen: View {

    let service: FourVPSService
    let panel: Panel
    let server: Server

    @State private var images: [(id: Int, value: String)] = []
    @State private var imageId: Int?
    @State private var password = ""
    @State private var notice: String?

    private static let minPasswordLength = 6

    var body: some View {
        WithLoadingView { provider in
            List {
                Section {
                    Picker("OS", selection: $imageId) {
                        Text("Not selected").tag(Int?.none)
                        ForEach(images, id: \.id) { image in
                            Text(image.value).tag(Int?.some(image.id))
                        }
                    }
                    TextField("New password", text: $password)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } footer: {
                    Text("The password must have at least \(Self.minPasswordLength) characters.")
                }
                Section {
                    ConfirmButton(
                        title: "Reinstall OS",
                        systemImage: "opticaldisc",
                        role: .destructive,
                        message: "All data on \(server.name) will be erased. Type the server name to confirm.",
                        requiredText: server.name
                    ) {
                        guard let imageId else { return }
                        provider {
                            try await service.reinstall(serverId: server.id, imageId: imageId, password: password)
                            notice = "Reinstallation requested"
                        }
                    }
                    .disabled(imageId == nil || password.count < Self.minPasswordLength)
                }
            }
            .task {
                guard images.isEmpty, let tariffId = server.tariffId, let dataCenterId = server.dataCenterId else {
                    return
                }
                provider {
                    images = try await service.getImages(
                        tariffId: tariffId,
                        dataCenterId: dataCenterId,
                        panelId: panel.id
                    ).sortedById
                }
            }
        }
        .navigationTitle("Reinstall OS")
        .notice($notice)
    }
}
