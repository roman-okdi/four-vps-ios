import SwiftUI

extension View {

    /// Alert that reports a successful action.
    func notice(_ text: Binding<String?>) -> some View {
        alert(
            "Done",
            isPresented: Binding(
                get: { text.wrappedValue != nil },
                set: { if !$0 { text.wrappedValue = nil } }
            ),
            actions: {},
            message: { Text(text.wrappedValue ?? "") }
        )
    }
}
