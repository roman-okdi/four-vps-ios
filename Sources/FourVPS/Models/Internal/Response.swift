import Foundation

enum Response<S: Decodable, F: Decodable>: Decodable {
    case success(S)
    case failed(F)
    
    enum CodingKeys: CodingKey {
        case data
        case error
        case errorMessage
    }
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if try container.decode(Bool.self, forKey: .error) {
            self = try .failed(container.decode(F.self, forKey: .errorMessage))
        } else {
            self = try .success(container.decode(S.self, forKey: .data))
        }
    }
}
