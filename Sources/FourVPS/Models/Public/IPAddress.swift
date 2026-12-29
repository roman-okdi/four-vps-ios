import Foundation

public struct IPAddress: Decodable, Hashable, Identifiable, Sendable {
    public let id: Int
    /// The address itself, e.g. `1.2.3.4`.
    public let name: String
}
