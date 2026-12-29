import SwiftUI

struct SettingsScreen: View {
    
    @Binding
    var apiKey: String
    
    var body: some View {
        KeyboardDismissView {
            VStack {
                Text("API Key")
                TextField("API key", text: $apiKey)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }
            .padding()
        }
    }
}

#Preview {
    SettingsScreen(apiKey: .constant("Demo"))
        .frame(width: 400, height: 400)
}
