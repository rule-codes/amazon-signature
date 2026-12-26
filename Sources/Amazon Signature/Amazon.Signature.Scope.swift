import ISO_8601_1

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
    public var isStorage: Bool {
        switch service {
        case "s3", "s3express", "s3-object-lambda", "s3-outposts": true
        default: false
        }
    }
}

extension Amazon.Signature.Scope: Swift.CustomStringConvertible {
    public var description: String {
        let date = moment.date.basic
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
