import Foundation

public struct Server: Decodable, Hashable, Identifiable, Sendable {
    public let id: Int
    public let name: String
    /// Server ID in VMmanager.
    public let vmId: Int?
    public let tariffId: Int?
    public let tariffName: String?
    public let dataCenterId: Int?
    public let price: Double?
    /// Current operating system.
    public let image: String?
    public let ramGb: Double?
    public let cpuNumber: Int?
    public let diskGb: Double?
    public let ipv4: String?
    public let status: String?
    /// Unix time the server was rented at.
    public let time: Int?
    /// Unix time the rent ends at.
    public let expired: Int?
    public let autoprolong: Int?

    public var rentedAt: Date? {
        time.map { Date(timeIntervalSince1970: TimeInterval($0)) }
    }

    public var expiresAt: Date? {
        expired.map { Date(timeIntervalSince1970: TimeInterval($0)) }
    }

    public var isAutoprolongEnabled: Bool {
        autoprolong == 1
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case vmId = "sid"
        case tariffId = "tid"
        case tariffName = "tname"
        case dataCenterId = "dc"
        case price
        case image
        case ramGb = "mem"
        case cpuNumber = "cpu"
        case diskGb = "disk"
        case ipv4
        case status
        case time
        case expired
        case autoprolong
    }
}
