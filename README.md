# amazon-signature

Use this package to sign a request the way Amazon's services, and the services that speak their protocol, expect it: Signature Version 4. It holds the canonical form of a request, the text to sign, the signing key and the signature; it sends nothing.

## Laws

- A request's canonical form sorts its query and its signed headers, escapes every byte of the path and query but letters, digits, `-`, `_`, `.` and `~`, and keeps the slashes of the path.
- A signing key is derived from the secret for one day, one region and one service; a signature is the HMAC-SHA256 of a text under that key, in lowercase hexadecimal.
- The moment a request is signed is given in seconds since 1970 and written in UTC.
- Amazon's published examples for S3 get Amazon's published signatures.
