import Foundation

public struct Panel: Decodable, Hashable, Identifiable, Sendable {
    public let id: Int
    public let name: String
    public let vmLink: String
}
