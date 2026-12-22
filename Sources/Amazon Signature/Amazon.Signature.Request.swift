extension Amazon.Signature {
    public struct Request: Sendable, Equatable {
        public let method: String
        // swift-linter:disable:next raw concept
        // REASON: the request's URL path, as Signature V4 signs it, written with / on every platform, not a file's path.
        public let path: String
        public let query: [Pair]
        public let headers: [Pair]
        public let payload: String

        // swift-linter:disable:next raw concept
        // REASON: the request's URL path, as Signature V4 signs it, written with / on every platform, not a file's path.
        public init(method: String, path: String, query: [Pair] = [], headers: [Pair], payload: String = Amazon.Signature.empty) {
            self.method = method
            self.path = path
            self.query = query
            self.headers = headers
            self.payload = payload
        }
    }
}

extension Amazon.Signature.Request {
    public var signed: String {
        var names: [String] = headers.map { $0.name.lowercased() }
        names.sort()
        return names.joined(separator: ";")
    }
}

extension Amazon.Signature.Request: Swift.Hashable {}
