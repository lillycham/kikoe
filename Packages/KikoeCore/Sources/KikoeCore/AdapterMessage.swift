import Foundation

/// A JSON value. The adapter's payload is an open dictionary ("and many more" keys),
/// so it is decoded loosely and only `NowPlaying` picks out typed fields.
public enum JSONValue: Equatable, Sendable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])
}

extension JSONValue: Decodable {
    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let b = try? c.decode(Bool.self) { self = .bool(b) }
        else if let n = try? c.decode(Double.self) { self = .number(n) }
        else if let s = try? c.decode(String.self) { self = .string(s) }
        else if let a = try? c.decode([JSONValue].self) { self = .array(a) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }
}

/// The merged now-playing state: the payload keys seen so far. It never holds `.null`,
/// because a `null` in a diff means "remove this key".
public typealias AdapterState = [String: JSONValue]

/// One line of `mediaremote-adapter stream`: `{"type":"data","diff":…,"payload":{…}}`.
public struct AdapterMessage: Decodable, Equatable, Sendable {
    public var type: String
    /// False: `payload` is the whole state. True: only the keys that changed.
    public var diff: Bool
    public var payload: [String: JSONValue]

    public init(type: String = "data", diff: Bool, payload: [String: JSONValue]) {
        self.type = type
        self.diff = diff
        self.payload = payload
    }

    /// Decodes one line of stream output.
    public init(line: some StringProtocol) throws {
        self = try JSONDecoder().decode(AdapterMessage.self, from: Data(line.utf8))
    }
}

/// Folds one message into the state, like `Map.union` with deletions:
/// a full message replaces the state, and a diff overwrites the keys it names,
/// where `null` deletes the key.
public func apply(_ message: AdapterMessage, to state: AdapterState) -> AdapterState {
    let base = message.diff ? state : [:]
    return message.payload.reduce(into: base) { acc, entry in
        acc[entry.key] = entry.value == .null ? nil : entry.value
    }
}
