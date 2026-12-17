import BigInt
import Foundation


public class Signature {

    public var r: BigInt
    public var s: BigInt
    public var recoveryId: Int?

    public init(_ r: BigInt, _ s: BigInt, recoveryId: Int? = nil) {
        self.r = r
        self.s = s
        self.recoveryId = recoveryId
    }

    public func toDer(withRecoveryId: Bool = false) -> Data {
        let hexadecimal = self._toString()
        let encodedSequence = BinaryAscii.dataFromHex(hexadecimal)
        if !withRecoveryId {
            return encodedSequence
        }
        var result = Data([UInt8(27 + (self.recoveryId ?? 0))])
        result.append(encodedSequence)
        return result
    }

    public static func fromDer(_ data: Data, recoveryByte: Bool = false) throws -> Signature {
        var recoveryId: Int? = nil
        var data = data
        if recoveryByte {
            guard data.count > 1, let first = data.first, (27...30).contains(first) else {
                throw Error.parserError("Invalid recovery byte in signature")
            }
            recoveryId = Int(first) - 27
            data = data.subdata(in: 1..<data.count)
        }
        // A valid signature is under 150 bytes; the cap keeps hostile input cheap to reject
        guard data.count <= 256 else {
            throw Error.parserError("Signature is too long")
        }
        var hexadecimal = BinaryAscii.hexFromData(data)
        return try _fromString(string: &hexadecimal, recoveryId: recoveryId)
    }

    public func toBase64(withRecoveryId: Bool = false) -> String {
        return BinaryAscii.base64FromData(self.toDer(withRecoveryId: withRecoveryId))
    }

    public static func fromBase64(_ string: String, recoveryByte: Bool = false) throws -> Signature {
        let der = try BinaryAscii.dataFromBase64(string)
        return try fromDer(der, recoveryByte: recoveryByte)
    }

    func _toString() -> String {
        return Der.encodeConstructed(
            Der.encodeInteger(self.r),
            Der.encodeInteger(self.s)
        )
    }

    static func _fromString(string: inout String, recoveryId: Int? = nil) throws -> Signature {
        guard let parsed = try Der.parse(&string).first as? [Any],
              parsed.count >= 2,
              let r = parsed[0] as? BigInt,
              let s = parsed[1] as? BigInt else {
            throw Error.parserError("Signature is not a DER sequence of two integers")
        }
        return Signature(r, s, recoveryId: recoveryId)
    }
}
