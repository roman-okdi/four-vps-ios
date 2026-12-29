import Foundation
import FourVPS
import Observation

/// API requests, responses and errors of the current session, newest first. Kept in memory only.
@MainActor
@Observable
final class LogStore {

    struct Entry: Identifiable {
        enum State {
            case pending
            case finished(response: ResponseLog?, error: FetchError?, duration: TimeInterval)
        }

        let request: RequestLog
        var state: State

        var id: UUID { request.id }
        var date: Date { request.date }

        var response: ResponseLog? {
            guard case let .finished(response, _, _) = state else { return nil }
            return response
        }

        var error: FetchError? {
            guard case let .finished(_, error, _) = state else { return nil }
            return error
        }

        var duration: TimeInterval? {
            guard case let .finished(_, _, duration) = state else { return nil }
            return duration
        }

        var isPending: Bool {
            if case .pending = state { return true }
            return false
        }

        var isError: Bool {
            error != nil
        }

        var displayPath: String {
            if let url = request.url {
                let query = url.query().map { "?\($0)" } ?? ""
                return url.path() + query
            }
            return "/api/\(request.path)"
        }

        var sortedRequestHeaders: [(key: String, value: String)] {
            request.headers
                .sorted { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
                .map { (key: $0.key, value: $0.value) }
        }

        var requestBodyText: String? {
            guard let body = request.body, !body.isEmpty else { return nil }
            return String(decoding: body, as: UTF8.self)
        }

        var prettyResponseBody: String? {
            guard let data = response?.data else { return nil }
            if data.isEmpty {
                return ""
            }
            if let object = try? JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed),
               let pretty = try? JSONSerialization.data(
                   withJSONObject: object,
                   options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes, .fragmentsAllowed]
               ) {
                return String(decoding: pretty, as: UTF8.self)
            }
            return String(decoding: data, as: UTF8.self)
        }

        /// Short prefix of the response body so the list row does not lay out megabytes of text.
        static func bodyPreview(from body: String) -> String {
            let lines = body.split(separator: "\n", maxSplits: 4, omittingEmptySubsequences: false)
            let sample = lines.prefix(4).joined(separator: "\n")
            if sample.count > 500 {
                return String(sample.prefix(500)) + "…"
            }
            return sample
        }

        var durationText: String? {
            guard let duration else { return nil }
            if duration < 1 {
                return "\(Int((duration * 1000).rounded())) ms"
            }
            return "\(duration.formatted(.number.precision(.fractionLength(2)))) s"
        }

        var metadataText: String {
            var parts: [String] = []
            if let statusCode = response?.statusCode {
                parts.append("\(statusCode)")
            }
            if isPending {
                parts.append("Pending")
            } else if isError {
                parts.append("Error")
            }
            if let durationText {
                parts.append(durationText)
            }
            parts.append(date.formatted(date: .omitted, time: .standard))
            return parts.joined(separator: " · ")
        }

        var formattedSummary: String {
            var sections: [String] = []

            var requestLines = [
                "=== Request ===",
                "\(request.method) \(request.url?.absoluteString ?? displayPath)",
                "Time: \(date.formatted(date: .numeric, time: .standard))"
            ]
            if let durationText {
                requestLines.append("Duration: \(durationText)")
            }
            if !sortedRequestHeaders.isEmpty {
                requestLines.append("Headers:")
                for header in sortedRequestHeaders {
                    requestLines.append("  \(header.key): \(header.value)")
                }
            }
            if let body = requestBodyText {
                requestLines.append("Body:\n\(body)")
            }
            sections.append(requestLines.joined(separator: "\n"))

            if let error {
                sections.append("=== Error ===\n\(error.localizedDescription)")
            }

            if let response {
                var responseLines = [
                    "=== Response ===",
                    "Status: \(response.statusCode)"
                ]
                if let body = prettyResponseBody, !body.isEmpty {
                    responseLines.append(body)
                }
                sections.append(responseLines.joined(separator: "\n"))
            } else if isPending {
                sections.append("=== Response ===\nPending")
            }

            return sections.joined(separator: "\n\n")
        }
    }

    private static let limit = 50

    private(set) var entries: [Entry] = []

    func entry(id: UUID) -> Entry? {
        entries.first { $0.id == id }
    }

    func recordStart(_ request: RequestLog) {
        guard !entries.contains(where: { $0.id == request.id }) else { return }
        entries.insert(Entry(request: request, state: .pending), at: 0)
        entries = Array(entries.prefix(Self.limit))
    }

    func recordFinish(
        _ request: RequestLog,
        response: ResponseLog?,
        error: FetchError?,
        duration: TimeInterval
    ) {
        let state = Entry.State.finished(response: response, error: error, duration: duration)
        if let index = entries.firstIndex(where: { $0.id == request.id }) {
            entries[index].state = state
        } else {
            entries.insert(Entry(request: request, state: state), at: 0)
            entries = Array(entries.prefix(Self.limit))
        }
    }

    func clear() {
        entries = []
    }
}

nonisolated struct LogStoreLogger: FourVPSLogger {

    let store: LogStore

    func didStartRequest(_ request: RequestLog) {
        let store = self.store
        Task { @MainActor in
            store.recordStart(request)
        }
    }

    func didFinishRequest(
        _ request: RequestLog,
        response: ResponseLog?,
        error: FetchError?,
        duration: TimeInterval
    ) {
        let store = self.store
        Task { @MainActor in
            store.recordFinish(request, response: response, error: error, duration: duration)
        }
    }
}
