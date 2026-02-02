import Foundation

// MARK: - Java Value (Stack/Local Variable)

/// Represents a value in the JVM - can be stored on the stack or in local variables
enum JavaValue: Equatable {
    case int(Int)
    case long(Int64)
    case float(Float)
    case double(Double)
    case reference(ObjectRef)
    case array([JavaValue])
    case string(String)
    case nullValue
    
    var isNull: Bool {
        if case .nullValue = self { return true }
        if case .reference(let ref) = self { return ref == 0 }
        return false
    }
    
    var int: Int? {
        switch self {
        case .int(let v): return v
        case .long(let v): return Int(v)
        case .float(let v): return Int(v)
        case .double(let v): return Int(v)
        default: return nil
        }

    }
    
    var asLong: Int64? {
        switch self {
        case .long(let v): return v
        case .int(let v): return Int64(v)
        case .float(let v): return Int64(v)
        case .double(let v): return Int64(v)
        default: return nil
        }
    }
    
    var asObjectRef: ObjectRef? {
        switch self {
        case .reference(let ref): return ref
        default: return nil
        }
    }
    
    var asFloat: Float? {
        switch self {
        case .float(let v): return v
        case .int(let v): return Float(v)
        case .double(let v): return Float(v)
        default: return nil
        }
    }
    
    var asDouble: Double? {
        switch self {
        case .double(let v): return v
        case .float(let v): return Double(v)
        case .int(let v): return Double(v)
        case .long(let v): return Double(v)
        default: return nil
        }
    }
    
    func add(_ other: JavaValue) -> JavaValue {
        switch (self, other) {
        case (.int(let a), .int(let b)): return .int(a &+ b)
        case (.long(let a), .long(let b)): return .long(a &+ b)
        case (.float(let a), .float(let b)): return .float(a + b)
        case (.double(let a), .double(let b)): return .double(a + b)
        default: return .int(0)
        }
    }
    
    func subtract(_ other: JavaValue) -> JavaValue {
        switch (self, other) {
        case (.int(let a), .int(let b)): return .int(a &- b)
        case (.long(let a), .long(let b)): return .long(a &- b)
        case (.float(let a), .float(let b)): return .float(a - b)
        case (.double(let a), .double(let b)): return .double(a - b)
        default: return .int(0)
        }
    }
    
    func multiply(_ other: JavaValue) -> JavaValue {
        switch (self, other) {
        case (.int(let a), .int(let b)): return .int(a &* b)
        case (.long(let a), .long(let b)): return .long(a &* b)
        case (.float(let a), .float(let b)): return .float(a * b)
        case (.double(let a), .double(let b)): return .double(a * b)
        default: return .int(0)
        }
    }
    
    func divide(_ other: JavaValue) -> JavaValue {
        switch (self, other) {
        case (.int(let a), .int(let b)): return .int(b != 0 ? a / b : 0)
        case (.long(let a), .long(let b)): return .long(b != 0 ? a / b : 0)
        case (.float(let a), .float(let b)): return .float(a / b)
        case (.double(let a), .double(let b)): return .double(a / b)
        default: return .int(0)
        }
    }
    
    func equals(_ other: JavaValue) -> Bool {
        switch (self, other) {
        case (.int(let a), .int(let b)): return a == b
        case (.long(let a), .long(let b)): return a == b
        case (.float(let a), .float(let b)): return a == b
        case (.double(let a), .double(let b)): return a == b
        case (.reference(let a), .reference(let b)): return a == b
        case (.string(let a), .string(let b)): return a == b
        case (.nullValue, .nullValue): return true
        default: return false
        }
    }
}

// MARK: - Object Reference

typealias ObjectRef = Int

// MARK: - Heap

/// JVM Heap - stores all objects and arrays
class Heap {
    private var objects: [ObjectRef: HeapObject] = [:]
    private var nextRef: ObjectRef = 1
    private let maxSize: Int
    private var allocatedBytes: Int = 0
    
    init(size: Int = 256 * 1024 * 1024) { // 256MB default
        self.maxSize = size
    }
    
    /// Allocate a new object
    func allocateObject(javaClass: JavaClass) -> ObjectRef {
        let ref = nextRef
        nextRef += 1
        
        let obj = HeapObject(
            ref: ref,
            javaClass: javaClass,
            fields: [:]
        )
        objects[ref] = obj
        allocatedBytes += 64 // Approximate size
        
        return ref
    }
    
    /// Allocate a new array
    func allocateArray(type: String, size: Int) -> ObjectRef {
        let ref = nextRef
        nextRef += 1
        
        let defaultValue: JavaValue
        switch type {
        case "I", "B", "S", "C", "Z": defaultValue = .int(0)
        case "J": defaultValue = .long(0)
        case "F": defaultValue = .float(0)
        case "D": defaultValue = .double(0)
        default: defaultValue = .nullValue
        }
        
        let arrayObj = HeapObject(
            ref: ref,
            javaClass: nil,
            fields: [:],
            arrayElements: Array(repeating: defaultValue, count: size),
            arrayType: type
        )
        objects[ref] = arrayObj
        allocatedBytes += size * 8 // Approximate
        
        return ref
    }
    
    /// Get object by reference
    func getObject(_ ref: ObjectRef) -> HeapObject? {
        return objects[ref]
    }
    
    /// Get field value
    func getField(_ ref: ObjectRef, name: String) -> JavaValue? {
        return objects[ref]?.fields[name]
    }
    
    /// Set field value
    func setField(_ ref: ObjectRef, name: String, value: JavaValue) {
        objects[ref]?.fields[name] = value
    }
    
    /// Get array element
    func getArrayElement(_ ref: ObjectRef, index: Int) -> JavaValue? {
        guard let obj = objects[ref],
              let elements = obj.arrayElements,
              index >= 0 && index < elements.count else { return nil }
        return elements[index]
    }
    
    /// Set array element
    func setArrayElement(_ ref: ObjectRef, index: Int, value: JavaValue) {
        guard var obj = objects[ref],
              var elements = obj.arrayElements,
              index >= 0 && index < elements.count else { return }
        elements[index] = value
        obj.arrayElements = elements
        objects[ref] = obj
    }
    
    /// Get array length
    func getArrayLength(_ ref: ObjectRef) -> Int {
        return objects[ref]?.arrayElements?.count ?? 0
    }
    
    var usedMemory: Int { allocatedBytes }
    var totalMemory: Int { maxSize }
    var freeMemory: Int { maxSize - allocatedBytes }
    var objectCount: Int { objects.count }
    
    /// Simple GC - mark and sweep (simplified)
    func gc(roots: Set<ObjectRef>) {
        // Mark phase
        var marked = Set<ObjectRef>()
        var workList = Array(roots)
        
        while !workList.isEmpty {
            let ref = workList.removeLast()
            if marked.contains(ref) { continue }
            marked.insert(ref)
            
            if let obj = objects[ref] {
                for value in obj.fields.values {
                    if case .reference(let childRef) = value, childRef > 0 {
                        workList.append(childRef)
                    }
                }
                if let elements = obj.arrayElements {
                    for value in elements {
                        if case .reference(let childRef) = value, childRef > 0 {
                            workList.append(childRef)
                        }
                    }
                }
            }
        }
        
        // Sweep phase
        let beforeCount = objects.count
        objects = objects.filter { marked.contains($0.key) }
        let afterCount = objects.count
        
        if beforeCount > afterCount {
            print("[GC] Collected \(beforeCount - afterCount) objects")
        }
    }
}

// MARK: - Heap Object

struct HeapObject {
    let ref: ObjectRef
    let javaClass: JavaClass?
    var fields: [String: JavaValue]
    var arrayElements: [JavaValue]?
    var arrayType: String?
    
    init(ref: ObjectRef, javaClass: JavaClass?, fields: [String: JavaValue], arrayElements: [JavaValue]? = nil, arrayType: String? = nil) {
        self.ref = ref
        self.javaClass = javaClass
        self.fields = fields
        self.arrayElements = arrayElements
        self.arrayType = arrayType
    }
}

// MARK: - Runtime

/// JVM Runtime environment
class Runtime {
    let heap: Heap
    var bootstrapClassLoader: BootstrapClassLoader?
    var methodArea: MethodArea?
    var staticFields: [String: [String: JavaValue]] = [:]
    var stringPool: [String: ObjectRef] = [:]
    
    init(heap: Heap) {
        self.heap = heap
    }
    
    /// Get or create interned string
    func internString(_ str: String) -> ObjectRef {
        if let existing = stringPool[str] {
            return existing
        }
        
        // Create string object
        if let stringClass = bootstrapClassLoader?.loadClass("java/lang/String") {
            let ref = heap.allocateObject(javaClass: stringClass)
            heap.setField(ref, name: "value", value: .string(str))
            stringPool[str] = ref
            return ref
        }
        
        return 0
    }
    
    /// Get static field
    func getStaticField(className: String, fieldName: String) -> JavaValue? {
        return staticFields[className]?[fieldName]
    }
    
    /// Set static field
    func setStaticField(className: String, fieldName: String, value: JavaValue) {
        if staticFields[className] == nil {
            staticFields[className] = [:]
        }
        staticFields[className]?[fieldName] = value
    }
    
    /// Initialize class statics
    func initializeClass(_ javaClass: JavaClass) {
        let className = javaClass.name
        guard staticFields[className] == nil else { return }
        
        staticFields[className] = [:]
        
        for field in javaClass.fields {
            if (field.access & AccessFlags.STATIC) != 0 {
                let defaultValue: JavaValue
                switch field.descriptor.first {
                case "I", "B", "S", "C", "Z": defaultValue = .int(0)
                case "J": defaultValue = .long(0)
                case "F": defaultValue = .float(0)
                case "D": defaultValue = .double(0)
                default: defaultValue = .nullValue
                }
                staticFields[className]?[field.name] = defaultValue
            }
        }
        
        // Run <clinit> if exists
        if let clinit = javaClass.findMethod(name: "<clinit>", descriptor: "()V") {
            // Would execute clinit here
        }
    }
}

// MARK: - Method Area

/// Method Area - stores class metadata
class MethodArea {
    private var classes: [String: JavaClass] = [:]
    
    func addClass(_ javaClass: JavaClass) {
        classes[javaClass.name] = javaClass
    }
    
    func getClass(_ name: String) -> JavaClass? {
        return classes[name]
    }
    
    func hasClass(_ name: String) -> Bool {
        return classes[name] != nil
    }
}

// MARK: - JNI Interface (Simplified)

/// Simplified JNI interface for native method calls
class JNIInterface {
    weak var runtime: Runtime?
    private var nativeMethods: [String: ([JavaValue]) -> JavaValue] = [:]
    
    init(runtime: Runtime) {
        self.runtime = runtime
        registerNativeMethods()
    }
    
    private func registerNativeMethods() {
        // System.currentTimeMillis
        nativeMethods["java/lang/System.currentTimeMillis:()J"] = { _ in
            return .long(Int64(Date().timeIntervalSince1970 * 1000))
        }
        
        // System.nanoTime
        nativeMethods["java/lang/System.nanoTime:()J"] = { _ in
            return .long(Int64(DispatchTime.now().uptimeNanoseconds))
        }
        
        // System.arraycopy
        nativeMethods["java/lang/System.arraycopy:(Ljava/lang/Object;ILjava/lang/Object;II)V"] = { [weak self] args in
            guard args.count >= 5,
                  case .reference(let srcRef) = args[0],
                  case .int(let srcPos) = args[1],
                  case .reference(let destRef) = args[2],
                  case .int(let destPos) = args[3],
                  case .int(let length) = args[4],
                  let heap = self?.runtime?.heap else {
                return .nullValue
            }
            
            for i in 0..<length {
                if let value = heap.getArrayElement(srcRef, index: srcPos + i) {
                    heap.setArrayElement(destRef, index: destPos + i, value: value)
                }
            }
            return .int(0)
        }
        
        // Object.hashCode
        nativeMethods["java/lang/Object.hashCode:()I"] = { args in
            if case .reference(let ref) = args.first {
                return .int(ref)
            }
            return .int(0)
        }
        
        // Math.random
        nativeMethods["java/lang/Math.random:()D"] = { _ in
            return .double(Double.random(in: 0..<1))
        }
        
        // Math.sqrt
        nativeMethods["java/lang/Math.sqrt:(D)D"] = { args in
            if case .double(let d) = args.first {
                return .double(sqrt(d))
            }
            return .double(0)
        }
        
        // Math.abs
        nativeMethods["java/lang/Math.abs:(I)I"] = { args in
            if case .int(let i) = args.first {
                return .int(abs(i))
            }
            return .int(0)
        }
        
        // Math.abs (double)
        nativeMethods["java/lang/Math.abs:(D)D"] = { args in
            if case .double(let d) = args.first {
                return .double(abs(d))
            }
            return .double(0)
        }
        
        // Math.max
        nativeMethods["java/lang/Math.max:(II)I"] = { args in
            guard args.count >= 2,
                  case .int(let a) = args[0],
                  case .int(let b) = args[1] else { return .int(0) }
            return .int(max(a, b))
        }
        
        // Math.min
        nativeMethods["java/lang/Math.min:(II)I"] = { args in
            guard args.count >= 2,
                  case .int(let a) = args[0],
                  case .int(let b) = args[1] else { return .int(0) }
            return .int(min(a, b))
        }
        
        // Math.pow
        nativeMethods["java/lang/Math.pow:(DD)D"] = { args in
            guard args.count >= 2,
                  case .double(let base) = args[0],
                  case .double(let exp) = args[1] else { return .double(0) }
            return .double(pow(base, exp))
        }
        
        // Math.floor
        nativeMethods["java/lang/Math.floor:(D)D"] = { args in
            if case .double(let d) = args.first {
                return .double(floor(d))
            }
            return .double(0)
        }
        
        // Math.ceil
        nativeMethods["java/lang/Math.ceil:(D)D"] = { args in
            if case .double(let d) = args.first {
                return .double(ceil(d))
            }
            return .double(0)
        }
        
        // Integer.parseInt
        nativeMethods["java/lang/Integer.parseInt:(Ljava/lang/String;)I"] = { args in
            if case .string(let s) = args.first {
                return .int(Int(s) ?? 0)
            }
            return .int(0)
        }
        
        // String.valueOf (int)
        nativeMethods["java/lang/String.valueOf:(I)Ljava/lang/String;"] = { args in
            if case .int(let i) = args.first {
                return .string(String(i))
            }
            return .string("")
        }
        
        // Thread.sleep
        nativeMethods["java/lang/Thread.sleep:(J)V"] = { args in
            if case .long(let ms) = args.first {
                Thread.sleep(forTimeInterval: Double(ms) / 1000.0)
            }
            return .int(0)
        }
    }
    
    func callNative(className: String, methodName: String, descriptor: String, args: [JavaValue]) -> JavaValue? {
        let key = "\(className).\(methodName):\(descriptor)"
        if let method = nativeMethods[key] {
            return method(args)
        }
        print("[JNI] Native method not found: \(key)")
        return nil
    }
}

// MARK: - PrintStream Implementation

class PrintStream {
    weak var jvm: SimpleJVM?
    
    init(jvm: SimpleJVM?) {
        self.jvm = jvm
    }
    
    func println(_ message: String) {
        jvm?.log("[System.out] \(message)")
    }
    
    func println(_ value: JavaValue) {
        switch value {
        case .int(let i): println(String(i))
        case .long(let l): println(String(l))
        case .float(let f): println(String(f))
        case .double(let d): println(String(d))
        case .string(let s): println(s)
        case .nullValue: println("null")
        case .reference(let ref): println("Object@\(ref)")
        case .array(let arr): println("Array[\(arr.count)]")
        }
    }
    
    func print(_ message: String) {
        jvm?.log("[System.out] \(message)")
    }
}
