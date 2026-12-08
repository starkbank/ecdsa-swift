## A lightweight and fast pure Swift ECDSA

### Overview

This is a pure Swift implementation of the Elliptic Curve Digital Signature Algorithm. It is compatible with Swift 5.3 and later. It is also compatible with OpenSSL. It uses elegant math such as Jacobian Coordinates to speed up the ECDSA on pure Swift.

### Security

starkbank-ecdsa includes the following security features:

- **Hedged RFC 6979 nonces**: RFC 6979 nonce derivation with fresh random input (§3.6), so a weak random generator cannot cause the nonce reuse that leaks private keys, and the same message signed twice gives different signatures
- **Low-S signature normalization**: sign emits low-S; verify accepts both
- **Public key on-curve validation**: Blocks invalid-curve attacks during verification
- **Fixed-length Montgomery ladder for secret scalars**: nonces and private keys are padded to the same bit length before multiplication, so every signature and key derivation runs the same number of ladder steps, each with one add and one double (mitigates timing leaks such as Minerva, CVE-2019-15809). BigInt arithmetic and the nonce inversion are not constant-time, so this removes the scalar-length leak, not every timing difference
- **Hash truncation**: Correctly handles hash functions larger than the curve order (e.g. SHA-512 with secp256k1)

### Curves

We currently support the following curves, each with its default hash (used when `hashfunc` is omitted):

| Curve                       | Default hash |
| --------------------------- |:------------:|
| `secp256k1` (default)       | SHA-256      |
| `prime256v1` (P-256)        | SHA-256      |
| `secp384r1` (P-384)         | SHA-384      |

An explicit `hashfunc` (`Sha256()`, `Sha384()` or `Sha512()`) always wins. You can add more curves to the project. Just use the `curveAdd()` function.

### Speed

We ran a test on Swift 6.3 on a MAC Pro (release build). The library was run 100 times and the averages displayed below were obtained:

| Library            | sign          | verify  |
| ------------------ |:-------------:| -------:|
| starkbank-ecdsa    |     6.5ms     |  3.3ms  |

Performance is driven by Jacobian coordinates, a mixed affine+Jacobian addition fast path, curve-specific shortcuts in point doubling (A=0 for secp256k1, A=-3 for prime256v1 and secp384r1), the secp256k1 GLV endomorphism to split 256-bit scalars into two ~128-bit halves for a 4-scalar simultaneous multi-exponentiation during verification, Shamir's trick with Joint Sparse Form as the fallback path for curves without an efficient endomorphism, and the extended Euclidean algorithm for modular inversion.

### Sample Code

How to sign a json message for [Stark Bank]:

```swift
import starkbank_ecdsa

// Generate privateKey from PEM string
let privateKey = try PrivateKey.fromPem("""
    -----BEGIN EC PARAMETERS-----
    BgUrgQQACg==
    -----END EC PARAMETERS-----
    -----BEGIN EC PRIVATE KEY-----
    MHQCAQEEIODvZuS34wFbt0X53+P5EnSj6tMjfVK01dD1dgDH02RzoAcGBSuBBAAK
    oUQDQgAE/nvHu/SQQaos9TUljQsUuKI15Zr5SabPrbwtbfT/408rkVVzq8vAisbB
    RmpeRREXj5aog/Mq8RrdYy75W9q/Ig==
    -----END EC PRIVATE KEY-----
""")

// Create message
let message = "My test message"

let signature = Ecdsa.sign(message: message, privateKey: privateKey)

// Generate Signature in base64. This result can be sent to Stark Bank in the request header as the Digital-Signature parameter.
print(signature.toBase64())

// To double check if the message matches the signature, do this:
let publicKey = privateKey.publicKey()

print(Ecdsa.verify(message: message, signature: signature, publicKey: publicKey))
```

Simple use:

```swift
import starkbank_ecdsa

// Generate new Keys
let privateKey = PrivateKey()
let publicKey = privateKey.publicKey()

let message = "My test message"

// Generate Signature
let signature = Ecdsa.sign(message: message, privateKey: privateKey)

// To verify if the signature is valid
print(Ecdsa.verify(message: message, signature: signature, publicKey: publicKey))
```

How to add more curves:

```swift
import starkbank_ecdsa
import BigInt

let newCurve = CurveFp(
    name: "frp256v1",
    A: BigInt("f1fd178c0b3ad58f10126de8ce42435b3961adbcabc8ca6de8fcf353d86e9c00", radix: 16)!,
    B: BigInt("ee353fca5428a9300d4aba754a44c00fdfec0c9ae4b1a1803075ed967b7bb73f", radix: 16)!,
    P: BigInt("f1fd178c0b3ad58f10126de8ce42435b3961adbcabc8ca6de8fcf353d86e9c03", radix: 16)!,
    N: BigInt("f1fd178c0b3ad58f10126de8ce42435b53dc67e140d2bf941ffdd459c6d655e1", radix: 16)!,
    Gx: BigInt("b6b3d4c356c139eb31183d4749d423958c27d2dcaf98b70164c97a2dd98f5cff", radix: 16)!,
    Gy: BigInt("6142e0f7c8b204911f9271f0f3ecef8c2701c307e8e4c9e183115a1554062cfb", radix: 16)!,
    oid: [1, 2, 250, 1, 223, 101, 256, 1]
)

curveAdd(newCurve)
```

How to generate compressed public key:

```swift
import starkbank_ecdsa

let privateKey = PrivateKey()
let publicKey = privateKey.publicKey()
let compressedPublicKey = publicKey.toCompressed()

print(compressedPublicKey)
```

How to recover a compressed public key:

```swift
import starkbank_ecdsa

let compressedPublicKey = "0252972572d465d016d4c501887b8df303eee3ed602c056b1eb09260dfa0da0ab2"
let publicKey = try PublicKey.fromCompressed(compressedPublicKey)

print(publicKey.toPem())
```

### OpenSSL

This library is compatible with OpenSSL, so you can use it to generate keys:

```
openssl ecparam -name secp256k1 -genkey -out privateKey.pem
openssl ec -in privateKey.pem -pubout -out publicKey.pem
```

Create a message.txt file and sign it:

```
openssl dgst -sha256 -sign privateKey.pem -out signatureDer.txt message.txt
```

To verify, do this:

```swift
import starkbank_ecdsa

let publicKeyPem = try String(contentsOfFile: "publicKey.pem", encoding: .utf8)
let signatureDerData = try Data(contentsOf: URL(fileURLWithPath: "signatureDer.txt"))
let message = try String(contentsOfFile: "message.txt", encoding: .utf8)

let publicKey = try PublicKey.fromPem(publicKeyPem)
let signature = try Signature.fromDer(signatureDerData)

print(Ecdsa.verify(message: message, signature: signature, publicKey: publicKey))
```

You can also verify it on terminal:

```
openssl dgst -sha256 -verify publicKey.pem -signature signatureDer.txt message.txt
```

NOTE: If you want to create a Digital Signature to use with [Stark Bank], you need to convert the binary signature to base64.

```
openssl base64 -in signatureDer.txt -out signatureBase64.txt
```

You can do the same with this library:

```swift
import starkbank_ecdsa

let signatureDerData = try Data(contentsOf: URL(fileURLWithPath: "signatureDer.txt"))
let signature = try Signature.fromDer(signatureDerData)

print(signature.toBase64())
```

### Migrating from 2.x to 3.0.0

3.0.0 breaks source compatibility in three places:

- `Hash` now works with `Data`: `digest(_:)` takes and returns `Data` instead of `NSData`, and a conformance must also expose `digestLength` (the digest size in bytes) and `hmac(key:message:)` (HMAC built on the same hash, used for RFC 6979 nonces). Code that read the returned `NSData` can use the `Data` directly; a custom conformance changes like this:

```swift
// 2.x
class MyHash: Hash {
    func digest(_ string: String) -> NSData { ... }
    func digest(_ data: NSData) -> NSData { ... }
}

// 3.0.0
class MyHash: Hash {
    var digestLength: Int { return 32 }
    func digest(_ string: String) -> Data { ... }
    func digest(_ data: Data) -> Data { ... }
    func hmac(key: Data, message: Data) -> Data { ... }
}
```

- `getCurveByOid(_:)` is now `getByOid(_:)`. It registers the built-in curves on first use, so it works before any key is parsed.
- `toPem()` output now starts and ends with a `\n`; trim it if you compare PEM strings.
- Verification truncates digests longer than the curve order (bits), so 2.x signatures made with a custom hash longer than 256 bits no longer verify.
- `Signature.toString()` and `Signature.fromString(string:)` are gone; use `toDer()`/`fromDer(_:)` or `toBase64()`/`fromBase64(_:)`.

Signatures also change, without code changes on your side: `Ecdsa.sign` always returns low-S signatures (`s <= N/2`) built from hedged RFC 6979 nonces, so signing the same message twice gives two different, equally valid signatures. Any standard ECDSA verifier accepts them. Do not compare signatures byte by byte; verify them.

### Run unit tests

```
swift test
```

### Run benchmark

```
swift run -c release starkbank-ecdsa-benchmark
```

[Stark Bank]: https://starkbank.com
