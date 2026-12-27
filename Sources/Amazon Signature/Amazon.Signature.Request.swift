import Product_Macro

extension Amazon.Signature {
    @Memberwise
    public struct Request: Sendable, Equatable {
        public let method: String
        public let path: Path
        @Default([])
        public let query: [Pair]
        public let headers: [Pair]
        @Default(Amazon.Signature.empty)
        public let payload: String
    }
}

extension Amazon.Signature.Request {
    public var signed: String {
        var names: [String] = headers.map { $0.name.lowercased() }
        names.sort()
        var result = ""
        result.reserveCapacity(names.reduce(0) { $0 &+ $1.utf8.count &+ 1 })
        var last: String?
        for name in names where name != last {
            if last != nil { result += ";" }
            result += name
            last = name
        }
        return result
    }
}

extension Amazon.Signature.Request {
    public func bearing(_ credential: Amazon.Signature.Credential) -> Self {
        guard let token = credential.token else { return self }
        var kept: [Amazon.Signature.Pair] = []
        kept.reserveCapacity(headers.count + 1)
        for header in headers where header.name.lowercased() != Amazon.Signature.security {
            kept.append(header)
        }
        kept.append(.init(Amazon.Signature.security, token))
        return Self(method: method, path: path, query: query, headers: kept, payload: payload)
    }
}

extension Amazon.Signature.Request: Swift.Hashable {}
