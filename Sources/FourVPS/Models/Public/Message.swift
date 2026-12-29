import Foundation

public struct Message: Decodable, Hashable, Identifiable, Sendable {
    public let id: Int
    public let title: String
    /// HTML.
    public let content: String
    /// Unix time the message was received at.
    public let time: Int?

    public var date: Date? {
        time.map { Date(timeIntervalSince1970: TimeInterval($0)) }
    }
}
