import XCTest
import BigInt
@testable import starkbank_ecdsa

// Fixtures generated with OpenSSL 4.1; DER signatures as base64.
private let p384Message = "{\n\t\"transaction\": {\n\t\t\"amount\": 50000,\n\t\t\"receiver\": \"\",\n\t\t\"description\": \"Sample transfer between workspaces\",\n\t\t\"externalId\": \"123456\",\n\t\t\"tags\": [\"john\", \"smith\"]\n\t}\n}"
private let p384PrivateKeyPem = """
-----BEGIN EC PARAMETERS-----
BgUrgQQAIg==
-----END EC PARAMETERS-----
-----BEGIN EC PRIVATE KEY-----
MIGkAgEBBDCls/3t9pmiYp1TqP81egol4OBnwSjazAzB2vyfCgbzGdNSDPw5h4tJ
Of9eVBAKWiygBwYFK4EEACKhZANiAASh5ALkGL1lzFbelO1HPBH08++KdAe7zxS/
h4Nduc7qUK/E0ZF8H8XCVG6JbBx+CGwVV3oMc86InDigaj8j6N1ugQ6Y6gAI0+HP
MZoQ9vH+wR2dYU2Mz3dlmR3jwhSbLfk=
-----END EC PRIVATE KEY-----
"""
private let p384PublicKeyPem = """
-----BEGIN PUBLIC KEY-----
MHYwEAYHKoZIzj0CAQYFK4EEACIDYgAEoeQC5Bi9ZcxW3pTtRzwR9PPvinQHu88U
v4eDXbnO6lCvxNGRfB/FwlRuiWwcfghsFVd6DHPOiJw4oGo/I+jdboEOmOoACNPh
zzGaEPbx/sEdnWFNjM93ZZkd48IUmy35
-----END PUBLIC KEY-----
"""
private let p256PrivateKeyPem = """
-----BEGIN EC PARAMETERS-----
BggqhkjOPQMBBw==
-----END EC PARAMETERS-----
-----BEGIN EC PRIVATE KEY-----
MHcCAQEEIIluykvunvvpgm7ZVSlO1BskWjARA3r2BOuBVbTwpDVNoAoGCCqGSM49
AwEHoUQDQgAEfsflhuF0WbwbQuudG/8puml1ebiM3tESlmePAitkQZ/trNtpFerX
3vgAgUG/KT2zbbRaXrkZAPr1nr6swZRzcw==
-----END EC PRIVATE KEY-----
"""
private let p256PublicKeyPem = """
-----BEGIN PUBLIC KEY-----
MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEfsflhuF0WbwbQuudG/8puml1ebiM
3tESlmePAitkQZ/trNtpFerX3vgAgUG/KT2zbbRaXrkZAPr1nr6swZRzcw==
-----END PUBLIC KEY-----
"""
private let p384SignatureDerB64 = "MGYCMQC16DkWNRZJGoCivdYcBj+mbUjBh/65r+qBYuymy6DumwrWM7HjFvDTpMQNqioMR5MCMQCcXtu7JG7FGXUJy3oxJ0vrfWLW4XCWwecJ5tmggC3Uq5TU9jGG/yvBq5bFHtcboBg="
private let p384SignatureDer101B64 = "MGMCMFs/8qYSflngtKMDJtkLqNOol0zgyt+43S5f016FQGSXkK8bCUJpHjGQ322XBQa7TAIvfAeoqd2xjSWFVGhhZJSUs/PZi3C3u92Zo87BZYx/JDMdS9TZ3NnHPPsE4lbPzDo="
private let p384SignatureDer102B64 = "MGQCMGcBug/PJprKxyTG5XLB1sfdXwnmXA8NXzaz3IqYwB8An8pplukJSkAWcuAbg+DyVAIwYhdeBBBGaoTN5XF4I3JBcABTynU5gZBZiDLEbgYPbkYcC5CLVNQkp5nJcIhUyoyH"
private let p384SignatureDer103B64 = "MGUCMGS7V7gmGNeQFlBQn0/c9lfUuM01aHrDlqXQp5k6jTOTEvUyOrp4Gg8lksi8eF+4lAIxALFoiKM9FiUboIdWvUHrr5aTjibqsSIPN/qW7jq1wGAnwuVqvenAjy98Qnyw4+Wong=="
private let p384Sha512SignatureDerB64 = "MGQCMQC4bAW39fUkBCoTxEPxzn2LwdMIfGhvbdj91sifkn96HyIZQxfaivB6kufngU7VuFICL3jInZrJeiqCONI4i8tX8RTMlQMfSrUwkE+V9kYjVMhzuuG6wnnr0OiGKSgzhFPs"
private let p256SignatureDerB64 = "MEUCIQCRPevWokQJAUO2b1UXsZlQW6wnmJBlfVuCNnjSIxiB9wIgabdifKcByDK9cvgMYUfQfbsPkJfXE9hblGSp+Gf3DUE="
private let secp256k1SignatureDerB64 = "MEYCIQDgiSdPGUOcuAwaoPqbTeNoZfUR5XVyhAgXFoIDacBApwIhAOQJl3bcBREB6mCsKv8agLFwGZafoyeh7KOSaCizfUqQ"

private let rfcX = BigInt("6B9D3DAD2E1B8C1C05B19875B6659F4DE23C3B667BF297BA9AA47740787137D896D5724E4C70A825F872C9EA60D2EDF5", radix: 16)!
private let rfcUx = BigInt("EC3A4E415B4E19A4568618029F427FA5DA9A8BC4AE92E02E06AAE5286B300C64DEF8F0EA9055866064A254515480BC13", radix: 16)!
private let rfcUy = BigInt("8015D9B72D7D57244EA8EF9AC0C621896708A59367F9DFB9F54CA84B3F1C9DB1288B231C3AE0D4FE7344FD2533264720", radix: 16)!
private let sampleR = BigInt("94EDBB92A5ECB8AAD4736E56C691916B3F88140666CE9FA73D64C4EA95AD133C81A648152E44ACF96E36DD1E80FABE46", radix: 16)!
private let sampleS = BigInt("99EF4AEB15F178CEA1FE40DB2603138F130E740A19624526203B6351D0A3A94FA329C145786E679E7B82C71A38628AC8", radix: 16)!
private let testR = BigInt("8203B63D3C853E8D77227FB377BCF7B7B772E97892A80F36AB775D509D7A5FEB0542A7F0812998DA8F1DD3CA3CF023DB", radix: 16)!
private let testS = BigInt("DDD0760448D42D8A43AF45AF836FCE4DE8BE06B485E9B61B827C2F13173923E06A739F040649A667BF3B828246BAA5A5", radix: 16)!

private func sigData(_ base64: String) -> Data {
    return Data(base64Encoded: base64)!
}

private func isPointError(_ error: Swift.Error) -> Bool {
    if case starkbank_ecdsa.Error.pointError = error {
        return true
    }
    return false
}

class P384Tests: XCTestCase {

    // S1
    func testVerifyOpenSslSignatureWithDefaultHash() throws {
        let publicKey = try PublicKey.fromPem(p384PublicKeyPem)
        let signature = try Signature.fromBase64(p384SignatureDerB64)
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey))
    }

    // S2
    func testVerifyOpenSslSha512Signature() throws {
        let publicKey = try PublicKey.fromPem(p384PublicKeyPem)
        let signature = try Signature.fromBase64(p384Sha512SignatureDerB64)
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey, hashfunc: Sha512()))
    }

    // S3
    func testPrivateKeyPem() throws {
        let privateKey = try PrivateKey.fromPem(p384PrivateKeyPem)
        XCTAssertTrue(privateKey.curve === secp384r1)
        let der = privateKey.toDer()
        XCTAssertEqual(der.count, 167)
        XCTAssertEqual(Array(der.prefix(2)), [0x30, 0x81])
        let again = try PrivateKey.fromPem(privateKey.toPem())
        XCTAssertEqual(again.secret, privateKey.secret)
        XCTAssertTrue(again.curve === secp384r1)
    }

    // S4
    func testDerivedPublicKey() throws {
        let privateKey = try PrivateKey.fromPem(p384PrivateKeyPem)
        let publicKey = try PublicKey.fromPem(p384PublicKeyPem)
        XCTAssertEqual(privateKey.publicKey().point.x, publicKey.point.x)
        XCTAssertEqual(privateKey.publicKey().point.y, publicKey.point.y)
    }

    // S5
    func testRoundTrip() throws {
        let privateKey = try PrivateKey.fromPem(p384PrivateKeyPem)
        let publicKey = privateKey.publicKey()
        let signature = Ecdsa.sign(message: p384Message, privateKey: privateKey)
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey))
        XCTAssertFalse(Ecdsa.verify(message: p384Message + "x", signature: signature, publicKey: publicKey))
        // This library normalizes to low-s when signing.
        XCTAssertTrue(signature.s <= secp384r1.N / 2)
    }

    // S6
    func testDefaultHashIsSha384() throws {
        let privateKey = try PrivateKey.fromPem(p384PrivateKeyPem)
        let publicKey = privateKey.publicKey()
        let signature = Ecdsa.sign(message: p384Message, privateKey: privateKey)
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey, hashfunc: Sha384()))
        XCTAssertFalse(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey, hashfunc: Sha256()))
    }

    // S7
    func testExplicitSha256() throws {
        let privateKey = try PrivateKey.fromPem(p384PrivateKeyPem)
        let publicKey = privateKey.publicKey()
        let signature = Ecdsa.sign(message: p384Message, privateKey: privateKey, hashfunc: Sha256())
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey, hashfunc: Sha256()))
    }

    // S8
    func testRfc6979A26() throws {
        let privateKey = PrivateKey(curve: secp384r1, secret: rfcX)
        let publicKey = privateKey.publicKey()
        XCTAssertEqual(publicKey.point.x, rfcUx)
        XCTAssertEqual(publicKey.point.y, rfcUy)
        XCTAssertTrue(Ecdsa.verify(message: "sample", signature: Signature(sampleR, sampleS), publicKey: publicKey, hashfunc: Sha384()))
        XCTAssertTrue(Ecdsa.verify(message: "test", signature: Signature(testR, testS), publicKey: publicKey, hashfunc: Sha384()))
        XCTAssertFalse(Ecdsa.verify(message: "sample", signature: Signature(sampleR, sampleS + 1), publicKey: publicKey, hashfunc: Sha384()))
        XCTAssertFalse(Ecdsa.verify(message: "test", signature: Signature(testR, testS + 1), publicKey: publicKey, hashfunc: Sha384()))
    }

    // S8b: RFC 6979 A.2.6, message "sample": k is pinned by dropping the hedging entropy.
    func testRfc6979A26PinnedNonce() {
        let cases: [(Hash, String)] = [
            (Sha384(), "94ED910D1A099DAD3254E9242AE85ABDE4BA15168EAF0CA87A555FD56D10FBCA2907E3E83BA95368623B8C4686915CF9"),
            (Sha512(), "92FC3C7183A883E24216D1141F1A8976C5B0DD797DFA597E3D7B32198BD35331A4E966532593A52980D0E3AAA5E10EC3"),
        ]
        for (hash, expected) in cases {
            let k = Rfc6979Iterator(
                hashBytes: hash.digest("sample"),
                secret: rfcX,
                curve: secp384r1,
                hashfunc: hash,
                extraEntropy: Data()
            ).next()
            XCTAssertEqual(k, BigInt(expected, radix: 16)!)
        }
    }

    // S9
    func testCompressedKey() throws {
        let publicKey = try PublicKey.fromPem(p384PublicKeyPem)
        let again = try PublicKey.fromCompressed(publicKey.toCompressed(), curve: secp384r1)
        XCTAssertEqual(again.point.x, publicKey.point.x)
        XCTAssertEqual(again.point.y, publicKey.point.y)
    }

    // S10
    func testCrossCurveVerifyReturnsFalse() throws {
        let p384Key = try PublicKey.fromPem(p384PublicKeyPem)
        let p384Signature = try Signature.fromBase64(p384SignatureDerB64)
        let k1Key = PrivateKey(curve: secp256k1).publicKey()
        XCTAssertFalse(Ecdsa.verify(message: p384Message, signature: p384Signature, publicKey: k1Key))
        let k1Signature = try Signature.fromBase64(secp256k1SignatureDerB64)
        XCTAssertFalse(Ecdsa.verify(message: p384Message, signature: k1Signature, publicKey: p384Key))
        let p256Signature = try Signature.fromBase64(p256SignatureDerB64)
        XCTAssertFalse(Ecdsa.verify(message: p384Message, signature: p256Signature, publicKey: p384Key))
    }

    // S11
    func testOutOfRangeScalars() throws {
        let publicKey = try PublicKey.fromPem(p384PublicKeyPem)
        let signature = try Signature.fromBase64(p384SignatureDerB64)
        let n = secp384r1.N
        let bad = [Signature(0, signature.s), Signature(signature.r, 0), Signature(n, signature.s), Signature(signature.r, n)]
        for candidate in bad {
            XCTAssertFalse(Ecdsa.verify(message: p384Message, signature: candidate, publicKey: publicKey))
        }
    }

    // S12
    func testInvalidPoints() throws {
        var offCurve = StringHelper.zfill(BinaryAscii.hexFromInt(secp384r1.G.x), 96)
            + StringHelper.zfill(BinaryAscii.hexFromInt(secp384r1.G.y + 1), 96)
        XCTAssertThrowsError(try PublicKey.fromString(string: &offCurve, curve: secp384r1)) { error in
            XCTAssertTrue(isPointError(error))
        }
        // Same key bytes, but the OID declares secp256k1 (2b81040022 -> 2b8104000a).
        let body = p384PublicKeyPem.split(separator: "\n").dropFirst().dropLast().joined()
        let der = BinaryAscii.hexFromData(Data(base64Encoded: body)!)
        let swapped = der.replacingOccurrences(of: "2b81040022", with: "2b8104000a")
        XCTAssertNotEqual(swapped, der)
        XCTAssertThrowsError(try PublicKey.fromDer(BinaryAscii.dataFromHex(swapped))) { error in
            XCTAssertTrue(isPointError(error))
        }
    }

    // S13
    func testDerLengthClasses() throws {
        let publicKey = try PublicKey.fromPem(p384PublicKeyPem)
        let fixtures = [p384SignatureDerB64, p384SignatureDer101B64, p384SignatureDer102B64, p384SignatureDer103B64]
        for fixture in fixtures {
            let data = sigData(fixture)
            let signature = try Signature.fromDer(data)
            XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey))
            XCTAssertEqual(signature.toDer(), data)
        }
    }

    // S15
    func testExistingCurvesKeepSha256Default() {
        for curve in [secp256k1, prime256v1] {
            let privateKey = PrivateKey(curve: curve)
            let signature = Ecdsa.sign(message: p384Message, privateKey: privateKey)
            XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: privateKey.publicKey(), hashfunc: Sha256()))
            XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: privateKey.publicKey()))
        }
    }

    // S16
    func testNonceAndKeyWidth() throws {
        let privateKey = try PrivateKey.fromPem(p384PrivateKeyPem)
        let n = secp384r1.N
        let z = BinaryAscii.numberFromByteString(Sha384().digest(p384Message), bitLength: n.bitLength)
        for _ in 0..<16 {
            let signature = Ecdsa.sign(message: p384Message, privateKey: privateKey)
            let k = (Math.inv(signature.s, n) * (z + signature.r * privateKey.secret)).modulus(n)
            XCTAssertGreaterThanOrEqual(min(k.bitLength, (n - k).bitLength), 320)
        }
        let widest = (0..<16).map { _ in PrivateKey(curve: secp384r1).secret.bitLength }.max()!
        XCTAssertGreaterThan(widest, 256)
    }

    // S16b: explicit SHA-256 is narrower than the order; RFC 6979 step h needs a multi-block candidate.
    func testNonceWidthWithNarrowHash() throws {
        let privateKey = try PrivateKey.fromPem(p384PrivateKeyPem)
        let n = secp384r1.N
        let z = BinaryAscii.numberFromByteString(Sha256().digest(p384Message), bitLength: n.bitLength)
        for _ in 0..<16 {
            let signature = Ecdsa.sign(message: p384Message, privateKey: privateKey, hashfunc: Sha256())
            let k = (Math.inv(signature.s, n) * (z + signature.r * privateKey.secret)).modulus(n)
            XCTAssertGreaterThanOrEqual(min(k.bitLength, (n - k).bitLength), 320)
        }
    }

    // HMAC dispatch, RFC 4231 test case 1: each hash arm must use its own HMAC.
    func testHmacDispatchMatchesRfc4231() {
        let key = Data(repeating: 0x0b, count: 20)
        let data = "Hi There".data(using: .utf8)!
        let cases: [(Hash, String)] = [
            (Sha256(), "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7"),
            (Sha384(), "afd03944d84895626b0825f4ab46907f15f9dadbe4101ec682aa034c7cebc59cfaea9ea9076ede7f4af152e8b2fa9cb6"),
            (Sha512(), "87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cdedaa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854"),
        ]
        for (hash, expected) in cases {
            let mac = hash.hmac(key: key, message: data)
            XCTAssertEqual(BinaryAscii.hexFromData(mac), expected)
        }
    }

    // S17
    func testHedged() throws {
        let privateKey = try PrivateKey.fromPem(p384PrivateKeyPem)
        let first = Ecdsa.sign(message: p384Message, privateKey: privateKey)
        let second = Ecdsa.sign(message: p384Message, privateKey: privateKey)
        XCTAssertTrue(first.r != second.r || first.s != second.s)
    }

    // S18: this library looks curves up by OID only (no name lookup).
    func testLookup() throws {
        ensureCurvesRegistered()
        XCTAssertTrue(try getByOid([1, 3, 132, 0, 34]) === secp384r1)
        XCTAssertTrue(p384 === secp384r1)
        XCTAssertEqual(secp384r1.name, "secp384r1")
        XCTAssertEqual(secp384r1.nistName, "P-384")
    }

    // S19
    func testPrime256v1() throws {
        let privateKey = try PrivateKey.fromPem(p256PrivateKeyPem)
        let publicKey = try PublicKey.fromPem(p256PublicKeyPem)
        XCTAssertTrue(privateKey.curve === prime256v1)
        XCTAssertEqual(privateKey.publicKey().point.x, publicKey.point.x)
        XCTAssertEqual(privateKey.publicKey().point.y, publicKey.point.y)
        let signature = try Signature.fromBase64(p256SignatureDerB64)
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey))
        XCTAssertEqual(try PrivateKey.fromPem(privateKey.toPem()).secret, privateKey.secret)
        let fresh = PrivateKey(curve: prime256v1)
        let freshSignature = Ecdsa.sign(message: p384Message, privateKey: fresh)
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: freshSignature, publicKey: fresh.publicKey()))
    }

    // S20a: the default hash follows the OID by value; the curve is not registered.
    func testUnregisteredCurveWithSecp384r1OidDefaultsToSha384() {
        let fresh = CurveFp(
            name: "custom384",
            A: secp384r1.A, B: secp384r1.B, P: secp384r1.P, N: secp384r1.N,
            Gx: secp384r1.G.x, Gy: secp384r1.G.y,
            oid: [1, 3, 132, 0, 34]
        )
        XCTAssertFalse(fresh === secp384r1)
        let privateKey = PrivateKey(curve: fresh)
        let publicKey = privateKey.publicKey()
        let signature = Ecdsa.sign(message: p384Message, privateKey: privateKey)
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey, hashfunc: Sha384()))
        XCTAssertFalse(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey, hashfunc: Sha256()))
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey))
    }

    // S20b: a curve with no OID never trips the default-hash check and keeps SHA-256.
    func testCurveWithoutOidKeepsSha256() {
        let noOid = CurveFp(
            name: "noOid",
            A: secp256k1.A, B: secp256k1.B, P: secp256k1.P, N: secp256k1.N,
            Gx: secp256k1.G.x, Gy: secp256k1.G.y,
            oid: []
        )
        let privateKey = PrivateKey(curve: noOid)
        let publicKey = privateKey.publicKey()
        let signature = Ecdsa.sign(message: p384Message, privateKey: privateKey)
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey))
        XCTAssertTrue(Ecdsa.verify(message: p384Message, signature: signature, publicKey: publicKey, hashfunc: Sha256()))
    }
}
