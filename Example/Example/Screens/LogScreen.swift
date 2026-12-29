import SwiftUI
import FourVPS

struct LogScreen: View {

    let log: LogStore

    var body: some View {
        List(log.entries) { entry in
            NavigationLink {
                LogEntryScreen(log: log, entryID: entry.id)
            } label: {
                LogEntryRow(entry: entry)
            }
        }
        .overlay {
            if log.entries.isEmpty {
                ContentUnavailableView(
                    "No requests yet",
                    systemImage: "list.bullet.rectangle",
                    description: Text("API requests, responses and errors appear here.")
                )
            }
        }
        .navigationTitle("Log")
        .toolbar {
            Button("Clear", action: log.clear)
                .disabled(log.entries.isEmpty)
        }
    }
}

private struct LogEntryRow: View {

    let entry: LogStore.Entry

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            statusIcon
                .frame(width: 18, height: 18)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(entry.request.method) \(entry.displayPath)")
                    .font(.callout.monospaced())
                Text(entry.metadataText)
                    .font(.caption)
                    .foregroundStyle(entry.isError ? .red : .secondary)
                if let error = entry.error {
                    Text(error.localizedDescription)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .lineLimit(2)
                }
            }
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        if entry.isPending {
            ProgressView()
                .controlSize(.small)
        } else if entry.isError {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
        } else {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
    }
}

private struct LogEntryScreen: View {

    let log: LogStore
    let entryID: UUID

    var body: some View {
        Group {
            if let entry = log.entry(id: entryID) {
                content(for: entry)
            } else {
                ContentUnavailableView(
                    "Entry removed",
                    systemImage: "trash",
                    description: Text("The log was cleared.")
                )
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func content(for entry: LogStore.Entry) -> some View {
        let responseBody = entry.prettyResponseBody
        List {
            if let error = entry.error {
                Section("Error") {
                    Text(error.localizedDescription)
                        .font(.caption.monospaced())
                        .foregroundStyle(.red)
                        .textSelection(.enabled)
                }
            }

            Section("Request") {
                LabeledContent("Method", value: entry.request.method)
                LabeledContent("Time", value: entry.date.formatted(date: .omitted, time: .standard))
                if let durationText = entry.durationText {
                    LabeledContent("Duration", value: durationText)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("URL")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(entry.request.url?.absoluteString ?? entry.displayPath)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                }
                if !entry.sortedRequestHeaders.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Headers")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        ForEach(entry.sortedRequestHeaders, id: \.key) { header in
                            Text("\(header.key): \(header.value)")
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                }
                if let body = entry.requestBodyText {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Body")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(body)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                    }
                }
            }

            if let response = entry.response {
                Section("Response") {
                    LabeledContent("Status", value: "\(response.statusCode)")
                    if let body = responseBody, !body.isEmpty {
                        NavigationLink {
                            ResponseBodyScreen(title: entry.displayPath, bodyText: body)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Body")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(LogStore.Entry.bodyPreview(from: body))
                                    .font(.caption.monospaced())
                                    .lineLimit(3)
                                    .truncationMode(.tail)
                            }
                        }
                    } else {
                        Text("Empty body")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } else if entry.isPending {
                Section("Response") {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Waiting for response…")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(entry.displayPath)
        .toolbar {
            if let responseBody, !responseBody.isEmpty {
                Menu("Copy", systemImage: "doc.on.doc") {
                    Button("Copy full log") {
                        UIPasteboard.general.string = entry.formattedSummary
                    }
                    Button("Copy response body") {
                        UIPasteboard.general.string = responseBody
                    }
                }
            } else {
                Button("Copy", systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = entry.formattedSummary
                }
            }
        }
    }
}

private struct ResponseBodyScreen: View {

    let title: String
    let bodyText: String

    var body: some View {
        ScrollView {
            Text(bodyText)
                .font(.caption.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Copy", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = bodyText
            }
        }
    }
}
