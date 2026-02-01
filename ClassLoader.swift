import Foundation

// MARK: - Class Loader Hierarchy

/// Bootstrap class loader - loads core Java classes
class BootstrapClassLoader {
    private var loadedClasses: [String: JavaClass] = [:]
    private var classpath: [URL] = []
    private var jarParsers: [JARFileParser] = []
    
    init() {
        // Register fundamental classes
        registerPrimitiveTypes()
    }
    
    private func registerPrimitiveTypes() {
        // Create wrapper classes for primitives
        let primitives = ["int", "long", "float", "double", "boolean", "char", "byte", "short", "void"]
        for prim in primitives {
            loadedClasses[prim] = JavaClass(name: prim)
        }
    }
    
    func registerClass(_ javaClass: JavaClass) {
        loadedClasses[javaClass.name] = javaClass
    }
    
    func loadClass(_ name: String) -> JavaClass? {
        // Check already loaded
        if let loadedClass = loadedClasses[name] {
            return loadedClass
        }
        
        // Try to load from JAR files
        let className = name.replacingOccurrences(of: ".", with: "/") + ".class"
        for jar in jarParsers {
            if let classData = try? jar.extractClass(named: className) {
                if let javaClass = try? ClassFileParser.parse(classData, name: name) {
                    loadedClasses[name] = javaClass
                    return javaClass
                }
            }
        }
        
        // Try to load from classpath
        for url in classpath {
            let classURL = url.appendingPathComponent(className)
            if let classData = try? Data(contentsOf: classURL) {
                if let javaClass = try? ClassFileParser.parse(classData, name: name) {
                    loadedClasses[name] = javaClass
                    return javaClass
                }
            }
        }
        
        return nil
    }
    
    func loadJAR(_ jar: JARFileParser) async {
        jarParsers.append(jar)
    }
    
    func addClasspath(_ url: URL) {
        classpath.append(url)
    }
    
    func isLoaded(_ name: String) -> Bool {
        return loadedClasses[name] != nil
    }
    
    func getAllLoadedClasses() -> [String: JavaClass] {
        return loadedClasses
    }
}

// MARK: - Complete Class File Parser

/// Parses Java .class files according to JVM Specification
class ClassFileParser {
    
    static func parse(_ data: Data, name: String) throws -> JavaClass {
        var parser = ClassFileParserState(data: data)
        return try parser.parse(name: name)
    }
}

private struct ClassFileParserState {
    let data: Data
    var offset: Int = 0
    var constants: [Constant] = [.placeholder]
    
    init(data: Data) {
        self.data = data
    }
    
    mutating func parse(name: String) throws -> JavaClass {
        // Magic number
        let magic = try readU4()
        guard magic == 0xCAFEBABE else {
            throw JVMError.invalidBytecode
        }
        
        // Version
        let minorVersion = try readU2()
        let majorVersion = try readU2()
        // print("[ClassParser] Version: \(majorVersion).\(minorVersion)")
        
        // Constant pool
        let constantPoolCount = try readU2()
        try parseConstantPool(count: Int(constantPoolCount))
        
        // Access flags
        let accessFlags = try readU2()
        
        // This class
        let thisClassIndex = try readU2()
        let thisClassName = resolveClassName(Int(thisClassIndex))
        
        // Super class
        let superClassIndex = try readU2()
        let superClassName = superClassIndex > 0 ? resolveClassName(Int(superClassIndex)) : nil
        
        // Create class
        let javaClass = JavaClass(name: thisClassName ?? name)
        javaClass.constants = self.constants
        
        // Interfaces
        let interfacesCount = try readU2()
        for _ in 0..<interfacesCount {
            _ = try readU2() // interface index
        }
        
        // Fields
        let fieldsCount = try readU2()
        for _ in 0..<fieldsCount {
            if let field = try parseField() {
                javaClass.addField(field)
            }
        }
        
        // Methods
        let methodsCount = try readU2()
        for _ in 0..<methodsCount {
            if let method = try parseMethod(javaClass: javaClass) {
                javaClass.addMethod(method)
            }
        }
        
        // Attributes
        let attributesCount = try readU2()
        for _ in 0..<attributesCount {
            try skipAttribute()
        }
        
        return javaClass
    }
    
    mutating func parseConstantPool(count: Int) throws {
        var i = 1
        while i < count {
            let tag = try readU1()
            
            switch tag {
            case 1: // CONSTANT_Utf8
                let length = try readU2()
                let bytes = try readBytes(Int(length))
                let str = String(data: Data(bytes), encoding: .utf8) ?? ""
                constants.append(.utf8(str))
                
            case 3: // CONSTANT_Integer
                let value = try readU4()
                constants.append(.integer(Int32(bitPattern: value)))
                
            case 4: // CONSTANT_Float
                let bits = try readU4()
                let value = Float(bitPattern: bits)
                constants.append(.float(value))
                
            case 5: // CONSTANT_Long
                let high = try readU4()
                let low = try readU4()
                let value = Int64(high) << 32 | Int64(low)
                constants.append(.long(value))
                constants.append(.placeholder) // Long takes 2 slots
                i += 1
                
            case 6: // CONSTANT_Double
                let high = try readU4()
                let low = try readU4()
                let bits = UInt64(high) << 32 | UInt64(low)
                let value = Double(bitPattern: bits)
                constants.append(.double(value))
                constants.append(.placeholder) // Double takes 2 slots
                i += 1
                
            case 7: // CONSTANT_Class
                let nameIndex = try readU2()
                constants.append(.classRef(nameIndex))
                
            case 8: // CONSTANT_String
                let stringIndex = try readU2()
                constants.append(.stringRef(stringIndex))
                
            case 9: // CONSTANT_Fieldref
                let classIndex = try readU2()
                let nameAndTypeIndex = try readU2()
                constants.append(.fieldRef(classIndex, nameAndTypeIndex))
                
            case 10: // CONSTANT_Methodref
                let classIndex = try readU2()
                let nameAndTypeIndex = try readU2()
                constants.append(.methodRef(classIndex, nameAndTypeIndex))
                
            case 11: // CONSTANT_InterfaceMethodref
                let classIndex = try readU2()
                let nameAndTypeIndex = try readU2()
                constants.append(.interfaceMethodRef(classIndex, nameAndTypeIndex))
                
            case 12: // CONSTANT_NameAndType
                let nameIndex = try readU2()
                let descriptorIndex = try readU2()
                constants.append(.nameAndType(nameIndex, descriptorIndex))
                
            case 15: // CONSTANT_MethodHandle
                let referenceKind = try readU1()
                let referenceIndex = try readU2()
                constants.append(.methodHandle(referenceKind, referenceIndex))
                
            case 16: // CONSTANT_MethodType
                let descriptorIndex = try readU2()
                constants.append(.methodType(descriptorIndex))
                
            case 17: // CONSTANT_Dynamic
                let bootstrapMethodAttrIndex = try readU2()
                let nameAndTypeIndex = try readU2()
                constants.append(.dynamic(bootstrapMethodAttrIndex, nameAndTypeIndex))
                
            case 18: // CONSTANT_InvokeDynamic
                let bootstrapMethodAttrIndex = try readU2()
                let nameAndTypeIndex = try readU2()
                constants.append(.invokeDynamic(bootstrapMethodAttrIndex, nameAndTypeIndex))
                
            case 19: // CONSTANT_Module
                let nameIndex = try readU2()
                constants.append(.module(nameIndex))
                
            case 20: // CONSTANT_Package
                let nameIndex = try readU2()
                constants.append(.package(nameIndex))
                
            default:
                throw JVMError.invalidBytecode
            }
            
            i += 1
        }
    }
    
    mutating func parseField() throws -> JavaField? {
        let accessFlags = try readU2()
        let nameIndex = try readU2()
        let descriptorIndex = try readU2()
        
        let name = resolveUtf8(Int(nameIndex)) ?? "unknown"
        let descriptor = resolveUtf8(Int(descriptorIndex)) ?? ""
        
        // Skip attributes
        let attributesCount = try readU2()
        for _ in 0..<attributesCount {
            try skipAttribute()
        }
        
        return JavaField(name: name, descriptor: descriptor, access: accessFlags)
    }
    
    mutating func parseMethod(javaClass: JavaClass) throws -> JavaMethod? {
        let accessFlags = try readU2()
        let nameIndex = try readU2()
        let descriptorIndex = try readU2()
        
        let name = resolveUtf8(Int(nameIndex)) ?? "unknown"
        let descriptor = resolveUtf8(Int(descriptorIndex)) ?? ""
        
        var code: [UByte] = []
        var maxStack: UShort = 16
        var maxLocals: UShort = 16
        var exceptionTable: [UShort] = []
        
        // Parse attributes
        let attributesCount = try readU2()
        for _ in 0..<attributesCount {
            let attrNameIndex = try readU2()
            let attrLength = try readU4()
            
            let attrName = resolveUtf8(Int(attrNameIndex))
            
            if attrName == "Code" {
                maxStack = try readU2()
                maxLocals = try readU2()
                let codeLength = try readU4()
                code = try readBytes(Int(codeLength))
                
                // Exception table
                let exceptionTableLength = try readU2()
                for _ in 0..<exceptionTableLength {
                    exceptionTable.append(try readU2()) // start_pc
                    _ = try readU2() // end_pc
                    _ = try readU2() // handler_pc
                    _ = try readU2() // catch_type
                }
                
                // Code attributes (skip)
                let codeAttributesCount = try readU2()
                for _ in 0..<codeAttributesCount {
                    try skipAttribute()
                }
            } else {
                // Skip unknown attribute
                _ = try readBytes(Int(attrLength))
            }
        }
        
        let isStatic = (accessFlags & AccessFlags.STATIC) != 0
        
        return JavaMethod(
            name: name,
            descriptor: descriptor,
            access: accessFlags,
            code: code,
            maxStack: maxStack,
            maxLocals: maxLocals,
            isStatic: isStatic,
            javaClass: javaClass
        )
    }
    
    mutating func skipAttribute() throws {
        _ = try readU2() // name index
        let length = try readU4()
        _ = try readBytes(Int(length))
    }
    
    // MARK: - Constant Pool Resolution
    
    func resolveUtf8(_ index: Int) -> String? {
        guard index > 0 && index < constants.count else { return nil }
        if case .utf8(let str) = constants[index] {
            return str
        }
        return nil
    }
    
    func resolveClassName(_ index: Int) -> String? {
        guard index > 0 && index < constants.count else { return nil }
        if case .classRef(let nameIndex) = constants[index] {
            return resolveUtf8(Int(nameIndex))
        }
        return nil
    }
    
    // MARK: - Binary Reading
    
    mutating func readU1() throws -> UByte {
        guard offset < data.count else { throw JVMError.invalidBytecode }
        let value = data[offset]
        offset += 1
        return value
    }
    
    mutating func readU2() throws -> UShort {
        guard offset + 1 < data.count else { throw JVMError.invalidBytecode }
        let value = UShort(data[offset]) << 8 | UShort(data[offset + 1])
        offset += 2
        return value
    }
    
    mutating func readU4() throws -> UInt32 {
        guard offset + 3 < data.count else { throw JVMError.invalidBytecode }
        let value = UInt32(data[offset]) << 24 | UInt32(data[offset + 1]) << 16 |
                    UInt32(data[offset + 2]) << 8 | UInt32(data[offset + 3])
        offset += 4
        return value
    }
    
    mutating func readBytes(_ count: Int) throws -> [UByte] {
        guard offset + count <= data.count else { throw JVMError.invalidBytecode }
        let bytes = Array(data[offset..<(offset + count)])
        offset += count
        return bytes
    }
}

// MARK: - JVM Errors

enum JVMError: Error {
    case classNotFound(String)
    case methodNotFound(String)
    case fieldNotFound(String)
    case invalidBytecode
    case stackOverflow
    case heapOverflow
    case nullPointerException
    case arrayIndexOutOfBounds
    case arithmeticException
    case zipError(String)
    case unsupportedOperation(String)
}
