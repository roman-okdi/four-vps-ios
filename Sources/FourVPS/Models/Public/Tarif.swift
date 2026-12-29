import Foundation

public struct Tarif: Decodable, Hashable, Sendable {
    public let clusterInfo: ClusterInfo
    public let presets: [String: TarifPreset]
}
