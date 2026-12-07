extension Amazon.Signature {
    /// The moment a request is signed, in UTC.
    public struct Moment: Sendable, Equatable {
        /// Year, month, day, hour, minute and second.
        public let parts: [Int]

        /// The moment `seconds` after the start of 1970.
        public init(seconds: Int) {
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
    static func digits(_ value: Int, _ count: Int) -> String {
        let text = String(value)
        return String(repeating: "0", count: max(0, count - text.count)) + text
    }

    /// The day, as a scope names it: `20130524`.
    public var date: String {
        Self.digits(parts[0], 4) + Self.digits(parts[1], 2) + Self.digits(parts[2], 2)
    }

    /// The moment, as the `x-amz-date` of a request states it: `20130524T000000Z`.
    public var stamp: String {
        date + "T" + Self.digits(parts[3], 2) + Self.digits(parts[4], 2) + Self.digits(parts[5], 2) + "Z"
    }

    /// The moment, as a policy's expiration states it: `2013-05-24T00:00:00Z`.
    public var extended: String {
        Self.digits(parts[0], 4) + "-" + Self.digits(parts[1], 2) + "-" + Self.digits(parts[2], 2) + "T" + Self.digits(parts[3], 2) + ":"
            + Self.digits(parts[4], 2) + ":" + Self.digits(parts[5], 2) + "Z"
    }
}
