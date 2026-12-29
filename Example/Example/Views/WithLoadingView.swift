import SwiftUI

struct WithLoadingView<Content: View>: View {

    typealias Action = @MainActor () async throws -> Void
    typealias ActionProvider = (@escaping Action) -> Void

    @State
    private var isLoading = false

    @State
    private var loadingError: Error?

    let content: (@escaping ActionProvider) -> Content

    init(
        @ViewBuilder content: @escaping (@escaping ActionProvider) -> Content
    ) {
        self.content = content
    }

    var body: some View {
        ZStack {
            content(make(action:))
                .disabled(isLoading)
            if isLoading {
                ProgressView()
                    .controlSize(.large)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.ultraThinMaterial)
            }
        }
        .errorAlert($loadingError)
    }

    func make(action: @escaping Action) {
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                try await action()
            } catch {
                loadingError = error
            }
        }
    }
}
