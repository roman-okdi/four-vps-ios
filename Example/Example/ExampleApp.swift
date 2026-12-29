import SwiftUI
import FourVPS

private enum Constants {
    static let kAPIKey = "kAPIKey"
}

@main
struct ExampleApp: App {

    @State private var apiKey: String

    @State private var log: LogStore

    let service: FourVPSService

    init() {
        let apiKey = Keychain.string(forKey: Constants.kAPIKey) ?? ""
        _apiKey = State(initialValue: apiKey)
        let log = LogStore()
        _log = State(initialValue: log)
        service = FourVPSService(apiKey: apiKey.isEmpty ? nil : apiKey, logger: LogStoreLogger(store: log))
    }

    var body: some Scene {
        WindowGroup {
            makeTabs()
        }
        .onChange(of: apiKey) {
            let apiKey = self.apiKey.isEmpty ? nil : self.apiKey
            Keychain.set(apiKey, forKey: Constants.kAPIKey)
            Task {
                await service.set(apiKey: apiKey)
            }
        }
    }

    @ViewBuilder
    func makeTabs() -> some View {
        TabView {
            Tab("API", systemImage: "testtube.2") {
                NavigationStack {
                    HomeScreen(service: service)
                }
            }
            Tab("Log", systemImage: "list.bullet.rectangle") {
                NavigationStack {
                    LogScreen(log: log)
                }
            }
            Tab("Settings", systemImage: "gearshape") {
                SettingsScreen(apiKey: $apiKey)
            }
        }
    }
}
