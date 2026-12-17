import XCTest
import BigInt
@testable import starkbank_ecdsa

/// k*G reference points for k in {1, 2, 3, n-2, n-1} and three random k, generated with
/// pyca/cryptography (OpenSSL); the 256-bit curves are also cross-checked against the
/// starkbank-ecdsa Python package.
private let secp256k1Multiples: [(String, String, String)] = [
    ("1", "79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798", "483ada7726a3c4655da4fbfc0e1108a8fd17b448a68554199c47d08ffb10d4b8"),
    ("2", "c6047f9441ed7d6d3045406e95c07cd85c778e4b8cef3ca7abac09b95c709ee5", "1ae168fea63dc339a3c58419466ceaeef7f632653266d0e1236431a950cfe52a"),
    ("3", "f9308a019258c31049344f85f89d5229b531c845836f99b08601f113bce036f9", "388f7b0f632de8140fe337e62a37f3566500a99934c2231b6cb9fd7584b8e672"),
    ("fffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd036413f", "c6047f9441ed7d6d3045406e95c07cd85c778e4b8cef3ca7abac09b95c709ee5", "e51e970159c23cc65c3a7be6b99315110809cd9acd992f1edc9bce55af301705"),
    ("fffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364140", "79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798", "b7c52588d95c3b9aa25b0403f1eef75702e84bb7597aabe663b82f6f04ef2777"),
    ("1264c1b080f6a348eb2765bbe2f4dba959f401706499b01c54c15341df4baed5", "cb116dac070839746bb3920f9049cc962a4f94da8c03f712c90280e15f836637", "b036ebf917c9a6195fbe50c704d31672032ccda47c20ec863458006afbc7644a"),
    ("3e6f105d95f9802b3b8da0f940661876c914b1bdfa40190b18e5c8832b779dc1", "c2288a901f38c8756089660e06994a5bdcf702dfbef74ce43ba60aff98e45eba", "4b6eb1e2281fa98f631bdb2b51103f49865b92d6ad80909df6b6a04ae5151878"),
    ("d8a8d23c9392bb9b4e7e3a9aa5de4266acdc53d3506141e775ad6e0f48e4d284", "a95885dd40a48aa3c5bbcc78172204639c0fac00ca606a03f9777e4c89fe1f2b", "b6e0e1dc641e2c28d00bd91f072f4fa8d3993c83b7776999fdc829259f49e050"),
]

private let prime256v1Multiples: [(String, String, String)] = [
    ("1", "6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296", "4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5"),
    ("2", "7cf27b188d034f7e8a52380304b51ac3c08969e277f21b35a60b48fc47669978", "7775510db8ed040293d9ac69f7430dbba7dade63ce982299e04b79d227873d1"),
    ("3", "5ecbe4d1a6330a44c8f7ef951d4bf165e6c6b721efada985fb41661bc6e7fd6c", "8734640c4998ff7e374b06ce1a64a2ecd82ab036384fb83d9a79b127a27d5032"),
    ("ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc63254f", "7cf27b188d034f7e8a52380304b51ac3c08969e277f21b35a60b48fc47669978", "f888aaee24712fc0d6c26539608bcf244582521ac3167dd661fb4862dd878c2e"),
    ("ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632550", "6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296", "b01cbd1c01e58065711814b583f061e9d431cca994cea1313449bf97c840ae0a"),
    ("d9369e09e1741b718f84ae02f6cbcba07578765bdadf2aadfa23600c8f360c6b", "d42cb70ed46035870083ffec1f67654eab8099b26535d4d67f8f1778304db202", "264ff29699669c22756867e73a9bee690c91053a4213a15fc64a319a9696594f"),
    ("b8990dd86d782a053330043a2b2350ab1a16fe4d293c5caf098b8e81b1ee960", "3245b33fd882188d78e34bb97a296d237515bba9ddd305ef2f6d4677312379aa", "9cd65005ee557363b18f7ef853199f65d33bcd3ae401d6bb2b32704294f02c64"),
    ("1599cd273c6b4f62e2004d3ea552bc33552285962b871dfc594e2159e140e658", "24fb5e2682b415ef00f8b97df77d2ee266cbea2ed354d215921819e277afac89", "ad233fe93d8ad3b44e6e49035c1c9befd3887a400502220c26fcc7345b78224b"),
]

private let secp384r1Multiples: [(String, String, String)] = [
    ("1", "aa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7", "3617de4a96262c6f5d9e98bf9292dc29f8f41dbd289a147ce9da3113b5f0b8c00a60b1ce1d7e819d7a431d7c90ea0e5f"),
    ("2", "8d999057ba3d2d969260045c55b97f089025959a6f434d651d207d19fb96e9e4fe0e86ebe0e64f85b96a9c75295df61", "8e80f1fa5b1b3cedb7bfe8dffd6dba74b275d875bc6cc43e904e505f256ab4255ffd43e94d39e22d61501e700a940e80"),
    ("3", "77a41d4606ffa1464793c7e5fdc7d98cb9d3910202dcd06bea4f240d3566da6b408bbae5026580d02d7e5c70500c831", "c995f7ca0b0c42837d0bbe9602a9fc998520b41c85115aa5f7684c0edc111eacc24abd6be4b5d298b65f28600a2f1df1"),
    ("ffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52971", "8d999057ba3d2d969260045c55b97f089025959a6f434d651d207d19fb96e9e4fe0e86ebe0e64f85b96a9c75295df61", "717f0e05a4e4c312484017200292458b4d8a278a43933bc16fb1afa0da954bd9a002bc15b2c61dd29eafe190f56bf17f"),
    ("ffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52972", "aa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7", "c9e821b569d9d390a26167406d6d23d6070be242d765eb831625ceec4a0f473ef59f4e30e2817e6285bce2846f15f1a0"),
    ("cd5bb43682f87cb06c46c5ab6549c678e6a867eff4e57f4bee135e040b297dae1cd37f50eeb15fb94534a1b561540a82", "3989aa48808e9b639791308c0ac97f50cb22685e31fb75f05b4f101b0807f6edfa25fd48d5afc11863772591d716efd", "71d8cfde82a1181b8e76fb08c3fa0c4bdfd6a0679a112f3bb5d68dda4a2f01e35d32d153c8b1623f2b48b8aecb11caf2"),
    ("68516091294497ebce4399f927e7a5f2e9af29dce06723712c4a0a7c2eca7b00f7959d4cf3524780dbcb9c3e9bc3ffe7", "25a006fd7585b7dec20c6747b04727d188b4203f69ac30971db525039b6b8bc08c6784ca45bf812d032b79a2d5e2ca0b", "6b57b6dde24d8d13d3a4bf1584f871b2bca4dcc1cbc899fda0f745d01851c7ebf7165b5a5df3485d734b09f4e1a57e36"),
    ("4bbe881533f2f8a280d6e247b61927e5103bd1517c3b77257c314f8199a5e912562212a0a28d8de11eaebd9e9a6dbcf0", "dc3cc4c4c14233508750c271a7d49e90c02e1bf0c404ed32a8c0c9036f7d94f652861745808547f55e4af6f10e2a8398", "a50bd7b6aabf564dfc6b4b723d0a7f85c71e2fff28f06735bd3b06e7e963388bb7782a136878788d5043c08589785ffa"),
]

class ScalarMultiplicationTests: XCTestCase {

    func testGeneratorMultiplesMatchOpenSslSecp256k1() {
        assertGeneratorMultiples(secp256k1Multiples, curve: secp256k1)
    }

    func testGeneratorMultiplesMatchOpenSslPrime256v1() {
        assertGeneratorMultiples(prime256v1Multiples, curve: prime256v1)
    }

    func testGeneratorMultiplesMatchOpenSslSecp384r1() {
        assertGeneratorMultiples(secp384r1Multiples, curve: secp384r1)
    }

    func testUnreducedScalarsGiveTheSamePoint() {
        for curve in [secp256k1, prime256v1, secp384r1] {
            let k = hex(secp256k1Multiples[5].0)
            let expected = Math.multiply(curve.G, k, curve.N, curve.A, curve.P)
            for scalar in [k + curve.N, k + 2 * curve.N, k - curve.N] {
                let point = Math.multiply(curve.G, scalar, curve.N, curve.A, curve.P)
                XCTAssertEqual(point.x, expected.x)
                XCTAssertEqual(point.y, expected.y)
            }
            let negated = Math.multiply(curve.G, BigInt(-1), curve.N, curve.A, curve.P)
            XCTAssertEqual(negated.x, curve.G.x)
            XCTAssertEqual(negated.y, curve.P - curve.G.y)
        }
    }

    func testOrderTimesPointIsInfinity() {
        for curve in [secp256k1, prime256v1, secp384r1] {
            XCTAssertTrue(Math.multiply(curve.G, curve.N, curve.N, curve.A, curve.P).isAtInfinity())
            XCTAssertTrue(Math.multiply(curve.G, BigInt(0), curve.N, curve.A, curve.P).isAtInfinity())
            // (n-1)*G + 1*G reaches infinity through real point arithmetic on the verify path (GLV or JSF).
            let sum = Math.multiplyAndAdd(curve.G, curve.N - 1, curve.G, BigInt(1), curve.N, curve.A, curve.P, curve: curve)
            XCTAssertTrue(sum.isAtInfinity())
            let notInfinity = Math.multiplyAndAdd(curve.G, curve.N - 1, curve.G, BigInt(2), curve.N, curve.A, curve.P, curve: curve)
            XCTAssertEqual(notInfinity.x, curve.G.x)
            XCTAssertEqual(notInfinity.y, curve.G.y)
        }
    }

    func testPointPlusItsNegationIsInfinity() {
        for curve in [secp256k1, prime256v1, secp384r1] {
            let point = Math.multiply(curve.G, BigInt(3), curve.N, curve.A, curve.P)
            let negation = Point(point.x, curve.P - point.y)
            XCTAssertTrue(Math.add(point, negation, curve.A, curve.P).isAtInfinity())

            let infinity = Math.multiply(curve.G, curve.N, curve.N, curve.A, curve.P)
            let left = Math.add(infinity, point, curve.A, curve.P)
            let right = Math.add(point, infinity, curve.A, curve.P)
            XCTAssertEqual(left.x, point.x)
            XCTAssertEqual(left.y, point.y)
            XCTAssertEqual(right.x, point.x)
            XCTAssertEqual(right.y, point.y)
        }
    }

    func testSignAndVerifyWithEdgeSecrets() {
        for curve in [secp256k1, prime256v1, secp384r1] {
            for secret in [BigInt(1), BigInt(2), curve.N - 2, curve.N - 1] {
                let privateKey = PrivateKey(curve: curve, secret: secret)
                let publicKey = privateKey.publicKey()
                let signature = Ecdsa.sign(message: "edge", privateKey: privateKey)
                XCTAssertTrue(Ecdsa.verify(message: "edge", signature: signature, publicKey: publicKey))
                XCTAssertFalse(Ecdsa.verify(message: "edges", signature: signature, publicKey: publicKey))
            }
        }
    }

    func testLadderScalarHasFixedLength() {
        // The ladder walks bits N.bitLength-1...0 after consuming the top bit, so a padded
        // scalar of exactly N.bitLength + 1 bits means the same step count for every secret.
        for curve in [secp256k1, prime256v1, secp384r1] {
            let scalars = [BigInt(1), BigInt(2), BigInt(3), BigInt(1) << 200, curve.N - 2, curve.N - 1, curve.N + 5]
            for scalar in scalars {
                let padded = Math._ladderScalar(scalar, curve.N)
                XCTAssertEqual(padded.bitLength, curve.N.bitLength + 1)
                XCTAssertEqual(padded.modulus(curve.N), scalar.modulus(curve.N))
            }
        }
    }

    private func assertGeneratorMultiples(_ multiples: [(String, String, String)], curve: CurveFp) {
        for (k, x, y) in multiples {
            let point = Math.multiply(curve.G, hex(k), curve.N, curve.A, curve.P)
            XCTAssertEqual(point.x, hex(x), "k = \(k)")
            XCTAssertEqual(point.y, hex(y), "k = \(k)")

            let publicKey = PrivateKey(curve: curve, secret: hex(k)).publicKey()
            XCTAssertEqual(publicKey.point.x, hex(x), "k = \(k)")
            XCTAssertEqual(publicKey.point.y, hex(y), "k = \(k)")
        }
    }

    private func hex(_ value: String) -> BigInt {
        return BigInt(value, radix: 16)!
    }
}
