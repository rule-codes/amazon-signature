extension Amazon.Signature {

    public struct Pair: Sendable, Equatable {
        public let name: String
        public let value: String

        public init(_ name: String, _ value: String) {
            self.name = name
            self.value = value
        }
    }
}

extension Amazon.Signature.Pair: Swift.Hashable {}

extension Amazon.Signature.Pair {
    var shown: String {
        name.lowercased() == Amazon.Signature.security ? "<redacted>" : value
    }
}

extension Amazon.Signature.Pair: Swift.CustomStringConvertible, Swift.CustomDebugStringConvertible {
    public var description: String { "\(name): \(shown)" }

    public var debugDescription: String { description }
}

#if !hasFeature(Embedded)
    extension Amazon.Signature.Pair: Swift.CustomReflectable {
        public var customMirror: Mirror { Mirror(self, children: ["name": name, "value": shown]) }
    }
#endif
