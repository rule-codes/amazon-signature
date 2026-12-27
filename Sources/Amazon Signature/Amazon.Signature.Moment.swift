public import ISO_8601_1

extension Amazon.Signature {
    public struct Moment: Sendable, Equatable {
        public let date: ISO.`8601`.`1`.CalendarDate
        let second: Int

        public init(epoch: Swift.Duration) {
            let seconds = epoch.attoseconds / 1_000_000_000_000_000_000
            let rest = seconds % 86_400
            let days = seconds / 86_400
            date = ISO.`8601`.`1`.CalendarDate(clampingDaysSinceUnixEpoch: rest < 0 ? days &- 1 : days)
            second = Int(truncatingIfNeeded: rest < 0 ? rest &+ 86_400 : rest)
        }
    }
}

extension Amazon.Signature.Moment {
    static func append(_ value: Int, to text: inout String) {
        text.unicodeScalars.append(Unicode.Scalar(UInt8(truncatingIfNeeded: 0x30 &+ value / 10)))
        text.unicodeScalars.append(Unicode.Scalar(UInt8(truncatingIfNeeded: 0x30 &+ value % 10)))
    }

    public var stamp: String {
        var text = ""
        text.reserveCapacity(16)
        text += date.basic
        text.unicodeScalars.append("T")
        Self.append(second / 3_600, to: &text)
        Self.append(second % 3_600 / 60, to: &text)
        Self.append(second % 60, to: &text)
        text.unicodeScalars.append("Z")
        return text
    }

    public var extended: String {
        var text = ""
        text.reserveCapacity(20)
        text += date.extended
        text.unicodeScalars.append("T")
        Self.append(second / 3_600, to: &text)
        text.unicodeScalars.append(":")
        Self.append(second % 3_600 / 60, to: &text)
        text.unicodeScalars.append(":")
        Self.append(second % 60, to: &text)
        text.unicodeScalars.append("Z")
        return text
    }
}

extension Amazon.Signature.Moment: Swift.Hashable {}
