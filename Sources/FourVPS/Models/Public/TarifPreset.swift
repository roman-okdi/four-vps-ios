import Foundation

public struct TarifPreset: Decodable, Hashable, Sendable {
    
    public let commentParsed: CommentParsed
    public let cpuNumber: Int
    public let dataCenterId: Int?
    public let disks: [Disk]
    public let getAvailableUpgradePresets: [String: AvailableUpgradePreset]?
    public let id: Int
    public let name: String?
    public let nameFull: String?
    public let osList: [Int]
    public let osNames: [String: String]
    public let price: Double?
    public let ramMib: Int
    public let rom: Int
    
    
    enum CodingKeys: String, CodingKey {
        case commentParsed = "commentParsed"
        case cpuNumber = "cpu_number"
        case dataCenterId = "dc_id"
        case disks = "disks"
        case getAvailableUpgradePresets = "getAvailableUpgradePresets"
        case id = "id"
        case name = "name"
        case nameFull = "nameFull"
        case osList = "osList"
        case osNames = "osNames"
        case price = "price"
        case ramMib = "ram_mib"
        case rom = "rom"
    }
}




