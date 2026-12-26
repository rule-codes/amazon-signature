#if (os(macOS) || os(Linux)) && !DEBUG
    import Amazon_Signature
    import Amazon_Signature_HTTP_Client
    import Benchmark
    import HTTP
    import HTTP_Client
    import Testing

    extension Allocations {
        @Test
        func `HTTP.Client.signed(by:region:service:now:) keeps what it signs with and both sends`() {
            let client = HTTP.Client(send: { _ throws(HTTP.Client.Error) in throw .unreachable })
            let credential = Amazon.Signature.Credential(id: "a", secret: "a")
            Self.record("HTTP.Client.signed(by:region:service:now:)", expected: 4) {
                Benchmark.consume(client.signed(by: credential, region: "a", service: "a", now: { 1 }))
            }
        }
    }
#endif
