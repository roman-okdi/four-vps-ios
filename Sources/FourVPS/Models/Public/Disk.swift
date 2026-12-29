import Foundation

public struct Disk: Decodable, Hashable, Sendable {
    public let bootOrder: Int
    public let bus: String?
    public let sizeMib: Int
    public let tags: [DiskTag]
    
    enum CodingKeys: String, CodingKey {
        case bootOrder = "boot_order"
        case bus
        case sizeMib = "size_mib"
        case tags
    }
}
