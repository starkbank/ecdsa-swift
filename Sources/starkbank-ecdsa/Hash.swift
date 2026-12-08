import Foundation
import CommonCrypto


public protocol Hash {
    var digestLength: Int { get }
    func digest(_ string: String) -> Data
    func digest(_ data: Data) -> Data
    /// HMAC of `message` under `key`, built on this hash. RFC 6979 nonce derivation needs it to match `digestLength`.
    func hmac(key: Data, message: Data) -> Data
}

public class Sha256: Hash {

    public var digestLength: Int { return Int(CC_SHA256_DIGEST_LENGTH) }

    public init() {}

    public func digest(_ string: String) -> Data {
        let data = string.data(using: .utf8)!
        return digest(data)
    }

    public func digest(_ data: Data) -> Data {
        let length = Int(CC_SHA256_DIGEST_LENGTH)
        var hash = [UInt8](repeating: 0, count: length)
        data.withUnsafeBytes { (ptr: UnsafeRawBufferPointer) in
            _ = CC_SHA256(ptr.baseAddress, UInt32(data.count), &hash)
        }
        return Data(hash)
    }

    public func hmac(key: Data, message: Data) -> Data {
        return _ccHmac(algorithm: CCHmacAlgorithm(kCCHmacAlgSHA256), length: Int(CC_SHA256_DIGEST_LENGTH), key: key, message: message)
    }
}

public class Sha384: Hash {

    public var digestLength: Int { return Int(CC_SHA384_DIGEST_LENGTH) }

    public init() {}

    public func digest(_ string: String) -> Data {
        let data = string.data(using: .utf8)!
        return digest(data)
    }

    public func digest(_ data: Data) -> Data {
        let length = Int(CC_SHA384_DIGEST_LENGTH)
        var hash = [UInt8](repeating: 0, count: length)
        data.withUnsafeBytes { (ptr: UnsafeRawBufferPointer) in
            _ = CC_SHA384(ptr.baseAddress, UInt32(data.count), &hash)
        }
        return Data(hash)
    }

    public func hmac(key: Data, message: Data) -> Data {
        return _ccHmac(algorithm: CCHmacAlgorithm(kCCHmacAlgSHA384), length: Int(CC_SHA384_DIGEST_LENGTH), key: key, message: message)
    }
}

public class Sha512: Hash {

    public var digestLength: Int { return Int(CC_SHA512_DIGEST_LENGTH) }

    public init() {}

    public func digest(_ string: String) -> Data {
        let data = string.data(using: .utf8)!
        return digest(data)
    }

    public func digest(_ data: Data) -> Data {
        let length = Int(CC_SHA512_DIGEST_LENGTH)
        var hash = [UInt8](repeating: 0, count: length)
        data.withUnsafeBytes { (ptr: UnsafeRawBufferPointer) in
            _ = CC_SHA512(ptr.baseAddress, UInt32(data.count), &hash)
        }
        return Data(hash)
    }

    public func hmac(key: Data, message: Data) -> Data {
        return _ccHmac(algorithm: CCHmacAlgorithm(kCCHmacAlgSHA512), length: Int(CC_SHA512_DIGEST_LENGTH), key: key, message: message)
    }
}

private func _ccHmac(algorithm: CCHmacAlgorithm, length: Int, key: Data, message: Data) -> Data {
    var result = [UInt8](repeating: 0, count: length)
    key.withUnsafeBytes { keyPtr in
        message.withUnsafeBytes { messagePtr in
            CCHmac(
                algorithm,
                keyPtr.baseAddress, key.count,
                messagePtr.baseAddress, message.count,
                &result
            )
        }
    }
    return Data(result)
}
