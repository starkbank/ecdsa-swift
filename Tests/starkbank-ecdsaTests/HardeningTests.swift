import BigInt
import XCTest
@testable import starkbank_ecdsa

class HardeningTests: XCTestCase {

    func testGetByOidBeforeAnyParse() throws {
        // Proves the fresh-registry property only when run alone (`swift test --filter`):
        // other test classes may register curves first.
        // First call in the process for this oid: built-in curves must register on demand
        XCTAssertEqual(try getByOid([1, 3, 132, 0, 10]).name, "secp256k1")
        XCTAssertEqual(try getByOid([1, 2, 840, 10045, 3, 1, 7]).name, "prime256v1")
    }

    func testFromCompressedRejects() throws {
        let validX = "52972572d465d016d4c501887b8df303eee3ed602c056b1eb09260dfa0da0ab2"
        let pHex = String(secp256k1.P, radix: 16)
        // x = 5 has no square root on secp256k1 (x^3 + 7 = 132 is a non-residue)
        let offCurveX = StringHelper.zfill("5", 64)
        let nonHex = "02" + String(repeating: "g", count: 64)
        let aboveP = "02" + pHex
        let cases = ["", "0", "02", "02" + validX.dropLast(), nonHex, "04" + validX, aboveP, "02" + offCurveX]
        for string in cases {
            XCTAssertThrowsError(try PublicKey.fromCompressed(String(string)), "accepted \(string)")
        }
        XCTAssertNoThrow(try PublicKey.fromCompressed("02" + validX))
    }

    func testMalformedSignaturesThrow() {
        XCTAssertThrowsError(try Signature.fromBase64("!!"))
        XCTAssertThrowsError(try Signature.fromDer(Data()))
        XCTAssertThrowsError(try Signature.fromDer(Data([0x30])))
        XCTAssertThrowsError(try Signature.fromDer(Data([0x30, 0x03, 0x02, 0x01, 0x01])))
        XCTAssertThrowsError(try Signature.fromDer(Data([0x04, 0x00])))
        XCTAssertThrowsError(try Signature.fromDer(Data([0x30, 0x89, 1, 2, 3, 4, 5, 6, 7, 8, 9, 0x02, 0x01, 0x01])))
        XCTAssertThrowsError(try Signature.fromDer(Data(), recoveryByte: true))
        XCTAssertThrowsError(try Signature.fromDer(Data([27]), recoveryByte: true))
        let der = Ecdsa.sign(message: "m", privateKey: PrivateKey()).toDer()
        XCTAssertThrowsError(try Signature.fromDer(Data([26]) + der, recoveryByte: true))
        XCTAssertThrowsError(try Signature.fromDer(Data([31]) + der, recoveryByte: true))
        XCTAssertNoThrow(try Signature.fromDer(Data([28]) + der, recoveryByte: true))
    }

    func testHostileDerThrowsInsteadOfCrashing() throws {
        var deep = "0500"
        for _ in 0..<100 {
            deep = Der.addPrefix("30", deep)
        }
        XCTAssertThrowsError(try Der.parse(&deep))
        // 300 bytes: over the 256-byte signature cap
        let tooLong = Data([0x30, 0x82, 0x01, 0x28]) + Data(repeating: 0x05, count: 296)
        XCTAssertThrowsError(try Signature.fromDer(tooLong))
        // thousands of siblings are walked iteratively, then rejected as not a signature
        var siblings = String(repeating: "0500", count: 5000)
        XCTAssertEqual(try Der.parse(&siblings).count, 5000)
    }

    /// RFC 6979 A.2.5 (P-256), message "sample": k with the extra entropy removed.
    func testNonceKnownAnswer() {
        let secret = BigInt("C9AFA9D845BA75166B5C215767B1D6934E50C3DB36E89B127B8A622B120F6721", radix: 16)!
        let sha256Nonce = Rfc6979Iterator(
            hashBytes: Sha256().digest("sample"),
            secret: secret,
            curve: prime256v1,
            hashfunc: Sha256(),
            extraEntropy: Data()
        ).next()
        XCTAssertEqual(sha256Nonce, BigInt("A6E3C57DD01ABE90086538398355DD4C3B17AA873382B0F24D6129493D8AAD60", radix: 16)!)

        let sha512Nonce = Rfc6979Iterator(
            hashBytes: Sha512().digest("sample"),
            secret: secret,
            curve: prime256v1,
            hashfunc: Sha512(),
            extraEntropy: Data()
        ).next()
        XCTAssertEqual(sha512Nonce, BigInt("5FA81C63109BADB88C1F367B47DA606DA28CAD69AA22C4FE6AD7DF73A7173AA5", radix: 16)!)
    }

    /// RFC 6979 A.2.5 (P-256, SHA-256, "sample") signature, checked against the RFC public key.
    func testP256FixedVectorVerifies() throws {
        let publicKey = PublicKey(
            point: Point(
                BigInt("60FED4BA255A9D31C961EB74C6356D68C049B8923B61FA6CE669622E60F29FB6", radix: 16)!,
                BigInt("7903FE1008B8BC99A41AE9E95628BC64F2F1B20C2D7E9F5177A3C294D4462299", radix: 16)!
            ),
            curve: prime256v1
        )
        let signature = Signature(
            BigInt("EFD48B2AACB6A8FD1140DD9CD45E81D69D2C877B56AAF991C34D0EA84EAF3716", radix: 16)!,
            BigInt("F7CB1C942D657C41D436C7A1B6E29F65F3E900DBB9AFF4064DC4AB2F843ACDA8", radix: 16)!
        )
        XCTAssertTrue(Ecdsa.verify(message: "sample", signature: signature, publicKey: publicKey))
        XCTAssertFalse(Ecdsa.verify(message: "Sample", signature: signature, publicKey: publicKey))
    }
}
