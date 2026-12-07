public import Amazon

extension Amazon {
    /// Signature Version 4: how a request to an Amazon service, or to a service that speaks its protocol, proves
    /// who sends it.
    ///
    /// A request is written in a canonical form, that form is named in a text to sign, and the text is signed
    /// with a key derived from the sender's secret for one day, one region and one service.
    public enum Signature {}
}

extension Amazon.Signature {
    /// The name of the algorithm, as a request states it.
    public static let algorithm = "AWS4-HMAC-SHA256"
}
