#if HTTPClient
    public import Amazon_Signature
    import Byte
    public import HTTP
    public import HTTP_Client
    import IETF_RFC_3986
    import IETF_RFC_9110

    extension HTTP.Client {
        public func signed(
            by credential: Amazon.Signature.Credential,
            region: String,
            service: String,
            now: @escaping @Sendable () -> Int
        ) -> Self {
            prepared(knowing: { request, presence throws(HTTP.Client.Error) in
                guard case .resource(let uri) = request.target, let base = uri.base, let scheme = uri.scheme else { throw .malformed }
                var signed = request
                let named = IETF.RFC.`9110`.Field.Name(unchecked: "x-amz-signing-name")
                let service = request.headers.first { $0.name == named }?.value.description ?? service
                signed.headers.remove(named)
                let moment = Amazon.Signature.Moment(epoch: .seconds(now()))
                let scope = Amazon.Signature.Scope(moment: moment, region: region, service: service)
                let authority = String(base.value.dropFirst(scheme.value.count + 3))
                let (sent, path) = Self.paths(uri.path.segments, in: scope)
                let query: [Amazon.Signature.Pair] = (uri.query?.description ?? "").split(separator: "&").map { pair in
                    let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                    return Amazon.Signature.Pair(Self.decoded(parts[0]), parts.count > 1 ? Self.decoded(parts[1]) : "")
                }
                let content = request.content ?? []
                let payload: String
                if case .streamed = presence, request.content == nil {
                    guard scope.isStorage, scheme.value.lowercased() == "https" else { throw .streamedBody }
                    payload = Amazon.Signature.unsigned
                } else {
                    payload = Amazon.Signature.digest(content.map(\.bitPattern))
                }
                for name in ["Authorization", "x-amz-content-sha256", "x-amz-date", "x-amz-security-token", "Host"] {
                    signed.headers.remove(IETF.RFC.`9110`.Field.Name(unchecked: name))
                }
                if scope.isStorage || !content.isEmpty {
                    signed.headers.append(IETF.RFC.`9110`.Field(name: .init(unchecked: "x-amz-content-sha256"), value: .init(unchecked: payload)))
                }
                signed.headers.append(IETF.RFC.`9110`.Field(name: .init(unchecked: "x-amz-date"), value: .init(unchecked: moment.stamp)))
                if let token = credential.token {
                    signed.headers.append(IETF.RFC.`9110`.Field(name: .init(unchecked: "x-amz-security-token"), value: .init(unchecked: token)))
                }
                let headers = [Amazon.Signature.Pair("Host", authority)] + signed.headers.map { Amazon.Signature.Pair($0.name.description, $0.value.description) }
                let canonical = Amazon.Signature.Request(method: request.method.description, path: path, query: query, headers: headers, payload: payload)
                let authorization = Amazon.Signature.authorization(of: canonical, at: moment, region: region, service: service, credential: credential)
                signed.headers.append(IETF.RFC.`9110`.Field(name: .init(unchecked: "Authorization"), value: .init(unchecked: authorization)))
                let parameters = query.map { Amazon.Signature.escaped($0.name, slash: .escaped) + "=" + Amazon.Signature.escaped($0.value, slash: .escaped) }
                let address = base.value + sent + (parameters.isEmpty ? "" : "?" + parameters.joined(separator: "&"))
                signed.target = .resource(IETF.RFC.`3986`.URI(unchecked: address))
                return signed
            })
        }

        static func paths(_ segments: [String], in scope: Amazon.Signature.Scope) -> (sent: String, signed: Amazon.Signature.Path) {
            let parts = segments.map { Self.decoded(Substring($0)) }
            guard !scope.isStorage else {
                let path = Amazon.Signature.Path("/" + parts.joined(separator: "/"))
                return (Amazon.Signature.escaped(path.text, slash: .kept), path)
            }
            let sent = "/" + parts.map { Amazon.Signature.escaped($0, slash: .escaped) }.joined(separator: "/")
            let single = "/" + sent.split(separator: "/").joined(separator: "/") + (sent.hasSuffix("/") && sent.contains { $0 != "/" } ? "/" : "")
            return (sent, Amazon.Signature.Path(IETF.RFC.`3986`.removeDotSegments(from: IETF.RFC.`3986`.URI(unchecked: single).path).description))
        }

        static func decoded(_ text: Substring) -> String {
            String(decoding: IETF.RFC.`3986`.percentDecode(text.utf8), as: UTF8.self)
        }
    }
#endif
