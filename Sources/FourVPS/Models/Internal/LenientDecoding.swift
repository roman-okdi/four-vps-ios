import Foundation

// The 4VPS backend is not strict about JSON types: the same field may arrive as `420` or `"420"`,
// and an empty object arrives as `[]`. The `decode` overloads below take precedence over the standard
// ones inside this module, including in synthesized `Decodable` conformances, so models stay plain.

/// Any JSON scalar, convertible to the type a model expects.
enum JSONScalar: Decodable {
    case bool(Bool)
    case int(Int)
    case double(Double)
    case string(String)

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Int.self) {
            self = .int(value)
        } else if let value = try? container.decode(Double.self) {
            self = .double(value)
        } else {
            self = try .string(container.decode(String.self))
        }
    }

    var intValue: Int? {
        switch self {
        case .bool(let value): value ? 1 : 0
        case .int(let value): value
        case .double(let value): Int(exactly: value)
        case .string(let value): Int(value) ?? Double(value).flatMap { Int(exactly: $0) }
        }
    }

    var doubleValue: Double? {
        switch self {
        case .bool: nil
        case .int(let value): Double(value)
        case .double(let value): value
        case .string(let value): Double(value)
        }
    }

    var stringValue: String? {
        switch self {
        case .bool(let value): "\(value)"
        case .int(let value): "\(value)"
        case .double(let value): "\(value)"
        case .string(let value): value
        }
    }

    var boolValue: Bool? {
        switch self {
        case .bool(let value): value
        case .int(let value): value != 0
        case .double: nil
        case .string(let value): ["1": true, "true": true, "0": false, "false": false, "": false][value]
        }
    }

    var isEmptyString: Bool {
        if case .string("") = self { true } else { false }
    }
}

/// A dictionary that may arrive as a JSON array: `[]` when empty, or a list when its keys are `0..<count`.
struct LenientMap<Value: Decodable>: Decodable {
    let values: [String: Value]

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        do {
            values = try container.decode([String: Value].self)
        } catch {
            guard let list = try? container.decode([Value].self) else { throw error }
            values = Dictionary(uniqueKeysWithValues: list.enumerated().map { ("\($0.offset)", $0.element) })
        }
    }
}

extension KeyedDecodingContainer {

    func decode(_ type: Int.Type, forKey key: Key) throws -> Int {
        try convert(key) { $0.intValue }
    }

    func decode(_ type: Double.Type, forKey key: Key) throws -> Double {
        try convert(key) { $0.doubleValue }
    }

    func decode(_ type: String.Type, forKey key: Key) throws -> String {
        try convert(key) { $0.stringValue }
    }

    func decode(_ type: Bool.Type, forKey key: Key) throws -> Bool {
        try convert(key) { $0.boolValue }
    }

    func decode<V: Decodable>(_ type: [String: V].Type, forKey key: Key) throws -> [String: V] {
        try decode(LenientMap<V>.self, forKey: key).values
    }

    /// `commentParsed` is an array or a single object, depending on the method.
    func decode(_ type: [CommentParsed].Type, forKey key: Key) throws -> [CommentParsed] {
        do {
            return [try decode(CommentParsed.self, forKey: key)]
        } catch {
            var list = try nestedUnkeyedContainer(forKey: key)
            var result: [CommentParsed] = []
            while !list.isAtEnd {
                try result.append(list.decode(CommentParsed.self))
            }
            return result
        }
    }

    func decodeIfPresent(_ type: Int.Type, forKey key: Key) throws -> Int? {
        try hasValue(key) ? decode(type, forKey: key) : nil
    }

    func decodeIfPresent(_ type: Double.Type, forKey key: Key) throws -> Double? {
        try hasValue(key) ? decode(type, forKey: key) : nil
    }

    func decodeIfPresent(_ type: Bool.Type, forKey key: Key) throws -> Bool? {
        guard contains(key), try !decodeNil(forKey: key) else { return nil }
        return try decode(type, forKey: key)
    }

    func decodeIfPresent(_ type: String.Type, forKey key: Key) throws -> String? {
        guard contains(key), try !decodeNil(forKey: key) else { return nil }
        return try decode(type, forKey: key)
    }

    func decodeIfPresent<V: Decodable>(_ type: [String: V].Type, forKey key: Key) throws -> [String: V]? {
        guard contains(key), try !decodeNil(forKey: key) else { return nil }
        return try decode(type, forKey: key)
    }

    func decodeIfPresent(_ type: [CommentParsed].Type, forKey key: Key) throws -> [CommentParsed]? {
        guard contains(key), try !decodeNil(forKey: key) else { return nil }
        return try decode(type, forKey: key)
    }

    /// An empty string counts as a missing number.
    private func hasValue(_ key: Key) throws -> Bool {
        guard contains(key), try !decodeNil(forKey: key) else { return false }
        return try !decode(JSONScalar.self, forKey: key).isEmptyString
    }

    private func convert<T>(_ key: Key, _ transform: (JSONScalar) -> T?) throws -> T {
        guard let value = try transform(decode(JSONScalar.self, forKey: key)) else {
            throw DecodingError.dataCorruptedError(
                forKey: key,
                in: self,
                debugDescription: "Value is not convertible to \(T.self)"
            )
        }
        return value
    }
}
