extension Amazon.Signature {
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
    public var path: String {
        "\(date)/\(region)/\(service)/aws4_request"
    }
}
