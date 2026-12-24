extension Amazon.Signature {
    public struct Path: Sendable, Equatable {
        public let text: String

        public init(_ text: String) {
            self.text = text.utf8.first == 0x2F ? text : "/" + text
        }
    }
}

extension Amazon.Signature.Path: Swift.Hashable {}

extension Amazon.Signature.Path: Swift.CustomStringConvertible {
    public var description: String { text }
}
