import Foundation

/// Raw HTTP response captured before decoding.
///
/// `data` may hold secrets returned by the API, such as a newly ordered server's password or a VM link.
public struct ResponseLog: Sendable {
    public let statusCode: Int
    public let headers: [String: String]
    public let data: Data

    public init(
        statusCode: Int,
        headers: [String: String],
        data: Data
    ) {
        self.statusCode = statusCode
        self.headers = headers
        self.data = data
    }
}
