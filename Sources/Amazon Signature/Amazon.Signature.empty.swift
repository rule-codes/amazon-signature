import Byte
import IETF_RFC_2104
import ISO_8601
import NIST_FIPS_180

extension Amazon.Signature {
    public static let empty = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"

    public static func digest(_ bytes: [UInt8]) -> String {
        NIST.FIPS.`180`.SHA256.digest(bytes.map { Byte($0) }).hex
    }

    static func append(hex byte: UInt8, upper: Bool, to text: inout String) {
        text.unicodeScalars.append(digit(byte >> 4, upper: upper))
        text.unicodeScalars.append(digit(byte & 15, upper: upper))
    }

    static func digit(_ value: UInt8, upper: Bool) -> Unicode.Scalar {
        Unicode.Scalar(value < 10 ? 0x30 + value : (upper ? 0x37 : 0x57) + value)
    }

    public static func escaped(_ text: String, slash: Slash) -> String {
        var result = ""
        for byte in text.utf8 {
            switch byte {
            case 0x41...0x5A, 0x61...0x7A, 0x30...0x39, 0x2D, 0x5F, 0x2E, 0x7E:
                result.unicodeScalars.append(Unicode.Scalar(byte))

            case 0x2F where slash == .kept:
                result += "/"

            default:
                result.unicodeScalars.append("%")
                append(hex: byte, upper: true, to: &result)
            }
        }
        return result
    }

    public static func canonical(_ request: Request) -> String {
        var query: [Pair] = request.query.map { Pair(escaped($0.name, slash: .escaped), escaped($0.value, slash: .escaped)) }
        query.sort { $0.name == $1.name ? $0.value < $1.value : $0.name < $1.name }
        var headers: [Pair] = request.headers.map { header in
            Pair(header.name.lowercased(), header.value)
        }
        headers.sort { $0.name < $1.name }
        var result = ""
        result.reserveCapacity(
            request.method.utf8.count + request.path.text.utf8.count * 3 + request.payload.utf8.count
                + query.reduce(0) { $0 + $1.name.utf8.count + $1.value.utf8.count + 2 }
                + headers.reduce(0) { $0 + $1.name.utf8.count * 2 + $1.value.utf8.count + 3 } + 8
        )
        result += request.method
        result += "\n"
        result += escaped(request.path.text, slash: .kept)
        result += "\n"
        for (index, pair) in query.enumerated() {
            if index > 0 { result += "&" }
            result += pair.name
            result += "="
            result += pair.value
        }
        result += "\n"
        for header in headers {
            result += header.name
            result += ":"
            var first = true
            for word in header.value.split(separator: " ", omittingEmptySubsequences: true) {
                if !first { result += " " }
                result += word
                first = false
            }
            result += "\n"
        }
        result += "\n"
        for (index, header) in headers.enumerated() {
            if index > 0 { result += ";" }
            result += header.name
        }
        result += "\n"
        result += request.payload
        return result
    }

    public static func text(for canonical: String, at moment: Moment, in scope: Scope) -> String {
        [algorithm, moment.stamp, scope.description, digest(Array(canonical.utf8))].joined(separator: "\n")
    }

    public static func key(of credential: Credential, for scope: Scope) -> [UInt8] {
        let code = IETF.RFC.`2104`.HMAC(.sha256)
        var key = Array(("AWS4" + credential.secret).utf8)
        for part in [scope.moment.date.basic, scope.region, scope.service, "aws4_request"] {
            key = code.code(for: Array(part.utf8), key: key)
        }
        return key
    }

    public static func code(of text: String, key: [UInt8]) -> String {
        let code: [UInt8] = IETF.RFC.`2104`.HMAC(.sha256).code(for: Array(text.utf8), key: key)
        var result = ""
        result.reserveCapacity(code.count * 2)
        for byte in code { append(hex: byte, upper: false, to: &result) }
        return result
    }

    public static func code(of request: Request, at moment: Moment, region: String, service: String, credential: Credential) -> String {
        let scope = Scope(moment: moment, region: region, service: service)
        return code(of: text(for: canonical(request), at: moment, in: scope), key: key(of: credential, for: scope))
    }

    public static func authorization(of request: Request, at moment: Moment, region: String, service: String, credential: Credential) -> String {
        let scope = Scope(moment: moment, region: region, service: service)
        let request = request.bearing(credential)
        let signature = code(of: request, at: moment, region: region, service: service, credential: credential)
        return "\(algorithm) Credential=\(credential.id)/\(scope.description), SignedHeaders=\(request.signed), Signature=\(signature)"
    }

    public static func query(lasting duration: Duration, in scope: Scope, credential: Credential) -> [Pair] {
        var pairs: [Pair] = []
        pairs.reserveCapacity(6)
        pairs.append(Pair("X-Amz-Algorithm", algorithm))
        pairs.append(Pair("X-Amz-Credential", credential.id + "/" + scope.description))
        pairs.append(Pair("X-Amz-Date", scope.moment.stamp))
        pairs.append(Pair("X-Amz-Expires", String(duration.components.seconds)))
        if let token = credential.token { pairs.append(Pair("X-Amz-Security-Token", token)) }
        pairs.append(Pair("X-Amz-SignedHeaders", "host"))
        return pairs
    }
}
