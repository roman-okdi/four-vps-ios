import SwiftUI

/// Button that runs its action only after the user confirms it.
struct ConfirmButton: View {

    let title: String
    let systemImage: String
    var role: ButtonRole?
    let message: String
    /// Text the user has to type to confirm; for irreversible actions.
    var requiredText: String?
    let action: () -> Void

    @State private var isAlertPresented = false
    @State private var isSheetPresented = false
    @State private var isConfirmed = false

    var body: some View {
        Button(role: role) {
            if requiredText == nil {
                isAlertPresented = true
            } else {
                isConfirmed = false
                isSheetPresented = true
            }
        } label: {
            Label(title, systemImage: systemImage)
        }
        .alert("\(title)?", isPresented: $isAlertPresented) {
            Button("Cancel", role: .cancel) {}
            Button(title, role: role, action: action)
        } message: {
            Text(message)
        }
        // Not an alert with a text field: on iOS 18 its buttons do not see the entered text.
        .sheet(isPresented: $isSheetPresented) {
            if isConfirmed {
                action()
            }
        } content: {
            ConfirmationSheet(title: title, message: message, requiredText: requiredText ?? "") {
                isConfirmed = true
                isSheetPresented = false
            }
        }
    }
}

private struct ConfirmationSheet: View {

    let title: String
    let message: String
    let requiredText: String
    let onConfirm: () -> Void

    @State private var text = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(requiredText, text: $text)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text(message)
                        .textCase(nil)
                }
                Button(title, role: .destructive, action: onConfirm)
                    .disabled(text != requiredText)
            }
            .navigationTitle("\(title)?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
