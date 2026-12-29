import Foundation

/// Result of a successful server order.
public struct ServerOrder: Decodable, Hashable, Sendable {
    public let serverId: Int
    public let password: String

    enum CodingKeys: String, CodingKey {
        case serverId = "serverid"
        case password
    }
}
