import Foundation

typealias UByte = UInt8
typealias UShort = UInt16

enum Constant {
    case placeholder
    case utf8(String)
    case integer(Int32)
    case float(Float)
    case long(Int64)
    case double(Double)
    case classRef(UShort)
    case stringRef(UShort)
    case fieldRef(UShort, UShort)
    case methodRef(UShort, UShort)
    case interfaceMethodRef(UShort, UShort)
    case nameAndType(UShort, UShort)
    case methodHandle(UByte, UShort)
    case methodType(UShort)
    case dynamic(UShort, UShort)
    case invokeDynamic(UShort, UShort)
    case module(UShort)
    case package(UShort)
}

struct AccessFlags {
    static let PUBLIC: UShort = 0x0001
    static let PRIVATE: UShort = 0x0002
    static let PROTECTED: UShort = 0x0004
    static let STATIC: UShort = 0x0008
    static let FINAL: UShort = 0x0010
    static let SYNCHRONIZED: UShort = 0x0020
    static let NATIVE: UShort = 0x0100
    static let INTERFACE: UShort = 0x0200
    static let ABSTRACT: UShort = 0x0400
}
