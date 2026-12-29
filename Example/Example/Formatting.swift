import Foundation

extension Double {
    var rubles: String {
        "\(formatted(.number.precision(.fractionLength(0...2)))) ₽"
    }
}

extension Dictionary where Key == String {
    /// Entries of an API dictionary keyed by numeric ID, sorted by that ID.
    var sortedById: [(id: Int, value: Value)] {
        compactMap { key, value in Int(key).map { (id: $0, value: value) } }
            .sorted { $0.id < $1.id }
    }
}
