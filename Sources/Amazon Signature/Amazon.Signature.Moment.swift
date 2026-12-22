extension Amazon.Signature {
    public struct Moment: Sendable, Equatable {
        public let parts: [Int]

        public init(epoch: Swift.Duration) {
            let seconds = Int(epoch.components.seconds)
            let days = seconds >= 0 ? seconds / 86_400 : (seconds - 86_399) / 86_400
            let rest = seconds - days * 86_400
            let shifted = days + 719_468
            let era = (shifted >= 0 ? shifted : shifted - 146_096) / 146_097
            let day = shifted - era * 146_097
            let year = (day - day / 1_460 + day / 36_524 - day / 146_096) / 365
            let ordinal = day - (365 * year + year / 4 - year / 100)
            let turn = (5 * ordinal + 2) / 153
            let month = turn < 10 ? turn + 3 : turn - 9
            parts = [year + era * 400 + (month <= 2 ? 1 : 0), month, ordinal - (153 * turn + 2) / 5 + 1, rest / 3_600, rest % 3_600 / 60, rest % 60]
        }
    }
}

extension Amazon.Signature.Moment {
    static func append(_ value: Int, width: Int, to text: inout String) {
        let magnitude = value.magnitude
        var power: UInt = 1
        var count = value < 0 ? 2 : 1
        while magnitude / power >= 10 {
            power *= 10
            count += 1
        }
        for _ in 0..<max(0, width - count) { text.unicodeScalars.append("0") }
        if value < 0 { text.unicodeScalars.append("-") }
        while power > 0 {
            text.unicodeScalars.append(Unicode.Scalar(UInt8(0x30 + magnitude / power % 10)))
            power /= 10
        }
    }

    // swift-linter:disable:next raw concept
    // REASON: Signature V4's date stamp, eight digits YYYYMMDD that the signature hashes, as `stamp` is its full form; the moment itself owns the date.
    public var date: String {
        var text = ""
        text.reserveCapacity(8)
        Self.append(parts[0], width: 4, to: &text)
        Self.append(parts[1], width: 2, to: &text)
        Self.append(parts[2], width: 2, to: &text)
        return text
    }

    public var stamp: String {
        var text = ""
        text.reserveCapacity(16)
        Self.append(parts[0], width: 4, to: &text)
        Self.append(parts[1], width: 2, to: &text)
        Self.append(parts[2], width: 2, to: &text)
        text.unicodeScalars.append("T")
        Self.append(parts[3], width: 2, to: &text)
        Self.append(parts[4], width: 2, to: &text)
        Self.append(parts[5], width: 2, to: &text)
        text.unicodeScalars.append("Z")
        return text
    }

    public var extended: String {
        var text = ""
        text.reserveCapacity(20)
        Self.append(parts[0], width: 4, to: &text)
        text.unicodeScalars.append("-")
        Self.append(parts[1], width: 2, to: &text)
        text.unicodeScalars.append("-")
        Self.append(parts[2], width: 2, to: &text)
        text.unicodeScalars.append("T")
        Self.append(parts[3], width: 2, to: &text)
        text.unicodeScalars.append(":")
        Self.append(parts[4], width: 2, to: &text)
        text.unicodeScalars.append(":")
        Self.append(parts[5], width: 2, to: &text)
        text.unicodeScalars.append("Z")
        return text
    }
}

extension Amazon.Signature.Moment: Swift.Hashable {}
