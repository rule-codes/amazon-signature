# amazon-signature

Amazon's Signature Version 4 for Swift.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/amazon-signature", branch: "main")`
- `.product(name: "Amazon Signature", package: "amazon-signature")`
- `.product(name: "Amazon Signature HTTP Client", package: "amazon-signature")`, which needs `traits: ["HTTPClient"]` on the `.package` line

## Products

- `Amazon Signature` (library)
- `Amazon Signature HTTP Client` (library), a client of `rule-codes/http-client` that signs each request for one service and region

```swift
let sts = client
    .signed(by: credential, region: "eu-west-1", service: "sts", now: now)
    .origin(IETF.RFC.`3986`.URI(unchecked: "https://sts.eu-west-1.amazonaws.com"))
```

A path is escaped twice in what is signed, as Amazon asks of every service but S3 and its relatives, whose path is signed as it is sent. A request carries the digest of its body in `x-amz-content-sha256` where it has one, and to S3 always. A body that is streamed is not signed: its request is signed as one without a body.

## Traits

- `HTTPClient`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Amazon_Signature

- `Amazon.Signature` (enum)
- `Amazon.Signature.Credential` (struct)
- `Amazon.Signature.Moment` (struct)
- `Amazon.Signature.Path` (struct)
- `Amazon.Signature.Pair` (struct)
- `Amazon.Signature.Request` (struct)
- `Amazon.Signature.Scope` (struct)
- `Amazon.Signature.Slash` (enum)
