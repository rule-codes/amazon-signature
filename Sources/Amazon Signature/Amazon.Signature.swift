public import Amazon

extension Amazon {
    public enum Signature {}
}

extension Amazon.Signature {
    public static let algorithm = "AWS4-HMAC-SHA256"

    public static let unsigned = "UNSIGNED-PAYLOAD"

    static let security = "x-amz-security-token"
}
