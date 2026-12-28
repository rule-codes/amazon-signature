import CPU
import IETF_RFC_2104
import ISO_8601_1
import NIST_FIPS_180

extension Amazon.Signature {
    public static let empty = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"

    public static func digest(_ bytes: [UInt8]) -> String {
        NIST.FIPS.`180`.SHA256.digest(bytes.span.bytes).hex
    }

    static func append(hex byte: UInt8, upper: Bool, to text: inout String) {
        text.unicodeScalars.append(digit(byte >> 4, upper: upper))
        text.unicodeScalars.append(digit(byte & 15, upper: upper))
    }

    static func digit(_ value: UInt8, upper: Bool) -> Unicode.Scalar {
        Unicode.Scalar(value < 10 ? 0x30 &+ value : (upper ? 0x37 : 0x57) &+ value)
    }

    public static func escaped(_ text: String, slash: Slash) -> String {
        var result = ""
        result.reserveCapacity(text.utf8.reduce(0) { $0 &+ (keeps($1, slash: slash) ? 1 : 3) })
        escape(text, slash: slash, into: &result)
        return result
    }

    public static func escape(_ text: String, slash: Slash, into result: inout String) {
        for byte in text.utf8 {
            if keeps(byte, slash: slash) {
                result.unicodeScalars.append(Unicode.Scalar(byte))
            } else {
                result.unicodeScalars.append("%")
                append(hex: byte, upper: true, to: &result)
            }
        }
    }

    static func keeps(_ byte: UInt8, slash: Slash) -> Bool {
        switch byte {
        case 0x41...0x5A, 0x61...0x7A, 0x30...0x39, 0x2D, 0x5F, 0x2E, 0x7E: true
        case 0x2F: slash == .kept
        default: false
        }
    }

    static func append(collapsing value: String, to text: inout String) {
        var written = false
        var spaced = false
        for character in value {
            if character == " " {
                spaced = written
            } else {
                if spaced { text += " " }
                text.append(character)
                written = true
                spaced = false
            }
        }
    }

    static func joined(_ parts: [String], separator: String = "") -> String {
        var result = ""
        result.reserveCapacity(parts.reduce(0) { $0 &+ $1.utf8.count &+ separator.utf8.count })
        for (index, part) in parts.enumerated() {
            if index > 0 { result += separator }
            result += part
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
            request.method.utf8.count &+ request.path.text.utf8.count &* 3 &+ request.payload.utf8.count
                &+ query.reduce(0) { $0 &+ $1.name.utf8.count &+ $1.value.utf8.count &+ 2 }
                &+ headers.reduce(0) { $0 &+ $1.name.utf8.count &* 2 &+ $1.value.utf8.count &+ 3 } &+ 8
        )
        result += request.method
        result += "\n"
        escape(request.path.text, slash: .kept, into: &result)
        result += "\n"
        for (index, pair) in query.enumerated() {
            if index > 0 { result += "&" }
            result += pair.name
            result += "="
            result += pair.value
        }
        result += "\n"
        var last: String?
        for header in headers {
            if header.name == last {
                result += ","
            } else {
                if last != nil { result += "\n" }
                result += header.name
                result += ":"
            }
            append(collapsing: header.value, to: &result)
            last = header.name
        }
        if !headers.isEmpty { result += "\n" }
        result += "\n"
        last = nil
        for header in headers where header.name != last {
            if last != nil { result += ";" }
            result += header.name
            last = header.name
        }
        result += "\n"
        result += request.payload
        return result
    }

    public static func text(for canonical: String, at moment: Moment, in scope: Scope) -> String {
        joined([algorithm, moment.stamp, scope.description, NIST.FIPS.`180`.SHA256.digest(canonical.utf8Span.span.bytes).hex], separator: "\n")
    }

    public static func key(of credential: Credential, for scope: Scope) -> [UInt8] {
        var key: [UInt8] = []
        key.reserveCapacity(4 + credential.secret.utf8.count)
        key.append(contentsOf: "AWS4".utf8)
        key.append(contentsOf: credential.secret.utf8)
        var message: [UInt8] = []
        message.reserveCapacity(64)
        for part in [scope.moment.date.basic, scope.region, scope.service, "aws4_request"] {
            message.removeAll(keepingCapacity: true)
            message.append(contentsOf: part.utf8)
            key = derived(from: key, for: message)
        }
        return key
    }

    @inline(never)
    private static func derived(from key: [UInt8], for message: [UInt8]) -> [UInt8] {
        CPU.Secret.mark(key.span.bytes)
        return IETF.RFC.`2104`.HMAC(.sha256).code(for: message, key: key)
    }

    public static func code(of text: String, key: [UInt8]) -> String {
        CPU.Secret.mark(key.span.bytes)
        let code: [UInt8] = IETF.RFC.`2104`.HMAC(.sha256).code(for: Array(text.utf8), key: key)
        CPU.Secret.release(code.span.bytes)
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
        return joined([algorithm, " Credential=", credential.id, "/", scope.description, ", SignedHeaders=", request.signed, ", Signature=", signature])
    }

    public static func query(lasting duration: Duration, in scope: Scope, credential: Credential) -> [Pair] {
        var pairs: [Pair] = []
        pairs.reserveCapacity(6)
        pairs.append(Pair("X-Amz-Algorithm", algorithm))
        pairs.append(Pair("X-Amz-Credential", credential.id + "/" + scope.description))
        pairs.append(Pair("X-Amz-Date", scope.moment.stamp))
        pairs.append(Pair("X-Amz-Expires", String(duration.attoseconds / 1_000_000_000_000_000_000)))
        if let token = credential.token { pairs.append(Pair("X-Amz-Security-Token", token)) }
        pairs.append(Pair("X-Amz-SignedHeaders", "host"))
        return pairs
    }
}
