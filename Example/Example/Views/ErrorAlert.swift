import SwiftUI

extension View {

    func errorAlert(_ error: Binding<Error?>) -> some View {
        alert(
            "Error",
            isPresented: Binding(
                get: { error.wrappedValue != nil },
                set: { if !$0 { error.wrappedValue = nil } }
            ),
            actions: {},
            message: { Text(error.wrappedValue?.localizedDescription ?? "Unknown error") }
        )
    }
}
