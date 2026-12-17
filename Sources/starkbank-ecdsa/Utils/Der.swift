//
//  Der.swift
//
//
//  Created by Paulo Pereira on 25/04/21.
//

import Foundation
import BigInt

let integer = "integer"
let bitString = "bitString"
let octetString = "octetString"
let null = "null"
let object = "object"
let printableString = "printableString"
let utcTime = "utcTime"
let sequence = "sequence"
let set = "set"
let oidContainer = "oidContainer"
let publicKeyPointContainer = "publicKeyPointContainer"

enum typeToHexTag: String {
    case integer = "02"
    case bitString = "03"
    case octetString = "04"
    case null = "05"
    case object = "06"
    case printableString = "13"
    case utcTime = "17"
    case sequence = "30"
    case set = "31"
    case oidContainer = "a0"
    case publicKeyPointContainer = "a1"
}

let hexTagtoType = [
    "02": integer,
    "03": bitString,
    "04": octetString,
    "05": null,
    "06": object,
    "13": printableString,
    "17": utcTime,
    "30": sequence,
    "31": set,
    "a0": oidContainer,
    "a1": publicKeyPointContainer,
]

public class Der {
    
    public static func encodeConstructed(_ encodedValues: String...) -> String {
        return encodeSequence(encodedValues.joined(separator: ""))
    }
        
    internal static func encodeInteger(_ number: BigInt) -> String {
        var hexadecimal = BinaryAscii.hexFromInt(abs(number))
        if (number < 0) {
            let bitCount = 4 * hexadecimal.count
            let twosComplement = (BigInt(1) << bitCount) + number
            return BinaryAscii.hexFromInt(twosComplement)
        }
        let bits = BinaryAscii.bitsFromHex(String(hexadecimal.prefix(1)))
        if (bits.prefix(1) == "1") {
            hexadecimal = "00" + hexadecimal
        }
        return addPrefix(typeToHexTag.integer.rawValue, hexadecimal)
    }
    
    internal static func encodeObject(_ oid: Array<Int>) -> String {
        let hexadecimal = Oid.oidToHex(oid)
        return addPrefix(typeToHexTag.object.rawValue, hexadecimal)
    }
    
    internal static func encodeSequence(_ sequence: String) -> String {
        return addPrefix(typeToHexTag.sequence.rawValue, sequence)
    }
    
    internal static func encodeBitString(_ bitString: String) -> String {
        return addPrefix(typeToHexTag.bitString.rawValue, bitString)
    }
    
    internal static func encodePublicKeyPointContainer(_ publicKeyPoint: String) -> String {
        return addPrefix(typeToHexTag.publicKeyPointContainer.rawValue, publicKeyPoint)
    }
    
    internal static func encodeOctetString(_ string: String) -> String {
        return addPrefix(typeToHexTag.octetString.rawValue, string)
    }
    
    internal static func encodeOidContainer(_ string: String) -> String {
        return addPrefix(typeToHexTag.oidContainer.rawValue, string)
    }
    
    internal static func addPrefix(_ tag: String, _ data: String) -> String {
        return String(format: "%@%@%@", tag, generateLengthBytes(hexadecimal: data), data)
    }
    
    /// Parses every sibling element of `hexadecimal` and consumes it. Iterative over siblings,
    /// with nesting capped at `maxDepth`, so hostile input cannot exhaust the stack.
    static func parse(_ hexadecimal: inout String) throws -> Array<Any> {
        let chars = Array(hexadecimal.utf8)
        hexadecimal = ""
        return try parseItems(chars, from: 0, to: chars.count, depth: 1)
    }

    private static let maxDepth = 8

    private static func parseItems(_ chars: [UInt8], from: Int, to: Int, depth: Int) throws -> Array<Any> {
        var items: Array<Any> = []
        var position = from
        while position < to {
            guard to - position >= 4 else {
                throw Error.parserError("missing bytes in DER parse")
            }
            let typeByte = String(decoding: chars[position..<position + 2], as: UTF8.self)
            let (length, lengthBytes) = try readLengthBytes(chars, from: position + 2, to: to)
            let contentStart = position + 2 + lengthBytes
            let contentEnd = contentStart + length
            position = contentEnd

            let tagData = getTagData(typeByte)
            if (tagData["isConstructed"] as! Bool) {
                guard depth < maxDepth else {
                    throw Error.parserError("DER nesting is too deep")
                }
                items.append(try parseItems(chars, from: contentStart, to: contentEnd, depth: depth + 1))
                continue
            }
            let content = String(decoding: chars[contentStart..<contentEnd], as: UTF8.self)
            switch tagData["type"]! as! String {
            case null:
                items.append(parseNull(content))
            case object:
                items.append(try parseOid(content))
            case utcTime:
                items.append(try parseTime(content))
            case integer:
                items.append(try parseInteger(content))
            case printableString:
                items.append(try parseString(content))
            default:
                items.append(content)
            }
        }
        return items
    }

    private static func parseOid(_ hexadecimal: String) throws -> [Int] {
        guard hexadecimal.count >= 2 else {
            throw Error.parserError("empty object identifier in DER parse")
        }
        return Oid.oidFromHex(hexadecimal)
    }

    private static func parseTime(_ hexadecimal: String) throws -> Date {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyMMddHHmmssZ"
        return dateFormatter.date(from: try parseString(hexadecimal)) ?? Date()
    }

    private static func parseString(_ hexadecimal: String) throws -> String {
        guard let string = String(data: BinaryAscii.dataFromHex(hexadecimal), encoding: .utf8) else {
            throw Error.parserError("invalid string in DER parse")
        }
        return string
    }

    private static func parseNull(_ content: String) -> String {
        return ""
    }

    private static func parseInteger(_ hexadecimal: String) throws -> BigInt {
        let integer = try BinaryAscii.intFromHex(hexadecimal)
        let bits = BinaryAscii.bitsFromHex(String(hexadecimal.prefix(1)))
        if (String(bits.prefix(1)) == "0") {
            return BigInt(integer)
        }
        let bitCount = 4 * hexadecimal.count
        return integer - (BigInt(1) << bitCount)
    }

    /// Returns (content length, length-field size), both in hexadecimal characters,
    /// after checking that the announced content fits before `to`.
    private static func readLengthBytes(_ chars: [UInt8], from: Int, to: Int) throws -> (Int, Int) {
        guard to - from >= 2 else {
            throw Error.parserError("missing length in DER parse")
        }
        let lengthIndicator = Int(try BinaryAscii.intFromHex(hexString(chars, from, from + 2)))
        var lengthBytes = 2
        var length = BigInt(lengthIndicator)
        if (lengthIndicator >= 128) { // first bit set: long form
            let lengthLength = lengthIndicator - 128
            if (lengthLength == 0) {
                throw Error.parserError("indefinite length encoding located in DER")
            }
            guard lengthLength <= 8 else {
                throw Error.parserError("DER length field is too long")
            }
            lengthBytes += 2 * lengthLength
            guard to - from >= lengthBytes else {
                throw Error.parserError("missing bytes in DER parse")
            }
            length = try BinaryAscii.intFromHex(hexString(chars, from + 2, from + lengthBytes))
        }
        guard length * 2 <= BigInt(to - from - lengthBytes) else {
            throw Error.parserError("missing bytes in DER parse")
        }
        return (Int(length) * 2, lengthBytes)
    }

    private static func hexString(_ chars: [UInt8], _ start: Int, _ end: Int) -> String {
        return String(decoding: chars[start..<end], as: UTF8.self)
    }

    private static func generateLengthBytes(hexadecimal: String) -> String {
        let size = hexadecimal.count / 2
        let length = BinaryAscii.hexFromInt(BigInt(size))
        if size < 128 {
            return StringHelper.zfill(length, 2)
        }
        let lengthLength = 128 + length.count / 2
        return BinaryAscii.hexFromInt(BigInt(lengthLength)) + length
    }
    
    private static func getTagData(_ tag: String) -> Dictionary<String, AnyObject> {
        let bits = BinaryAscii.bitsFromHex(tag)
        let bit8 = bits[bits.index(bits.startIndex, offsetBy: 0)]
        let bit7 = bits[bits.index(bits.startIndex, offsetBy: 1)]
        let bit6 = bits[bits.index(bits.startIndex, offsetBy: 2)]
        
        var tagClass: String
        switch (bit8, bit7) {
        case ("0", "0"):
            tagClass = "universal"
        case ("0", "1"):
            tagClass = "application"
        case ("1", "0"):
            tagClass = "context-specific"
        case ("1", "1"):
            tagClass = "private"
        default:
            tagClass = ""
        }
        
        let isConstructed = bit6 == "1"
        
        let type = hexTagtoType[tag]
        
        return [
            "class": tagClass as AnyObject,
            "isConstructed": isConstructed as AnyObject,
            "type": type != nil ? type as AnyObject : "None" as AnyObject
        ]
    }
}
