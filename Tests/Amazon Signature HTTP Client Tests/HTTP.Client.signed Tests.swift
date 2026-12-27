#if HTTPClient
    import Amazon_Signature
    import Amazon_Signature_HTTP_Client
    import Byte
    import HTTP
    import HTTP_Client
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Testing

    @Suite
    struct `HTTP.Client.signed Tests` {
        typealias Request = IETF.RFC.`9110`.Message.Request<[Byte]>

        actor Wire {
            var sent: [Request] = []
            func record(_ request: Request) { sent.append(request) }
        }

        static func field(_ name: String, _ value: String) -> IETF.RFC.`9110`.Field {
            .init(name: .init(unchecked: name), value: .init(unchecked: value))
        }

        static func sent(
            _ address: String,
            by method: IETF.RFC.`9110`.Method = .get,
            headers: [(String, String)] = [],
            body: String? = nil,
            token: String? = nil,
            service: String = "service",
            at epoch: Int = 1_440_938_160
        ) async throws -> Request {
            let wire = Wire()
            let transport = HTTP.Client { request throws(HTTP.Client.Error) in
                await wire.record(request)
                return IETF.RFC.`9110`.Message.Response(status: .init(200))
            }
            let client = transport.signed(
                by: .init(id: "AKIDEXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY", token: token),
                region: "us-east-1",
                service: service,
                now: { epoch }
            )
            var request = Request(method: method, target: .resource(IETF.RFC.`3986`.URI(unchecked: address)))
            for (name, value) in headers { request.headers.append(field(name, value)) }
            if let body { request.content = body.utf8.map { Byte($0) } }
            _ = try await client.send(request)
            return try #require(await wire.sent.first)
        }

        static func value(_ name: String, of request: Request) -> String? {
            request.headers[.init(unchecked: name)].first?.text
        }

        static func signature(_ request: Request) -> String? {
            value("Authorization", of: request)?.split(separator: "Signature=").last.map(String.init)
        }

        static let unreserved = "-._~0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

        @Test
        func `a request that names its signing name is signed for it, and the name is not sent`() async throws {
            let address = "https://123.s3-object-lambda.us-east-1.amazonaws.com/WriteGetObjectResponse"
            let named = try await Self.sent(address, by: .post, headers: [("x-amz-signing-name", "s3-object-lambda")], body: "a", service: "s3")
            let made = try await Self.sent(address, by: .post, body: "a", service: "s3-object-lambda")
            #expect(Self.value("x-amz-signing-name", of: named) == nil)
            #expect(Self.signature(named) != nil && Self.signature(named) == Self.signature(made))
            #expect(Self.value("Authorization", of: named)?.contains("/us-east-1/s3-object-lambda/aws4_request") == true)
        }

        @Test(
            arguments: [
                ("", "5fa00fa31553b73ebf1942676e86291e8372ff2a2260956d9b8aae1d763fbf31"),
                ("/", "5fa00fa31553b73ebf1942676e86291e8372ff2a2260956d9b8aae1d763fbf31"),
                ("/example/..", "5fa00fa31553b73ebf1942676e86291e8372ff2a2260956d9b8aae1d763fbf31"),
                ("/example1/example2/../..", "5fa00fa31553b73ebf1942676e86291e8372ff2a2260956d9b8aae1d763fbf31"),
                ("/./", "5fa00fa31553b73ebf1942676e86291e8372ff2a2260956d9b8aae1d763fbf31"),
                ("//", "5fa00fa31553b73ebf1942676e86291e8372ff2a2260956d9b8aae1d763fbf31"),
                ("/./example", "ef75d96142cf21edca26f06005da7988e4f8dc83a165a80865db7089db637ec5"),
                ("//example//", "9a624bd73a37c9a373b5312afbebe7a714a789de108f0bdfe846570885f57e84"),
                ("/" + unreserved, "07ef7494c76fa4850883e2b006601f940f8a34d404d0cfa977f52a65bbf5f24f"),
                ("/?Param1=value1", "a67d582fa61cc504c4bae71f336f98b97f1ea3c7a6bfe1b6e45aec72011b9aeb"),
                ("/?Param2=value2&Param1=value1", "b97d918cfa904a5beff61c982a1b6f458b799221646efd99d3219ec94cdf2500"),
                ("/?Param-3=Value3&Param=Value2&%E1%88%B4=Value1", "371d3713e185cc334048618a97f809c9ffe339c62934c032af5a0e595648fcac"),
                ("/?%E1%88%B4=bar", "2cdec8eed098649ff3a119c94853b13c643bcf08f8b0a1d91e12c9027818dd04"),
                ("/?\(unreserved)=\(unreserved)", "9c3e54bfcdf0b19771a7f523ee5669cdf59bc7cc0884027167c21bb143a40197"),
            ]
        )
        func `an address of Amazon's suite gets Amazon's signature`(address: String, signature: String) async throws {
            let request = try await Self.sent("https://example.amazonaws.com" + address)
            #expect(Self.signature(request) == signature)
            #expect(Self.value("x-amz-content-sha256", of: request) == nil)
        }

        @Test(
            arguments: [
                ([("My-Header1", "value2"), ("My-Header1", "value2"), ("My-Header1", "value1")], "c9d5ea9f3f72853aea855b47ea873832890dbdd183b4468f858259531a5138ea"),
                (
                    [("My-Header1", "value4"), ("My-Header1", "value1"), ("My-Header1", "value3"), ("My-Header1", "value2")],
                    "08c7e5a9acfcfeb3ab6b2185e75ce8b1deb5e634ec47601a50643f830c755c01"
                ),
            ]
        )
        func `a header sent more than once is signed as one`(headers: [(String, String)], signature: String) async throws {
            let request = try await Self.sent("https://example.amazonaws.com/", headers: headers)
            #expect(Self.signature(request) == signature)
        }

        @Test
        func `a form of Amazon's suite is signed over the digest of its bytes`() async throws {
            let request = try await Self.sent(
                "https://example.amazonaws.com/",
                by: .post,
                headers: [("Content-Type", "application/x-www-form-urlencoded"), ("Content-Length", "13")],
                body: "Param1=value1"
            )
            #expect(Self.value("x-amz-content-sha256", of: request) == "9095672bbd1f56dfc5b65f3e153adc8731a4a654192329106275f4c7b24d0b6e")
            #expect(Self.signature(request) == "d3875051da38690788ef43de4db0d8f280229d82040bfac253562e56c3f20e0b")
        }

        @Test
        func `a temporary credential's token is sent and signed`() async throws {
            let token = "6e86291e8372ff2a2260956d9b8aae1d763fbf315fa00fa31553b73ebf194267"
            let request = try await Self.sent("https://example.amazonaws.com/", token: token)
            #expect(Self.value("x-amz-security-token", of: request) == token)
            #expect(Self.signature(request) == "07ec1639c89043aa0e3e2de82b96708f198cceab042d4a97044c66dd9f74e7f8")
        }

        @Test
        func `a request that was signed before is signed anew, and each header of the signature is sent once`() async throws {
            let address = "https://store.example/films/a.mp4"
            let names = ["Authorization", "x-amz-content-sha256", "x-amz-date", "x-amz-security-token", "Host"]
            let made = try await Self.sent(address, token: "new", service: "s3")
            let again = try await Self.sent(address, headers: names.map { ($0, "old") }, token: "new", service: "s3")
            #expect(again == made)
            #expect(names.map { again.headers[.init(unchecked: $0)].count } == [1, 1, 1, 1, 0])
        }

        @Test
        func `a parameter without a value is sent and signed with an empty one, and one is cut at its first equals sign`() async throws {
            let request = try await Self.sent("https://store.example/?lifecycle&a=b=c", service: "s3")
            #expect(request.target.reference == "https://store.example/?lifecycle=&a=b%3Dc")
            #expect(Self.signature(request) == Self.signature(try await Self.sent("https://store.example/?a=b%3Dc&lifecycle=", service: "s3")))
        }

        @Test
        func `a path is escaped twice for every service but storage, and a slash within a part stays escaped`() async throws {
            let address = "https://example.amazonaws.com/model/arn%3Aaws%3Abedrock%3Aus-east-1%3A1%3Ainference-profile%2Fus.a-v2%3A1/converse"
            let request = try await Self.sent(address)
            #expect(request.target.reference == address)
            #expect(Self.signature(request) == "f47cc24c8722e219978bcd6398b6e0474051cbf1599050bb00ac762e8ee700b4")
        }

        @Test
        func `a path of storage is signed as it is sent, dots and empty parts with it`() async throws {
            let request = try await Self.sent("https://store.example/a//b%20c$", service: "s3")
            #expect(request.target.reference == "https://store.example/a//b%20c%24")
            #expect(Self.value("x-amz-content-sha256", of: request) == Amazon.Signature.empty)
            #expect(try await Self.sent("https://store.example", service: "s3").target.reference == "https://store.example/")
        }

        @Test
        func `a request that names no host is refused`() async throws {
            let client = HTTP.Client { _ throws(HTTP.Client.Error) in throw .unreachable }
                .signed(by: .init(id: "a", secret: "b"), region: "us-east-1", service: "sts", now: { 0 })
            await #expect(throws: HTTP.Client.Error.malformed) { try await client.send(.init(method: .get, target: .origin(path: IETF.RFC.`3986`.URI(unchecked: "/").path, query: nil))) }
        }

        actor Uploads {
            var sent: [IETF.RFC.`9110`.Message.Request<HTTP.Client.Body>] = []
            func record(_ request: IETF.RFC.`9110`.Message.Request<HTTP.Client.Body>) { sent.append(request) }
        }

        static func uploading(
            _ address: String,
            service: String,
            body: HTTP.Client.Body?
        ) async throws(HTTP.Client.Error) -> (
            sent: Uploads, wire: Wire
        ) {
            let uploads = Uploads()
            let wire = Wire()
            let transport = HTTP.Client(
                send: { request throws(HTTP.Client.Error) in
                    await wire.record(request)
                    return IETF.RFC.`9110`.Message.Response(status: .init(200))
                },
                streaming: HTTP.Client.Streaming(
                    send: { request throws(HTTP.Client.Error) in
                        await wire.record(request)
                        return IETF.RFC.`9110`.Message.Response(status: .init(200))
                    },
                    upload: { request throws(HTTP.Client.Error) in
                        await uploads.record(request)
                        return IETF.RFC.`9110`.Message.Response(status: .init(200))
                    }
                )
            )
            let client = transport.signed(
                by: .init(id: "AKIDEXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY"),
                region: "us-east-1",
                service: service,
                now: { 1_440_938_160 }
            )
            let request = IETF.RFC.`9110`.Message.Request<HTTP.Client.Body>(
                method: .put,
                target: .resource(IETF.RFC.`3986`.URI(unchecked: address)),
                headers: [field("Content-Type", "video/mp4")],
                content: body
            )
            _ = try await client.stream(uploading: request)
            return (uploads, wire)
        }

        @Test(arguments: [HTTP.Client.Body(chunks: [[Byte(bitPattern: 1)]]), HTTP.Client.Body { HTTP.Client.Reader { nil } }])
        func `a streamed upload to storage is signed as an unsigned payload, as botocore signs it`(body: HTTP.Client.Body) async throws {
            let (uploads, _) = try await Self.uploading("https://store.example/films/a.mp4", service: "s3", body: body)
            let request = try #require(await uploads.sent.first)
            #expect(request.headers[.init(unchecked: "x-amz-content-sha256")].first?.text == "UNSIGNED-PAYLOAD")
            #expect(request.headers[.init(unchecked: "x-amz-date")].first?.text == "20150830T123600Z")
            #expect(
                request.headers[.init(unchecked: "Authorization")].first?.text
                    == "AWS4-HMAC-SHA256 Credential=AKIDEXAMPLE/20150830/us-east-1/s3/aws4_request, "
                    + "SignedHeaders=content-type;host;x-amz-content-sha256;x-amz-date, "
                    + "Signature=23626dad7977166facca8b39f93b8c083518a53dd872637ff6d1be7163435741"
            )
            #expect(request.content != nil)
        }

        @Test
        func `an upload without a body is signed as an empty one`() async throws {
            let (uploads, _) = try await Self.uploading("https://store.example/films/a.mp4", service: "s3", body: nil)
            let request = try #require(await uploads.sent.first)
            #expect(request.headers[.init(unchecked: "x-amz-content-sha256")].first?.text == Amazon.Signature.empty)
        }

        @Test
        func `a body in memory is signed over its digest`() async throws {
            let request = try await Self.sent("https://store.example/films/a.mp4", by: .put, body: "Param1=value1", service: "s3")
            #expect(Self.value("x-amz-content-sha256", of: request) == "9095672bbd1f56dfc5b65f3e153adc8731a4a654192329106275f4c7b24d0b6e")
        }

        @Test(
            arguments: [
                ("https://example.amazonaws.com/", "sts"),
                ("https://example.amazonaws.com/", "bedrock"),
                ("http://store.example/films/a.mp4", "s3"),
            ]
        )
        func `a streamed body whose hash is wanted is refused, and nothing is sent`(address: String, service: String) async throws {
            let uploads = Uploads()
            let wire = Wire()
            let client = HTTP.Client(
                send: { request throws(HTTP.Client.Error) in
                    await wire.record(request)
                    return IETF.RFC.`9110`.Message.Response(status: .init(200))
                },
                streaming: HTTP.Client.Streaming(
                    send: { request throws(HTTP.Client.Error) in
                        await wire.record(request)
                        return IETF.RFC.`9110`.Message.Response(status: .init(200))
                    },
                    upload: { request throws(HTTP.Client.Error) in
                        await uploads.record(request)
                        return IETF.RFC.`9110`.Message.Response(status: .init(200))
                    }
                )
            )
            .signed(by: .init(id: "a", secret: "b"), region: "us-east-1", service: service, now: { 0 })
            let request = IETF.RFC.`9110`.Message.Request<HTTP.Client.Body>(
                method: .put,
                target: .resource(IETF.RFC.`3986`.URI(unchecked: address)),
                content: HTTP.Client.Body(chunks: [[Byte(bitPattern: 1)]])
            )
            await #expect(throws: HTTP.Client.Error.streamedBody) { _ = try await client.stream(uploading: request) }
            #expect(await uploads.sent.isEmpty)
            #expect(await wire.sent.isEmpty)
        }
    }
#endif
