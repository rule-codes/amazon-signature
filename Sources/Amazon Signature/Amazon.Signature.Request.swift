extension Amazon.Signature {
    /// What of a request is signed: its method, its path and query as they are before any escaping, the headers
    /// that are signed, and the SHA-256 of its body in hexadecimal.
    public struct Request: Sendable, Equatable {
        public let method: String
        public let path: String
        public let query: [Pair]
        public let headers: [Pair]
        public let payload: String

        public init(method: String, path: String, query: [Pair] = [], headers: [Pair], payload: String = Amazon.Signature.empty) {
            self.method = method
            self.path = path
            self.query = query
            self.headers = headers
            self.payload = payload
        }
    }

    /// A name with its value: a query's parameter, or a header.
    public struct Pair: Sendable, Equatable {
        public let name: String
        public let value: String

        public init(_ name: String, _ value: String) {
            self.name = name
            self.value = value
        }
    }
}

extension Amazon.Signature.Request {
    /// The names of the signed headers, in lowercase and in order, as a request lists them.
    public var signed: String {
        headers.map { $0.name.lowercased() }.sorted().joined(separator: ";")
    }
}
