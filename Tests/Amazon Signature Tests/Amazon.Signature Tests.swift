import Amazon_Signature
import ISO_8601_1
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
        #expect(Self.moment.stamp == "20130524T000000Z" && Self.moment.date.basic == "20130524")
        #expect(Amazon.Signature.Moment(epoch: .seconds(1_796_666_399)).extended == "2026-12-07T17:59:59Z")
        #expect(Amazon.Signature.Moment(epoch: .seconds(951_782_400)).stamp == "20000229T000000Z")
    }

    @Test
    func `a path starts with a slash, and a scope is written as the signature hashes it`() {
        #expect(Amazon.Signature.Path("").text == "/" && Amazon.Signature.Path("a/b").text == "/a/b")
        #expect(Amazon.Signature.Path("//a").text == "//a")
        #expect("\(Self.scope)" == "20150830/us-east-1/service/aws4_request")
    }

    @Test
    func `Amazon's example of reading a range of an object gets Amazon's signature`() {
        let request = Amazon.Signature.Request(method: "GET", path: .init("/test.txt"), headers: [Self.host, .init("Range", "bytes=0-9"), Self.payload, Self.date])
        #expect(Self.code(request) == "f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41")
        #expect(
            Amazon.Signature.authorization(of: request, at: Self.moment, region: "us-east-1", service: "s3", credential: Self.credential)
                == "AWS4-HMAC-SHA256 Credential=AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request, "
                + "SignedHeaders=host;range;x-amz-content-sha256;x-amz-date, Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41"
        )
    }

    @Test
    func `Amazon's examples with a query get Amazon's signatures`() {
        let lifecycle = Amazon.Signature.Request(method: "GET", path: .init("/"), query: [.init("lifecycle", "")], headers: [Self.host, Self.payload, Self.date])
        #expect(Self.code(lifecycle) == "fea454ca298b7da1c68078a5d1bdbfbbe0d65c699e0f91ac7a200a0136783543")
        let listing = Amazon.Signature.Request(
            method: "GET",
            path: .init("/"),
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

    @Test
    func `escaping writes behind the text the caller holds`() {
        var text = "/bucket/"
        Amazon.Signature.escape("a film/1.mp4", slash: .kept, into: &text)
        #expect(text == "/bucket/a%20film/1.mp4")
    }

    @Test
    func `a header's value is signed without outer spaces and with single inner ones`() {
        let request = Amazon.Signature.Request(method: "GET", path: .init("/"), headers: [.init("My-Header", "  a   b  c  "), .init("Empty", "   ")])
        #expect(Amazon.Signature.canonical(request) == "GET\n/\n\nempty:\nmy-header:a b c\n\nempty;my-header\n" + Amazon.Signature.empty)
    }
}

extension `Amazon.Signature Tests` {
    static let token = "6e86291e8372ff2a2260956d9b8aae1d763fbf315fa00fa31553b73ebf194267"
    static let long =
        "AQoDYXdzEPT//////////wEXAMPLEtc764bNrC9SAPBSM22wDOk4x4HIZ8j4FZTwdQWLWsKWHGBuFqwAeMicRXmxfpSPfIeoIYRqTflfKD8YUuwthAx7mSEI/qkPpKPi/"
        + "kMcGdQrmGdeehM4IC1NtBmUpp2wUE8phUZampKsburEDy0KPkyQDYwT7WZ0wq5VSXDvp75YU9HFvlRd8Tx6q6fE8YQcHNVXAkiY9q6d+xo0rKwT38xVqr7ZD0u0iPPkUL64lIZbqBAz+"
        + "scqKmlzm8FDrypNC9Yjc8fPOLn9FX9KSYvKTr4rvx3iSIlTJabIQwj2ICCR/oLxBA=="
    static let vendor = Amazon.Signature.Moment(epoch: .seconds(1_440_938_160))
    static let scope = Amazon.Signature.Scope(moment: vendor, region: "us-east-1", service: "service")

    static func temporary(_ token: String) -> Amazon.Signature.Credential {
        .init(id: "AKIDEXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY", token: token)
    }

    static func request(_ method: String, query: [Amazon.Signature.Pair] = [], dated: Bool = true) -> Amazon.Signature.Request {
        let host = Amazon.Signature.Pair("Host", "example.amazonaws.com")
        return .init(method: method, path: .init("/"), query: query, headers: dated ? [host, .init("X-Amz-Date", "20150830T123600Z")] : [host])
    }

    @Test
    func `Amazon's suite signs a token in a header as Amazon does`() {
        for (method, token, signature) in [
            ("GET", Self.token, "07ec1639c89043aa0e3e2de82b96708f198cceab042d4a97044c66dd9f74e7f8"),
            ("POST", Self.long, "85d96828115b5dc0cfc3bd16ad9e210dd772bbebba041836c64533a82be05ead"),
        ] {
            let authorization = Amazon.Signature.authorization(
                of: Self.request(method),
                at: Self.vendor,
                region: "us-east-1",
                service: "service",
                credential: Self.temporary(token)
            )
            #expect(authorization.hasSuffix("SignedHeaders=host;x-amz-date;x-amz-security-token, Signature=" + signature))
        }
    }

    @Test
    func `Amazon's suite signs a token in a query as Amazon does`() {
        for (method, token, signature) in [
            ("GET", Self.token, "7ff2b50b376cb4d151970630573d6291dc128cc5c2a12ffb237f73cc53f67b6c"),
            ("POST", Self.long, "46c2e3c63c1dbe7d39f8ada16fe7f001c1f56c5791441565323677f96308871c"),
        ] {
            let credential = Self.temporary(token)
            let query = Amazon.Signature.query(lasting: .seconds(3_600), in: Self.scope, credential: credential)
            let request = Self.request(method, query: query, dated: false)
            let code = Amazon.Signature.code(of: request, at: Self.vendor, region: "us-east-1", service: "service", credential: credential)
            #expect(code == signature)
        }
    }

    @Test
    func `a request bears a credential's token once, and none without one`() {
        let request = Self.request("GET")
        #expect(request.bearing(Self.credential) == request)
        let borne = request.bearing(Self.temporary("first")).bearing(Self.temporary("second"))
        #expect(borne.signed == "host;x-amz-date;x-amz-security-token")
        #expect(borne.headers.last?.value == "second")
    }

    @Test
    func `neither a secret nor a token is written into a description`() {
        let credential = Self.temporary("a-token")
        let request = Self.request("GET").bearing(credential)
        let query = Amazon.Signature.query(lasting: .seconds(60), in: Self.scope, credential: credential)
        var written = ""
        print(credential, request, query, to: &written)
        written += String(reflecting: credential) + String(reflecting: request) + String(reflecting: query)
        dump(credential, to: &written)
        dump(request, to: &written)
        dump(query, to: &written)
        #expect(!written.contains("a-token"))
        #expect(!written.contains("wJalrXUtnFEMI"))
        #expect(written.contains("AKIDEXAMPLE") && written.contains("<redacted>"))
    }

    @Test(arguments: [
        ("/example space/", "652487583200325589f1fba4c7e578f72c47cb61beeca81406b39ddec1366741"),
        ("/\u{1234}", "8318018e0b0f223aa2bbf98705b62bb787dc9c0e678f255a891fd03141be5d85"),
        ("/example/..", "eca7ead57bb5aa5c8e28007acd4ff04e1ff9a0ff3b237ec1554a184887ff9282"),
        ("//example//", "87cca117541a147f6df867677d98a7d80dff226d2bfca9e4ffa899665623c7e5"),
    ])
    func `a path as it stands gets the signature of Amazon's suite`(path: String, signature: String) {
        let request = Amazon.Signature.Request(method: "GET", path: .init(path), headers: Self.request("GET").headers)
        let credential = Amazon.Signature.Credential(id: "AKIDEXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY")
        #expect(Amazon.Signature.code(of: request, at: Self.vendor, region: "us-east-1", service: "service", credential: credential) == signature)
    }

    @Test
    func `a header given twice is one line with both values, and is named once`() {
        let request = Amazon.Signature.Request(method: "GET", path: .init("/"), headers: [.init("B", "2"), .init("a", "3"), .init("b", " 1 ")])
        #expect(Amazon.Signature.canonical(request) == "GET\n/\n\na:3\nb:2,1\n\na;b\n" + Amazon.Signature.empty)
        #expect(request.signed == "a;b")
    }

    @Test
    func `only a scope of storage is storage`() {
        #expect(Amazon.Signature.Scope(moment: Self.vendor, region: "us-east-1", service: "s3").isStorage)
        #expect(!Self.scope.isStorage)
    }
}

extension `Amazon.Signature Tests` {
    @Test(arguments: [
        (-1, "19691231T235959Z"), (-86_399, "19691231T000001Z"), (-86_400, "19691231T000000Z"), (-86_401, "19691230T235959Z"),
        (0, "19700101T000000Z"), (86_399, "19700101T235959Z"), (86_400, "19700102T000000Z"),
    ])
    func `a moment before 1970 is counted down from it`(seconds: Int, stamp: String) {
        #expect(Amazon.Signature.Moment(epoch: .seconds(seconds)).stamp == stamp)
    }

    @Test
    func `a moment past what a date can state keeps the nearest date and its time of the day`() {
        #expect(Amazon.Signature.Moment(epoch: Duration(attoseconds: .max)).extended == "9999-12-31T14:08:51Z")
        #expect(Amazon.Signature.Moment(epoch: Duration(attoseconds: .min)).extended == "0000-01-01T09:51:09Z")
    }

    @Test
    func `every hour, minute and second of a day is written in two digits`() {
        func two(_ value: Int) -> String { value < 10 ? "0\(value)" : "\(value)" }
        for second in stride(from: 0, to: 86_400, by: 59) {
            let written = "19700101T" + two(second / 3_600) + two(second / 60 % 60) + two(second % 60) + "Z"
            #expect(Amazon.Signature.Moment(epoch: .seconds(second)).stamp == written)
        }
    }

    @Test
    func `a signed link states any duration in whole seconds`() {
        let query = Amazon.Signature.query(lasting: Duration(attoseconds: .max), in: Self.scope, credential: Self.credential)
        #expect(query.contains(.init("X-Amz-Expires", "170141183460469231731")))
    }

    @Test
    func `parameters of one name are signed in the order of their values`() {
        let request = Amazon.Signature.Request(method: "GET", path: .init("/"), query: [.init("b", "1"), .init("a", "2"), .init("a", "1")], headers: [])
        #expect(Amazon.Signature.canonical(request) == "GET\n/\na=1&a=2&b=1\n\n\n" + Amazon.Signature.empty)
    }
}
