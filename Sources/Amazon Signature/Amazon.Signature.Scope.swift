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
        var text = ""
        text.reserveCapacity(date.utf8.count + region.utf8.count + service.utf8.count + 15)
        text += date
        text += "/"
        text += region
        text += "/"
        text += service
        text += "/aws4_request"
        return text
    }
}
