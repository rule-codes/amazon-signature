extension Amazon.Signature {
    /// What a signing key is good for: one day, one region and one service.
    public struct Scope: Sendable, Equatable {
        public let date: String
        public let region: String
        public let service: String

        public init(date: String, region: String, service: String) {
            self.date = date
            self.region = region
            self.service = service
        }
    }
}

extension Amazon.Signature.Scope {
    /// The scope, as a text to sign and a credential name it.
    public var path: String {
        "\(date)/\(region)/\(service)/aws4_request"
    }
}
