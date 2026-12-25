#if (os(macOS) || os(Linux)) && !DEBUG
    import Amazon_Signature
    import Benchmark
    import Testing

    extension Allocations {
        static let credential = Amazon.Signature.Credential(id: "AKIAIOSFODNN7EXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY")
        static let temporary = Amazon.Signature.Credential(id: "AKIAIOSFODNN7EXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY", token: "token")
        static let moment = Amazon.Signature.Moment(epoch: .seconds(1_369_353_600))
        static let scope = Amazon.Signature.Scope(moment: moment, region: "us-east-1", service: "s3")
        static let request = Amazon.Signature.Request(
            method: "GET",
            path: .init("/test.txt"),
            headers: [
                .init("Host", "examplebucket.s3.amazonaws.com"), .init("Range", "bytes=0-9"),
                .init("x-amz-content-sha256", Amazon.Signature.empty), .init("x-amz-date", "20130524T000000Z"),
            ]
        )
        static let canonical = Amazon.Signature.canonical(request)
        static let key = Amazon.Signature.key(of: credential, for: scope)
        static let text = Amazon.Signature.text(for: canonical, at: moment, in: scope)

        @Test
        func `Amazon.Signature.Moment.init(epoch:) keeps a date and a second`() {
            Self.record("Amazon.Signature.Moment.init(epoch:)", expected: 0) { Benchmark.consume(Amazon.Signature.Moment(epoch: .seconds(1_369_353_600))) }
        }

        @Test
        func `Amazon.Signature.Credential.customMirror builds the standard library's mirror`() {
            Self.record("Amazon.Signature.Credential.customMirror", expected: 4) { Benchmark.consume(Self.credential.customMirror) }
        }

        @Test
        func `Amazon.Signature.Pair.customMirror builds the standard library's mirror`() {
            Self.record("Amazon.Signature.Pair.customMirror", expected: 4) { Benchmark.consume(Self.request.headers[0].customMirror) }
        }

        @Test
        func `Amazon.Signature.escape(_:slash:into:) writes into the caller's text`() {
            var text = ""
            text.reserveCapacity(64)
            Self.record("Amazon.Signature.escape(_:slash:into:)", expected: 0) {
                text.removeAll(keepingCapacity: true)
                Amazon.Signature.escape("/films/a film.mp4", slash: .kept, into: &text)
                Benchmark.consume(text)
            }
        }

        @Test
        func `Amazon.Signature.Request.signed builds the sorted names and their text`() {
            Self.record("Amazon.Signature.Request.signed", expected: 3) { Benchmark.consume(Self.request.signed) }
        }

        @Test
        func `Amazon.Signature.digest(_:) hashes bytes into a hexadecimal string`() {
            Self.record("Amazon.Signature.digest(_:)", expected: 1) { Benchmark.consume(Amazon.Signature.digest([1, 2, 3])) }
        }

        @Test
        func `Amazon.Signature.canonical(_:) builds each line of the canonical request`() {
            Self.record("Amazon.Signature.canonical(_:)", expected: 3) { Benchmark.consume(Amazon.Signature.canonical(Self.request)) }
        }

        @Test
        func `Amazon.Signature.text(for:at:in:) hashes the canonical request`() {
            Self.record("Amazon.Signature.text(for:at:in:)", expected: 4) {
                Benchmark.consume(Amazon.Signature.text(for: Self.canonical, at: Self.moment, in: Self.scope))
            }
        }

        @Test
        func `Amazon.Signature.key(of:for:) runs four keyed hashes`() {
            Self.record("Amazon.Signature.key(of:for:)", expected: 52) { Benchmark.consume(Amazon.Signature.key(of: Self.credential, for: Self.scope)) }
        }

        @Test
        func `Amazon.Signature.code(of:key:) runs one keyed hash`() {
            Self.record("Amazon.Signature.code(of:key:)", expected: 14) { Benchmark.consume(Amazon.Signature.code(of: Self.text, key: Self.key)) }
        }

        @Test
        func `Amazon.Signature.code(of:at:region:service:credential:) signs a request`() {
            Self.record("Amazon.Signature.code(of:at:region:service:credential:)", expected: 82) {
                Benchmark.consume(Amazon.Signature.code(of: Self.request, at: Self.moment, region: "us-east-1", service: "s3", credential: Self.credential))
            }
        }

        @Test
        func `Amazon.Signature.authorization(of:at:region:service:credential:) signs a request and writes its header`() {
            Self.record("Amazon.Signature.authorization(of:at:region:service:credential:)", expected: 90) {
                Benchmark.consume(
                    Amazon.Signature.authorization(of: Self.request, at: Self.moment, region: "us-east-1", service: "s3", credential: Self.credential)
                )
            }
        }

        @Test
        func `Amazon.Signature.Moment.date gives the calendar date`() {
            Self.record("Amazon.Signature.Moment.date", expected: 0) { Benchmark.consume(Self.moment.date) }
        }

        @Test
        func `Amazon.Signature.Moment.stamp writes the basic form of the moment`() {
            Self.record("Amazon.Signature.Moment.stamp", expected: 1) { Benchmark.consume(Self.moment.stamp) }
        }

        @Test
        func `Amazon.Signature.Moment.extended writes the extended form of the moment`() {
            Self.record("Amazon.Signature.Moment.extended", expected: 1) { Benchmark.consume(Self.moment.extended) }
        }

        @Test
        func `Amazon.Signature.Scope.init(moment:region:service:) keeps its parts`() {
            Self.record("Amazon.Signature.Scope.init(moment:region:service:)", expected: 0) {
                Benchmark.consume(Amazon.Signature.Scope(moment: Self.moment, region: "us-east-1", service: "s3"))
            }
        }

        @Test
        func `Amazon.Signature.Scope.description writes the credential scope`() {
            Self.record("Amazon.Signature.Scope.description", expected: 1) { Benchmark.consume(Self.scope.description) }
        }

        @Test
        func `Amazon.Signature.Request.bearing(_:) adds a token's header`() {
            Self.record("Amazon.Signature.Request.bearing(_:)", expected: 2) { Benchmark.consume(Self.request.bearing(Self.temporary)) }
        }

        @Test
        func `Amazon.Signature.query(lasting:in:credential:) writes the parameters of a signed link`() {
            Self.record("Amazon.Signature.query(lasting:in:credential:)", expected: 5) {
                Benchmark.consume(Amazon.Signature.query(lasting: .seconds(86_400), in: Self.scope, credential: Self.temporary))
            }
        }
    }
#endif
