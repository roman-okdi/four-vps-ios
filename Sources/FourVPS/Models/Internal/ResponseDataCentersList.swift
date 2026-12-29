import Foundation

struct ResponseDataCentersList: Decodable {
    
    let dcList: [String: DataCenter]
}
