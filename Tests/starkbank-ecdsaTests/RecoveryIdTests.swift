import XCTest
import BigInt
@testable import starkbank_ecdsa

class RecoveryIdTests: XCTestCase {

    func testRecoveryIdRebuildsPublicKeySecp256k1() throws {
        try assertRecoveryIdRebuildsPublicKey(curve: secp256k1)
    }

    func testRecoveryIdRebuildsPublicKeyPrime256v1() throws {
        try assertRecoveryIdRebuildsPublicKey(curve: prime256v1)
    }

    func testRecoveryIdFlagsNonceXAboveOrder() throws {
        let curve = prime256v1
        var x = curve.N
        while (try? curve.y(x: x, isEven: true)) == nil {
            x += 1
        }
        let y = try curve.y(x: x, isEven: true)
        XCTAssertEqual(Ecdsa.recoveryId(point: Point(x, y), curve: curve), 2)
        XCTAssertEqual(Ecdsa.recoveryId(point: Point(x, curve.P - y), curve: curve), 3)
    }

    func testRecoveryIdKeepsNonceXBelowOrderUnflagged() {
        let curve = secp256k1
        XCTAssertEqual(Ecdsa.recoveryId(point: curve.G, curve: curve), 0)
        XCTAssertEqual(Ecdsa.recoveryId(point: Point(curve.G.x, curve.P - curve.G.y), curve: curve), 1)
    }

    private func assertRecoveryIdRebuildsPublicKey(curve: CurveFp) throws {
        // About half the rounds take the low-S flip, so a wrong flip fails within a few rounds.
        for round in 0..<32 {
            let privateKey = PrivateKey(curve: curve)
            let publicKey = privateKey.publicKey()
            let message = "recovery id \(round)"
            let signature = Ecdsa.sign(message: message, privateKey: privateKey)
            let recoveryId = signature.recoveryId!
            XCTAssertTrue(signature.s <= curve.N / 2)

            let recovered = try recoverPublicKey(message: message, signature: signature, recoveryId: recoveryId, curve: curve)
            XCTAssertEqual(recovered.x, publicKey.point.x)
            XCTAssertEqual(recovered.y, publicKey.point.y)

            let wrong = try recoverPublicKey(message: message, signature: signature, recoveryId: recoveryId ^ 1, curve: curve)
            XCTAssertFalse(wrong.x == publicKey.point.x && wrong.y == publicKey.point.y)
        }
    }

    /// Q = r^-1 * (s*R - e*G), with R rebuilt from r and the recovery id.
    private func recoverPublicKey(message: String, signature: Signature, recoveryId: Int, curve: CurveFp) throws -> Point {
        let x = signature.r + BigInt(recoveryId >> 1) * curve.N
        let y = try curve.y(x: x, isEven: recoveryId & 1 == 0)
        let e = BinaryAscii.numberFromByteString(Sha256().digest(message), bitLength: curve.nBitLength)
        let rInv = Math.inv(signature.r, curve.N)
        return Math.multiplyAndAdd(
            Point(x, y), (signature.s * rInv).modulus(curve.N),
            curve.G, (-e * rInv).modulus(curve.N),
            curve.N, curve.A, curve.P,
            curve: curve
        )
    }
}
