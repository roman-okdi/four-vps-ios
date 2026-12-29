import Foundation

/// `errorMessage` of a failed response: either a plain string or `{"redirect": ..., "message": ...}`.
public struct APIErrorMessage: Decodable, Hashable, Sendable, CustomStringConvertible {
    public let message: String
    /// Path on 4vps.su where the problem can be solved, e.g. `/Api/deposit/80`.
    public let redirect: String?

    public var description: String { message }

    enum CodingKeys: CodingKey {
        case message
        case redirect
    }

    public init(from decoder: any Decoder) throws {
        if let message = try? decoder.singleValueContainer().decode(String.self) {
            self.message = message
            redirect = nil
        } else {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            message = try container.decode(String.self, forKey: .message)
            redirect = try container.decodeIfPresent(String.self, forKey: .redirect)
        }
    }
}
