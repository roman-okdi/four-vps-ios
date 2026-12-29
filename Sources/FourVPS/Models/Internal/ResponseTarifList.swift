import Foundation

struct ResponseTarifList: Decodable {
    let tarifList: [String: Tarif]
}
