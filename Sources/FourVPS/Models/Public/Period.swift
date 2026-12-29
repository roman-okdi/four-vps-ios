import Foundation

public struct Period: Decodable, Hashable, Sendable {
    public let discount: Int
    public let period: Int
}
