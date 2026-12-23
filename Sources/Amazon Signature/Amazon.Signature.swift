public import Amazon

extension Amazon {
    public enum Signature {}
}

extension Amazon.Signature {
    public static let algorithm = "AWS4-HMAC-SHA256"

    static let security = "x-amz-security-token"
}
