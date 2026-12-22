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
