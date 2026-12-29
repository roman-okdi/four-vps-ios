import Foundation

public struct CommentParsed: Decodable, Hashable, Sendable {
    
    public let city: String?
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
    public let maxCore: String?
    public let maxDisk: String?
    public let maxRam: String?
    public let order: String?
    public let periods: [Period]?
    public let pingdomain: String?
    public let presets: [Int]?
    public let presetspl: [Int]?
    public let price: Double?
    public let ramPrice: String?
    public let tName: String?
    public let title: String?
    public let typeRam: String?
    
    enum CodingKeys: String, CodingKey {
        case city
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
        case maxCore = "max_core"
        case maxDisk = "max_disk"
        case maxRam = "max_ram"
        case order
        case periods
        case pingdomain
        case presets
        case presetspl
        case price
        case ramPrice = "ram_price"
        case tName = "t_name"
        case title
        case typeRam = "type_ram"
    }
}
