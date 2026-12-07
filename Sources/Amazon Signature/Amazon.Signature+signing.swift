import Byte
import FIPS_180_4
import FIPS_180_4_Digest
import IETF_RFC_2104

extension Amazon.Signature {
    /// The SHA-256 of no bytes, in hexadecimal: the payload of a request without a body.
    public static let empty = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"

    /// The SHA-256 of `bytes`, in hexadecimal.
    public static func digest(_ bytes: [UInt8]) -> String {
        NIST.FIPS.`180`.`4`.SHA256.digest(bytes.map { Byte($0) }).hex
    }

    /// The two hexadecimal digits of `byte`, uppercase when `upper`.
    static func hex(_ byte: UInt8, upper: Bool) -> String {
        let digits: [Character] = Array(upper ? "0123456789ABCDEF" : "0123456789abcdef")
        let high: Character = digits[Int(byte >> 4)]
        let low: Character = digits[Int(byte & 15)]
        return String([high, low])
    }

    /// `text` with every byte escaped but letters, digits, `-`, `_`, `.` and `~`; a `/` stays when `slash`.
    public static func escaped(_ text: String, slash: Bool) -> String {
        var result = ""
        for byte in text.utf8 {
            switch byte {
            case 0x41...0x5A, 0x61...0x7A, 0x30...0x39, 0x2D, 0x5F, 0x2E, 0x7E:
                result.unicodeScalars.append(Unicode.Scalar(byte))
            case 0x2F where slash:
                result += "/"
            default:
                result += "%"
                result += hex(byte, upper: true)
            }
        }
        return result
    }

    /// The canonical form of `request`: what both sides hash, so that they sign the same text.
    public static func canonical(_ request: Request) -> String {
        var query: [Pair] = request.query.map { Pair(escaped($0.name, slash: false), escaped($0.value, slash: false)) }
        query.sort { $0.name == $1.name ? $0.value < $1.value : $0.name < $1.name }
        let parameters: [String] = query.map { $0.name + "=" + $0.value }
        var headers: [Pair] = request.headers.map { header in
            let words: [Substring] = header.value.split(separator: " ", omittingEmptySubsequences: true)
            return Pair(header.name.lowercased(), words.joined(separator: " "))
        }
        headers.sort { $0.name < $1.name }
        let lines: [String] = headers.map { $0.name + ":" + $0.value + "\n" }
        let parts: [String] = [
            request.method, escaped(request.path, slash: true), parameters.joined(separator: "&"), lines.joined(), request.signed, request.payload,
        ]
        return parts.joined(separator: "\n")
    }

    /// The text to sign for a request with the canonical form `canonical`.
    public static func text(for canonical: String, at moment: Moment, in scope: Scope) -> String {
        [algorithm, moment.stamp, scope.path, digest(Array(canonical.utf8))].joined(separator: "\n")
    }

    /// The signing key of `credential` for `scope`.
    public static func key(of credential: Credential, for scope: Scope) -> [UInt8] {
        let code = IETF.RFC.`2104`.HMAC(.sha256)
        var key = Array(("AWS4" + credential.secret).utf8)
        for part in [scope.date, scope.region, scope.service, "aws4_request"] {
            key = code.code(for: Array(part.utf8), key: key)
        }
        return key
    }

    /// The signature of `text` under `key`, in hexadecimal.
    public static func code(of text: String, key: [UInt8]) -> String {
        let code: [UInt8] = IETF.RFC.`2104`.HMAC(.sha256).code(for: Array(text.utf8), key: key)
        var result = ""
        for byte in code { result += hex(byte, upper: false) }
        return result
    }

    /// The signature of `request`, signed at `moment` for `region` and `service`, in hexadecimal.
    public static func code(of request: Request, at moment: Moment, region: String, service: String, credential: Credential) -> String {
        let scope = Scope(date: moment.date, region: region, service: service)
        return code(of: text(for: canonical(request), at: moment, in: scope), key: key(of: credential, for: scope))
    }

    /// The `Authorization` header of `request`, signed at `moment` for `region` and `service`.
    public static func authorization(of request: Request, at moment: Moment, region: String, service: String, credential: Credential) -> String {
        let scope = Scope(date: moment.date, region: region, service: service)
        let signature = code(of: request, at: moment, region: region, service: service, credential: credential)
        return "\(algorithm) Credential=\(credential.id)/\(scope.path), SignedHeaders=\(request.signed), Signature=\(signature)"
    }
}
