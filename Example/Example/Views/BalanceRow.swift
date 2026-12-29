import SwiftUI
import FourVPS

/// Current balance with its own refresh button and progress, so that the rest of the screen stays still.
struct BalanceRow: View {

    let service: FourVPSService
    @Binding var balance: Double?

    @State private var isLoading = false
    @State private var loadingError: Error?

    var body: some View {
        LabeledContent("Current Balance") {
            HStack(spacing: 12) {
                Text(balance?.rubles ?? "Not loaded")
                    .monospacedDigit()
                RefreshButton(title: "Refresh balance", isLoading: isLoading, action: load)
            }
        }
        .errorAlert($loadingError)
    }

    private func load() {
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                balance = try await service.getBalance()
            } catch {
                loadingError = error
            }
        }
    }
}
