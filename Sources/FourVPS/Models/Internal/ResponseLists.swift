import Foundation

struct ResponsePanels: Decodable {
    let panels: [String: Panel]
}

struct ResponsePanelIds: Decodable {
    let panelIds: [Int]
}

struct ResponseServerList: Decodable {
    let serverlist: [Server]
}

struct ResponseTarifInfo: Decodable {
    /// `nil` when the API returns `[]`, i.e. the tariff or data center does not exist.
    let tarifInfo: TarifPreset?

    enum CodingKeys: CodingKey {
        case tarifInfo
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let list = try? container.nestedUnkeyedContainer(forKey: .tarifInfo), list.isAtEnd {
            tarifInfo = nil
        } else {
            tarifInfo = try container.decode(TarifPreset.self, forKey: .tarifInfo)
        }
    }
}

struct ResponseImages: Decodable {
    let images: [String: String]
}

struct ResponseIPList: Decodable {
    let iplist: [IPAddress]
}

struct ResponseMessages: Decodable {
    let messagesList: [Message]
}

struct ResponseVMLink: Decodable {
    let redirect: String
}

/// Payload of actions that only report success (`"data": "ok"`).
struct Acknowledgement: Decodable {
    init(from decoder: any Decoder) throws {}
}
