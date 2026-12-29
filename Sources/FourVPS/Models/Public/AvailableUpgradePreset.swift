import Foundation

public struct AvailableUpgradePreset: Decodable, Hashable, Sendable {
    public let cpuNumber: Int
    public let id: Int
    public let name: String
    public let nameFull: String
    public let price: Double
    public let ram: Int
    public let ramMib: Int
    public let rom: Int
    public let romMib: Int
    
    enum CodingKeys: String, CodingKey {
        case cpuNumber = "cpu_number"
        case id
        case name
        case nameFull
        case price
        case ram
        case ramMib = "ram_mib"
        case rom
        case romMib = "rom_mib"
    }
}
