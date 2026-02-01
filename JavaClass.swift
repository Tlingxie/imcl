import Foundation

class JavaClass {
    let name: String
    let superClass: JavaClass?
    let interfaces: [String]
    let accessFlags: UShort
    var fields: [JavaField] = []
    var methods: [JavaMethod] = []
    var constants: [Constant] = []
    
    init(name: String, superClass: JavaClass? = nil) {
        self.name = name
        self.superClass = superClass
        self.interfaces = []
        self.accessFlags = 0
    }
    
    func addMethod(_ method: JavaMethod) {
        methods.append(method)
    }
    
    func addField(_ field: JavaField) {
        fields.append(field)
    }
    
    func addConstant(_ constant: Constant) {
        constants.append(constant)
    }
    
    func findMethod(name: String, descriptor: String) -> JavaMethod? {
        return methods.first { $0.name == name && $0.descriptor == descriptor }
    }
}

struct JavaField {
    let name: String
    let descriptor: String
    let access: UShort
    var value: JavaValue? = nil
    
    init(name: String, descriptor: String, access: UShort, value: JavaValue? = nil) {
        self.name = name
        self.descriptor = descriptor
        self.access = access
        self.value = value
    }
}

struct JavaMethod {
    let name: String
    let descriptor: String
    let access: UShort
    let code: [UByte]
    let maxStack: UShort
    let maxLocals: UShort
    let isStatic: Bool
    weak var javaClass: JavaClass?
    var exceptionTable: [UShort] = []
    
    init(name: String, descriptor: String, access: UShort, code: [UByte], maxStack: UShort = 16, maxLocals: UShort = 16, isStatic: Bool = false, javaClass: JavaClass? = nil) {
        self.name = name
        self.descriptor = descriptor
        self.access = access
        self.code = code
        self.maxStack = maxStack
        self.maxLocals = maxLocals
        self.isStatic = isStatic
        self.javaClass = javaClass
    }
    
    func invokeStatic(_ obj: JavaObject?, args: [JavaValue]) async -> JavaValue? {
        // Create new frame
        let frame = Frame(method: self, locals: args, maxLocals: Int(maxLocals), maxStack: Int(maxStack))
        
        // Simple bytecode interpreter
        let interpreter = BytecodeInterpreter()
        return await interpreter.execute(frame)
    }
    
    func invoke(_ obj: JavaObject?, args: [JavaValue]) async -> JavaValue? {
        return await invokeStatic(obj, args: args)
    }
}

class Frame {
    let method: JavaMethod
    var locals: [JavaValue?]
    var operandStack: [JavaValue]
    let maxLocals: Int
    let maxStack: Int
    
    init(method: JavaMethod, locals: [JavaValue], maxLocals: Int, maxStack: Int) {
        self.method = method
        self.locals = Array(repeating: nil, count: maxLocals)
        for (index, value) in locals.enumerated() {
            if index < maxLocals {
                self.locals[index] = value
            }
        }
        self.operandStack = []
        self.maxLocals = maxLocals
        self.maxStack = maxStack
    }
}

class JavaObject {
    let javaClass: JavaClass?
    var fields: [String: JavaValue] = [:]
    
    init(javaClass: JavaClass?) {
        self.javaClass = javaClass
    }
}
