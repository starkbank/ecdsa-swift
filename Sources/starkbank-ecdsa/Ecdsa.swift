import BigInt
import Foundation


public class Ecdsa {

    public static func sign(message: String, privateKey: PrivateKey, hashfunc: Hash? = nil) -> Signature {
        let curve = privateKey.curve
        let hashfunc = hashfunc ?? _defaultHash(curve)
        let byteMessage = hashfunc.digest(message)
        let numberMessage = BinaryAscii.numberFromByteString(byteMessage, bitLength: curve.nBitLength)

        var r = BigInt(0)
        var s = BigInt(0)
        var randSignPoint: Point? = nil
        let kIterator = RandomInteger.rfc6979(byteMessage, privateKey.secret, curve, hashfunc)
        while r == 0 || s == 0 {
            let randNum = kIterator.next()
            randSignPoint = Math.multiply(curve.G, randNum, curve.N, curve.A, curve.P)
            r = randSignPoint!.x.modulus(curve.N)
            s = ((numberMessage + r * privateKey.secret) * Math.inv(randNum, curve.N)).modulus(curve.N)
        }
        var recoveryId = Ecdsa.recoveryId(point: randSignPoint!, curve: curve)
        // Low-S normalization: (r, N - s) is the signature of -R, whose y has the other parity
        if s > curve.N / 2 {
            s = curve.N - s
            recoveryId ^= 1
        }

        return Signature(r, s, recoveryId: recoveryId)
    }

    public static func verify(message: String, signature: Signature, publicKey: PublicKey, hashfunc: Hash? = nil) -> Bool {
        let curve = publicKey.curve
        let hashfunc = hashfunc ?? _defaultHash(curve)
        let byteMessage = hashfunc.digest(message)
        let numberMessage = BinaryAscii.numberFromByteString(byteMessage, bitLength: curve.nBitLength)
        let r = signature.r
        let s = signature.s

        if r < 1 || r > curve.N - 1 {
            return false
        }
        if s < 1 || s > curve.N - 1 {
            return false
        }
        // Public key on-curve validation
        if !curve.contains(p: publicKey.point) {
            return false
        }
        let inv = Math.inv(s, curve.N)
        // Shamir's trick for ~2x faster verify
        let v = Math.multiplyAndAdd(
            curve.G, (numberMessage * inv).modulus(curve.N),
            publicKey.point, (r * inv).modulus(curve.N),
            curve.N, curve.A, curve.P,
            curve: curve
        )
        if v.isAtInfinity() {
            return false
        }
        return v.x.modulus(curve.N) == r
    }

    /// Recovery id of the nonce point R: bit 0 is the parity of R.y, bit 1 is set when
    /// R.x >= N, i.e. when r = R.x mod N lost the information needed to rebuild R.x.
    static func recoveryId(point: Point, curve: CurveFp) -> Int {
        let parity = point.y % 2 == 0 ? 0 : 1
        if point.x >= curve.N {
            return parity + 2
        }
        return parity
    }
}


private let _secp384r1Oid = [1, 3, 132, 0, 34]

/// Keyed on the OID by value, so a caller-built curve with these constants
/// also gets SHA-384, and a curve with an empty OID falls back to SHA-256.
private func _defaultHash(_ curve: CurveFp) -> Hash {
    if curve.oid == _secp384r1Oid {
        return Sha384()
    }
    return Sha256()
}
