import SwiftUI

/// Icon button for a list row that turns into a progress indicator while loading.
struct RefreshButton: View {

    private static let tapPadding: CGFloat = 13

    let title: String
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: "arrow.clockwise")
                .labelStyle(.iconOnly)
                .padding(Self.tapPadding)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        // Enlarges the tap area without enlarging the row.
        .padding(-Self.tapPadding)
        .disabled(isLoading)
        // Hidden rather than removed: the row must not change its size.
        .opacity(isLoading ? 0 : 1)
        .overlay {
            if isLoading {
                ProgressView()
            }
        }
    }
}
