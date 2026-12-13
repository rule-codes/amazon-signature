import Amazon_Signature
import Testing

@Suite
struct `Amazon.Signature Tests` {
    static let credential = Amazon.Signature.Credential(id: "AKIAIOSFODNN7EXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY")
    static let moment = Amazon.Signature.Moment(epoch: .seconds(1_369_353_600))
    static let host = Amazon.Signature.Pair("Host", "examplebucket.s3.amazonaws.com")
    static let date = Amazon.Signature.Pair("x-amz-date", "20130524T000000Z")
    static let payload = Amazon.Signature.Pair("x-amz-content-sha256", Amazon.Signature.empty)

    static func code(_ request: Amazon.Signature.Request) -> String {
        Amazon.Signature.code(of: request, at: moment, region: "us-east-1", service: "s3", credential: credential)
    }

    @Test
    func `a moment is written as a stamp, a day and a policy's expiration`() {
        #expect(Self.moment.stamp == "20130524T000000Z" && Self.moment.date == "20130524")
        #expect(Amazon.Signature.Moment(epoch: .seconds(1_796_666_399)).extended == "2026-12-07T17:59:59Z")
        #expect(Amazon.Signature.Moment(epoch: .seconds(951_782_400)).stamp == "20000229T000000Z")
    }

    @Test
    func `Amazon's example of reading a range of an object gets Amazon's signature`() {
        let request = Amazon.Signature.Request(method: "GET", path: "/test.txt", headers: [Self.host, .init("Range", "bytes=0-9"), Self.payload, Self.date])
        #expect(Self.code(request) == "f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41")
        #expect(
            Amazon.Signature.authorization(of: request, at: Self.moment, region: "us-east-1", service: "s3", credential: Self.credential)
                == "AWS4-HMAC-SHA256 Credential=AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request, "
                + "SignedHeaders=host;range;x-amz-content-sha256;x-amz-date, Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41"
        )
    }

    @Test
    func `Amazon's examples with a query get Amazon's signatures`() {
        let lifecycle = Amazon.Signature.Request(method: "GET", path: "/", query: [.init("lifecycle", "")], headers: [Self.host, Self.payload, Self.date])
        #expect(Self.code(lifecycle) == "fea454ca298b7da1c68078a5d1bdbfbbe0d65c699e0f91ac7a200a0136783543")
        let listing = Amazon.Signature.Request(
            method: "GET",
            path: "/",
            query: [.init("prefix", "J"), .init("max-keys", "2")],
            headers: [Self.host, Self.payload, Self.date]
        )
        #expect(Self.code(listing) == "34b48302e7b5fa45bde8084f4b7868a86f0a534bc59db6670ed5711ef69dc6f7")
    }

    @Test
    func `a path keeps its slashes and escapes the rest; a query escapes every reserved byte`() {
        #expect(Amazon.Signature.escaped("/films/a film, (4-5).mp4", slash: .kept) == "/films/a%20film%2C%20%284-5%29.mp4")
        #expect(Amazon.Signature.escaped("a/b~c_d.e é", slash: .escaped) == "a%2Fb~c_d.e%20%C3%A9")
    }
}
