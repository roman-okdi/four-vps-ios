import Foundation

public enum FetchError: LocalizedError, Sendable {
    case decodingFailure(DecodingFailure)
    case failedGetHttpUrlResponse(URLResponse)
    case failedGetUrlFromUrlComponents(URLComponents)
    case incorrectResponse(IncorrectResponse)
    case incorrectUrl(String)
    case missingApiKey
    case requestError(Error)
    case responseError(Error)

    public struct DecodingFailure: Sendable {
        public let originError: Error
        public let data: Data
    }

    public struct IncorrectResponse: Sendable {
        public let response: HTTPURLResponse
        public let data: Data
    }

    public var errorDescription: String? {
        switch self {
        case .decodingFailure(let decodingFailure):
            return "Decoding error:\n\(decodingFailure.originError)"
        case .failedGetHttpUrlResponse(let urlResponse):
            return "Failed to get HTTP URL response: \(urlResponse)"
        case .failedGetUrlFromUrlComponents(let urlComponents):
            return "Failed to get URL from URL components: \(urlComponents)"
        case .incorrectResponse(let incorrectResponse):
            return "Incorrect response: \(incorrectResponse.response.statusCode)\n\(String(data: incorrectResponse.data, encoding: .utf8) ?? "")"
        case .incorrectUrl(let string):
            return "Incorrect URL: \(string)"
        case .missingApiKey:
            return "Missing API key"
        case .requestError(let error):
            return "Request error: \(error.localizedDescription), \(error)"
        case .responseError(let error):
            return error.localizedDescription
        }
    }
}
