import Foundation

public struct ServerInfo: Decodable, Hashable, Sendable {
    public let server: Server
    /// `nil` when the API omits the data center or describes it incompletely.
    public let dataCenter: DataCenter?
    /// Price of one additional IP address.
    public let ipPrice: Double?
    public let ipAddresses: [IPAddress]

    enum CodingKeys: String, CodingKey {
        case server = "serverInfo"
        case dataCenter = "dcInfo"
        case ipPrice
        case ipAddresses = "ipList"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        server = try container.decode(Server.self, forKey: .server)
        // Supplementary data: it must not make the server itself unavailable.
        dataCenter = try? container.decode(DataCenter.self, forKey: .dataCenter)
        ipPrice = try container.decodeIfPresent(Double.self, forKey: .ipPrice)
        ipAddresses = try container.decodeIfPresent([IPAddress].self, forKey: .ipAddresses) ?? []
    }
}
