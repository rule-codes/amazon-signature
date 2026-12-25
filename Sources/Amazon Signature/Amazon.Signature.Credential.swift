extension Amazon.Signature {
    public struct Credential: Sendable, Equatable {
        public let id: String
        public let secret: String
        public let token: String?

        public init(id: String, secret: String, token: String? = nil) {
            self.id = id
            self.secret = secret
            self.token = token
        }
    }
}

extension Amazon.Signature.Credential: Swift.Hashable {}

extension Amazon.Signature.Credential: Swift.CustomStringConvertible, Swift.CustomDebugStringConvertible {
    public var description: String {
        var text = "Amazon.Signature.Credential(id: "
        text.reserveCapacity(text.utf8.count + id.utf8.count + 1)
        text += id
        text += ")"
        return text
    }

    public var debugDescription: String { description }
}

#if !hasFeature(Embedded)
    extension Amazon.Signature.Credential: Swift.CustomReflectable {
        public var customMirror: Mirror { Mirror(self, children: ["id": id]) }
    }
#endif
