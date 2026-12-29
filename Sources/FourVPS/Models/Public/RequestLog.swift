import Foundation

/// Outgoing API request details captured for logging.
///
/// The `Authorization` header value is redacted so the API key is never logged.
/// `body` contains the raw request payload and may still hold user-provided secrets
/// (for example, a password passed to `reinstall`).
public struct RequestLog: Sendable {
    public let id: UUID
    public let date: Date
    public let method: String
    public let path: String
    public let url: URL?
    public let headers: [String: String]
    public let body: Data?

    public init(
        id: UUID,
        date: Date,
        method: String,
        path: String,
        url: URL?,
        headers: [String: String],
        body: Data?
    ) {
        self.id = id
        self.date = date
        self.method = method
        self.path = path
        self.url = url
        self.headers = headers
        self.body = body
    }
}
