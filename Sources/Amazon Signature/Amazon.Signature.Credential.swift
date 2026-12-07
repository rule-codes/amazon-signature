extension Amazon.Signature {
    /// An access key: its id, which a request shows, and its secret, which it never does.
    public struct Credential: Sendable, Equatable {
        public let id: String
        public let secret: String

        public init(id: String, secret: String) {
            self.id = id
            self.secret = secret
        }
    }
}
