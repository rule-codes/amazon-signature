extension Amazon.Signature {
    public struct Scope: Sendable, Equatable {
        public let moment: Moment
        public let region: String
        public let service: String

        public init(moment: Moment, region: String, service: String) {
            self.moment = moment
            self.region = region
            self.service = service
        }
    }
}

extension Amazon.Signature.Scope {
    // swift-linter:disable:next raw concept
    // REASON: Signature V4's credential scope, date/region/service/aws4_request: text the signature hashes, written with / on every platform, not a file's path.
    public var path: String {
        let date = moment.date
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

extension Amazon.Signature.Scope: Swift.Hashable {}
