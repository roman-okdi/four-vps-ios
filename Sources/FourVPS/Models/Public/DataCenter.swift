import Foundation

public struct DataCenter: Decodable, Hashable, Sendable {

    public let id: Int
    public let name: String
    public let city: String?
    public let commentParsed: [CommentParsed]?
    public let corePrice: String?
    public let country: String?
    public let cpuName: String?
    public let dataCenterName: String?
    public let description: String?
    public let diskPrice: String?
    public let eth: String?
    public let flag: String?
    public let frequency: String?
    public let groupName: String?
    public let infoName: String?
    public let ipPrice: String?
    public let ipv6: Bool?
    public let ipv6id: String?
    public let maxCore: String?
    public let maxDisk: String?
    public let maxRam: String?
    public let needVerification: Bool?
    /// `"off"` when new servers cannot be ordered; absent otherwise.
    public let order: String?
    public let periods: [Period]?
    public let pingdomain: String?
    public let presets: [Int]?
    public let presetspl: [Int]?
    public let ramPrice: String?
    public let tName: String?
    public let title: String?
    public let typeRam: String?
    public let unavailable: Bool?

    public var isOrderable: Bool {
        order != "off" && unavailable != true
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case city
        case commentParsed
        case corePrice = "core_price"
        case country
        case cpuName = "cpu_name"
        case dataCenterName = "dc_name"
        case description
        case diskPrice = "disk_price"
        case eth
        case flag
        case frequency
        case groupName
        case infoName = "info_name"
        case ipPrice = "ip_price"
        case ipv6
        case ipv6id
        case maxCore = "max_core"
        case maxDisk = "max_disk"
        case maxRam = "max_ram"
        case needVerification = "need_verification"
        case order
        case periods
        case pingdomain
        case presets
        case presetspl
        case ramPrice = "ram_price"
        case tName = "t_name"
        case title
        case typeRam = "type_ram"
        case unavailable
    }
}
