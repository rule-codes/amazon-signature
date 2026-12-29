public import ISO_8601_1

extension Amazon.Signature {
    public struct Moment: Sendable, Equatable {
        let time: ISO.`8601`.`1`.DateTime

        public init(epoch: Swift.Duration) {
            time = ISO.`8601`.`1`.DateTime(clampingSecondsSinceUnixEpoch: epoch.attoseconds / 1_000_000_000_000_000_000)
        }
    }
}

extension Amazon.Signature.Moment {
    public var date: ISO.`8601`.`1`.CalendarDate { time.date }

    public var stamp: String {
        ISO.`8601`.`1`.DateTime.Formatter.format(time, date: .calendar(extended: false), time: .time(extended: false))
    }

    public var extended: String {
        ISO.`8601`.`1`.DateTime.Formatter.format(time)
    }
}

extension Amazon.Signature.Moment: Swift.Hashable {}
