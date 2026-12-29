import SwiftUI
import FourVPS

struct MessagesScreen: View {

    let service: FourVPSService

    @State private var messages: [Message]?

    var body: some View {
        WithLoadingView { provider in
            List(messages ?? []) { message in
                NavigationLink {
                    MessageScreen(message: message)
                } label: {
                    VStack(alignment: .leading) {
                        Text(message.title)
                        if let date = message.date {
                            Text(date, format: .dateTime)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .overlay {
                if messages?.isEmpty == true {
                    ContentUnavailableView("No messages", systemImage: "tray")
                }
            }
            .task {
                guard messages == nil else { return }
                provider { messages = try await service.getMessages() }
            }
        }
        .navigationTitle("Messages")
    }
}

private struct MessageScreen: View {

    let message: Message

    var body: some View {
        ScrollView {
            Text(plainText)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle(message.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Tags are stripped instead of rendered: the HTML importer could load remote content.
    private var plainText: String {
        message.content
            .replacing(#/<br\s*/?>/#.ignoresCase(), with: "\n")
            .replacing(#/<[^>]+>/#, with: "")
            .replacing("&nbsp;", with: " ")
            .replacing("&lt;", with: "<")
            .replacing("&gt;", with: ">")
            .replacing("&quot;", with: "\"")
            .replacing("&amp;", with: "&")
    }
}
