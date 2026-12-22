extension Amazon.Signature {
    public struct Credential: Sendable, Equatable {
        public let id: String
        public let secret: String

        public init(id: String, secret: String) {
            self.id = id
            self.secret = secret
        }
    }
}

extension Amazon.Signature.Credential: Swift.Hashable {}
