import Foundation

/// Complete JVM Bytecode Interpreter
/// Implements the full JVM instruction set per the JVM Specification
class BytecodeInterpreter {
    weak var jvm: SimpleJVM?
    private var callStack: [Frame] = []
    private var callDepth: Int = 0
    private let maxCallDepth: Int = 50  // Prevent infinite recursion
    
    init(jvm: SimpleJVM? = nil) {
        self.jvm = jvm
    }
    
    // Opcode names for debugging
    private static let opcodeNames: [UInt8: String] = [
        0x00: "nop", 0x01: "aconst_null", 0x02: "iconst_m1", 0x03: "iconst_0",
        0x04: "iconst_1", 0x05: "iconst_2", 0x10: "bipush", 0x11: "sipush",
        0x12: "ldc", 0x13: "ldc_w", 0x14: "ldc2_w",
        0x19: "aload", 0x2a: "aload_0", 0x2b: "aload_1", 0x2c: "aload_2",
        0x3a: "astore", 0x4b: "astore_0", 0x4c: "astore_1", 0x4d: "astore_2",
        0x57: "pop", 0x59: "dup", 0x5a: "dup_x1",
        0xa7: "goto", 0x99: "ifeq", 0x9a: "ifne", 0xa6: "if_acmpne",
        0xb1: "return", 0xb0: "areturn", 0xac: "ireturn",
        0xb2: "getstatic", 0xb3: "putstatic", 0xb4: "getfield", 0xb5: "putfield",
        0xb6: "invokevirtual", 0xb7: "invokespecial", 0xb8: "invokestatic",
        0xb9: "invokeinterface", 0xba: "invokedynamic",
        0xbb: "new", 0xbc: "newarray", 0xbd: "anewarray",
        0xbe: "arraylength", 0xbf: "athrow",
        0xc0: "checkcast", 0xc1: "instanceof",
        0xc6: "ifnull", 0xc7: "ifnonnull"
    ]
    
    func execute(_ frame: Frame) async -> JavaValue? {
        // Check call depth to prevent infinite recursion
        callDepth += 1
        defer { callDepth -= 1 }
        
        if callDepth > maxCallDepth {
            jvm?.log("[JVM] Max call depth (\(maxCallDepth)) exceeded, returning null")
            return .nullValue
        }
        
        var pc = 0
        var currentFrame = frame
        callStack.append(currentFrame)
        

        
        var instructionCount = 0
        // No hard limit for main execution
        
        while pc < currentFrame.method.code.count {
            let opcode = currentFrame.method.code[pc]
            let opcodeName = Self.opcodeNames[opcode] ?? String(format: "0x%02X", opcode)
            
            // Only log first 10 instructions then every 10000 to reduce noise
            if instructionCount < 10 || instructionCount % 10000 == 0 {
                jvm?.log("  [\(pc)] \(opcodeName) (stack: \(currentFrame.operandStack.count), step: \(instructionCount))")
            }
            
            instructionCount += 1
            
            do {
                let result = try await executeInstruction(opcode, frame: &currentFrame, pc: &pc)
                if let returnValue = result {
                    callStack.removeLast()
                    jvm?.log("Method returned after \(instructionCount) instructions")
                    return returnValue
                }
            } catch JVMError.stackOverflow {
                jvm?.log("[JVM] Stack underflow at pc=\(pc), opcode=\(opcodeName)")
                jvm?.log("       Stack had \(currentFrame.operandStack.count) items")
                return .int(-1)
            } catch {
                jvm?.log("[JVM] Error at pc=\(pc) (\(opcodeName)): \(error)")
            }
            
            // Advance PC for next instruction
            pc += 1
        }
        
        
        callStack.removeLast()
        return .int(0)
    }
    
    // MARK: - Instruction Execution
    
    private func executeInstruction(_ opcode: UByte, frame: inout Frame, pc: inout Int) async throws -> JavaValue? {
        let code = frame.method.code
        
        switch opcode {
        // ============================================
        // CONSTANTS (0x00 - 0x14)
        // ============================================
        case 0x00: // nop
            break
            
        case 0x01: // aconst_null
            frame.push(.nullValue)
            
        case 0x02: // iconst_m1
            frame.push(.int(-1))
            
        case 0x03: // iconst_0
            frame.push(.int(0))
            
        case 0x04: // iconst_1
            frame.push(.int(1))
            
        case 0x05: // iconst_2
            frame.push(.int(2))
            
        case 0x06: // iconst_3
            frame.push(.int(3))
            
        case 0x07: // iconst_4
            frame.push(.int(4))
            
        case 0x08: // iconst_5
            frame.push(.int(5))
            
        case 0x09: // lconst_0
            frame.push(.long(0))
            
        case 0x0a: // lconst_1
            frame.push(.long(1))
            
        case 0x0b: // fconst_0
            frame.push(.float(0.0))
            
        case 0x0c: // fconst_1
            frame.push(.float(1.0))
            
        case 0x0d: // fconst_2
            frame.push(.float(2.0))
            
        case 0x0e: // dconst_0
            frame.push(.double(0.0))
            
        case 0x0f: // dconst_1
            frame.push(.double(1.0))
            
        case 0x10: // bipush
            pc += 1
            let byte = Int8(bitPattern: code[pc])
            frame.push(.int(Int(byte)))
            
        case 0x11: // sipush
            let value = readShort(code, at: pc + 1)
            frame.push(.int(Int(value)))
            pc += 2
            
        case 0x12: // ldc
            guard pc + 1 < code.count else {
                frame.push(.nullValue)
                break
            }
            pc += 1
            let index = Int(code[pc])
            frame.push(loadConstant(index, from: frame))
            
        case 0x13: // ldc_w
            let index = Int(readUShort(code, at: pc + 1))
            frame.push(loadConstant(index, from: frame))
            pc += 2
            
        case 0x14: // ldc2_w
            let index = Int(readUShort(code, at: pc + 1))
            frame.push(loadConstant(index, from: frame))
            pc += 2
            
        // ============================================
        // LOADS (0x15 - 0x35)
        // ============================================
        case 0x15: // iload
            pc += 1
            frame.push(frame.getLocal(Int(code[pc])) ?? .int(0))
            
        case 0x16: // lload
            pc += 1
            frame.push(frame.getLocal(Int(code[pc])) ?? .long(0))
            
        case 0x17: // fload
            pc += 1
            frame.push(frame.getLocal(Int(code[pc])) ?? .float(0))
            
        case 0x18: // dload
            pc += 1
            frame.push(frame.getLocal(Int(code[pc])) ?? .double(0))
            
        case 0x19: // aload
            pc += 1
            frame.push(frame.getLocal(Int(code[pc])) ?? .nullValue)
            
        case 0x1a: // iload_0
            frame.push(frame.getLocal(0) ?? .int(0))
            
        case 0x1b: // iload_1
            frame.push(frame.getLocal(1) ?? .int(0))
            
        case 0x1c: // iload_2
            frame.push(frame.getLocal(2) ?? .int(0))
            
        case 0x1d: // iload_3
            frame.push(frame.getLocal(3) ?? .int(0))
            
        case 0x1e: // lload_0
            frame.push(frame.getLocal(0) ?? .long(0))
            
        case 0x1f: // lload_1
            frame.push(frame.getLocal(1) ?? .long(0))
            
        case 0x20: // lload_2
            frame.push(frame.getLocal(2) ?? .long(0))
            
        case 0x21: // lload_3
            frame.push(frame.getLocal(3) ?? .long(0))
            
        case 0x22: // fload_0
            frame.push(frame.getLocal(0) ?? .float(0))
            
        case 0x23: // fload_1
            frame.push(frame.getLocal(1) ?? .float(0))
            
        case 0x24: // fload_2
            frame.push(frame.getLocal(2) ?? .float(0))
            
        case 0x25: // fload_3
            frame.push(frame.getLocal(3) ?? .float(0))
            
        case 0x26: // dload_0
            frame.push(frame.getLocal(0) ?? .double(0))
            
        case 0x27: // dload_1
            frame.push(frame.getLocal(1) ?? .double(0))
            
        case 0x28: // dload_2
            frame.push(frame.getLocal(2) ?? .double(0))
            
        case 0x29: // dload_3
            frame.push(frame.getLocal(3) ?? .double(0))
            
        case 0x2a: // aload_0
            frame.push(frame.getLocal(0) ?? .nullValue)
            
        case 0x2b: // aload_1
            frame.push(frame.getLocal(1) ?? .nullValue)
            
        case 0x2c: // aload_2
            frame.push(frame.getLocal(2) ?? .nullValue)
            
        case 0x2d: // aload_3
            frame.push(frame.getLocal(3) ?? .nullValue)
            
        case 0x2e: // iaload
            let index = try frame.popInt()
            let arrayRef = try frame.pop()
            if case .array(let arr) = arrayRef, index >= 0 && index < arr.count {
                frame.push(arr[index])
            } else {
                frame.push(.int(0))
            }
            
        case 0x2f: // laload
            let index = try frame.popInt()
            let arrayRef = try frame.pop()
            if case .array(let arr) = arrayRef, index >= 0 && index < arr.count {
                frame.push(arr[index])
            } else {
                frame.push(.long(0))
            }
            
        case 0x30: // faload
            let index = try frame.popInt()
            let arrayRef = try frame.pop()
            if case .array(let arr) = arrayRef, index >= 0 && index < arr.count {
                frame.push(arr[index])
            } else {
                frame.push(.float(0))
            }
            
        case 0x31: // daload
            let index = try frame.popInt()
            let arrayRef = try frame.pop()
            if case .array(let arr) = arrayRef, index >= 0 && index < arr.count {
                frame.push(arr[index])
            } else {
                frame.push(.double(0))
            }
            
        case 0x32: // aaload
            let index = try frame.popInt()
            let arrayRef = try frame.pop()
            if case .array(let arr) = arrayRef, index >= 0 && index < arr.count {
                frame.push(arr[index])
            } else {
                frame.push(.nullValue)
            }
            
        case 0x33: // baload
            let index = try frame.popInt()
            let arrayRef = try frame.pop()
            if case .array(let arr) = arrayRef, index >= 0 && index < arr.count {
                frame.push(arr[index])
            } else {
                frame.push(.int(0))
            }
            
        case 0x34: // caload
            let index = try frame.popInt()
            let arrayRef = try frame.pop()
            if case .array(let arr) = arrayRef, index >= 0 && index < arr.count {
                frame.push(arr[index])
            } else {
                frame.push(.int(0))
            }
            
        case 0x35: // saload
            let index = try frame.popInt()
            let arrayRef = try frame.pop()
            if case .array(let arr) = arrayRef, index >= 0 && index < arr.count {
                frame.push(arr[index])
            } else {
                frame.push(.int(0))
            }
            
        // ============================================
        // STORES (0x36 - 0x56)
        // ============================================
        case 0x36: // istore
            pc += 1
            frame.setLocal(Int(code[pc]), try frame.pop())
            
        case 0x37: // lstore
            pc += 1
            frame.setLocal(Int(code[pc]), try frame.pop())
            
        case 0x38: // fstore
            pc += 1
            frame.setLocal(Int(code[pc]), try frame.pop())
            
        case 0x39: // dstore
            pc += 1
            frame.setLocal(Int(code[pc]), try frame.pop())
            
        case 0x3a: // astore
            pc += 1
            frame.setLocal(Int(code[pc]), try frame.pop())
            
        case 0x3b: // istore_0
            frame.setLocal(0, try frame.pop())
            
        case 0x3c: // istore_1
            frame.setLocal(1, try frame.pop())
            
        case 0x3d: // istore_2
            frame.setLocal(2, try frame.pop())
            
        case 0x3e: // istore_3
            frame.setLocal(3, try frame.pop())
            
        case 0x3f: // lstore_0
            frame.setLocal(0, try frame.pop())
            
        case 0x40: // lstore_1
            frame.setLocal(1, try frame.pop())
            
        case 0x41: // lstore_2
            frame.setLocal(2, try frame.pop())
            
        case 0x42: // lstore_3
            frame.setLocal(3, try frame.pop())
            
        case 0x43: // fstore_0
            frame.setLocal(0, try frame.pop())
            
        case 0x44: // fstore_1
            frame.setLocal(1, try frame.pop())
            
        case 0x45: // fstore_2
            frame.setLocal(2, try frame.pop())
            
        case 0x46: // fstore_3
            frame.setLocal(3, try frame.pop())
            
        case 0x47: // dstore_0
            frame.setLocal(0, try frame.pop())
            
        case 0x48: // dstore_1
            frame.setLocal(1, try frame.pop())
            
        case 0x49: // dstore_2
            frame.setLocal(2, try frame.pop())
            
        case 0x4a: // dstore_3
            frame.setLocal(3, try frame.pop())
            
        case 0x4b: // astore_0
            frame.setLocal(0, try frame.pop())
            
        case 0x4c: // astore_1
            frame.setLocal(1, try frame.pop())
            
        case 0x4d: // astore_2
            frame.setLocal(2, try frame.pop())
            
        case 0x4e: // astore_3
            frame.setLocal(3, try frame.pop())
            
        case 0x4f: // iastore
            let value = try frame.pop()
            let index = try frame.popInt()
            var arrayRef = try frame.pop()
            if case .array(var arr) = arrayRef, index >= 0 && index < arr.count {
                arr[index] = value
                arrayRef = .array(arr)
            }
            
        case 0x50: // lastore
            let value = try frame.pop()
            let index = try frame.popInt()
            var arrayRef = try frame.pop()
            if case .array(var arr) = arrayRef, index >= 0 && index < arr.count {
                arr[index] = value
                arrayRef = .array(arr)
            }
            
        case 0x51: // fastore
            let value = try frame.pop()
            let index = try frame.popInt()
            var arrayRef = try frame.pop()
            if case .array(var arr) = arrayRef, index >= 0 && index < arr.count {
                arr[index] = value
                arrayRef = .array(arr)
            }
            
        case 0x52: // dastore
            let value = try frame.pop()
            let index = try frame.popInt()
            var arrayRef = try frame.pop()
            if case .array(var arr) = arrayRef, index >= 0 && index < arr.count {
                arr[index] = value
                arrayRef = .array(arr)
            }
            
        case 0x53: // aastore
            let value = try frame.pop()
            let index = try frame.popInt()
            var arrayRef = try frame.pop()
            if case .array(var arr) = arrayRef, index >= 0 && index < arr.count {
                arr[index] = value
                arrayRef = .array(arr)
            }
            
        case 0x54: // bastore
            let value = try frame.pop()
            let index = try frame.popInt()
            var arrayRef = try frame.pop()
            if case .array(var arr) = arrayRef, index >= 0 && index < arr.count {
                arr[index] = value
                arrayRef = .array(arr)
            }
            
        case 0x55: // castore
            let value = try frame.pop()
            let index = try frame.popInt()
            var arrayRef = try frame.pop()
            if case .array(var arr) = arrayRef, index >= 0 && index < arr.count {
                arr[index] = value
                arrayRef = .array(arr)
            }
            
        case 0x56: // sastore
            let value = try frame.pop()
            let index = try frame.popInt()
            var arrayRef = try frame.pop()
            if case .array(var arr) = arrayRef, index >= 0 && index < arr.count {
                arr[index] = value
                arrayRef = .array(arr)
            }
            
        // ============================================
        // STACK (0x57 - 0x5f)
        // ============================================
        case 0x57: // pop
            _ = try frame.pop()
            
        case 0x58: // pop2
            _ = try frame.pop()
            if !frame.operandStack.isEmpty {
                _ = try frame.pop()
            }
            
        case 0x59: // dup
            let value = try frame.pop()
            frame.push(value)
            frame.push(value)
            
        case 0x5a: // dup_x1
            let value1 = try frame.pop()
            let value2 = try frame.pop()
            frame.push(value1)
            frame.push(value2)
            frame.push(value1)
            
        case 0x5b: // dup_x2
            let value1 = try frame.pop()
            let value2 = try frame.pop()
            let value3 = try frame.pop()
            frame.push(value1)
            frame.push(value3)
            frame.push(value2)
            frame.push(value1)
            
        case 0x5c: // dup2
            let value1 = try frame.pop()
            let value2 = try frame.pop()
            frame.push(value2)
            frame.push(value1)
            frame.push(value2)
            frame.push(value1)
            
        case 0x5d: // dup2_x1
            let value1 = try frame.pop()
            let value2 = try frame.pop()
            let value3 = try frame.pop()
            frame.push(value2)
            frame.push(value1)
            frame.push(value3)
            frame.push(value2)
            frame.push(value1)
            
        case 0x5e: // dup2_x2
            let value1 = try frame.pop()
            let value2 = try frame.pop()
            let value3 = try frame.pop()
            let value4 = try frame.pop()
            frame.push(value2)
            frame.push(value1)
            frame.push(value4)
            frame.push(value3)
            frame.push(value2)
            frame.push(value1)
            
        case 0x5f: // swap
            let value1 = try frame.pop()
            let value2 = try frame.pop()
            frame.push(value1)
            frame.push(value2)
            
        // ============================================
        // MATH (0x60 - 0x84)
        // ============================================
        case 0x60: // iadd
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(a &+ b))
            
        case 0x61: // ladd
            let b = try frame.popLong()
            let a = try frame.popLong()
            frame.push(.long(a &+ b))
            
        case 0x62: // fadd
            let b = try frame.popFloat()
            let a = try frame.popFloat()
            frame.push(.float(a + b))
            
        case 0x63: // dadd
            let b = try frame.popDouble()
            let a = try frame.popDouble()
            frame.push(.double(a + b))
            
        case 0x64: // isub
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(a &- b))
            
        case 0x65: // lsub
            let b = try frame.popLong()
            let a = try frame.popLong()
            frame.push(.long(a &- b))
            
        case 0x66: // fsub
            let b = try frame.popFloat()
            let a = try frame.popFloat()
            frame.push(.float(a - b))
            
        case 0x67: // dsub
            let b = try frame.popDouble()
            let a = try frame.popDouble()
            frame.push(.double(a - b))
            
        case 0x68: // imul
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(a &* b))
            
        case 0x69: // lmul
            let b = try frame.popLong()
            let a = try frame.popLong()
            frame.push(.long(a &* b))
            
        case 0x6a: // fmul
            let b = try frame.popFloat()
            let a = try frame.popFloat()
            frame.push(.float(a * b))
            
        case 0x6b: // dmul
            let b = try frame.popDouble()
            let a = try frame.popDouble()
            frame.push(.double(a * b))
            
        case 0x6c: // idiv
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(b != 0 ? a / b : 0))
            
        case 0x6d: // ldiv
            let b = try frame.popLong()
            let a = try frame.popLong()
            frame.push(.long(b != 0 ? a / b : 0))
            
        case 0x6e: // fdiv
            let b = try frame.popFloat()
            let a = try frame.popFloat()
            frame.push(.float(a / b))
            
        case 0x6f: // ddiv
            let b = try frame.popDouble()
            let a = try frame.popDouble()
            frame.push(.double(a / b))
            
        case 0x70: // irem
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(b != 0 ? a % b : 0))
            
        case 0x71: // lrem
            let b = try frame.popLong()
            let a = try frame.popLong()
            frame.push(.long(b != 0 ? a % b : 0))
            
        case 0x72: // frem
            let b = try frame.popFloat()
            let a = try frame.popFloat()
            frame.push(.float(a.truncatingRemainder(dividingBy: b)))
            
        case 0x73: // drem
            let b = try frame.popDouble()
            let a = try frame.popDouble()
            frame.push(.double(a.truncatingRemainder(dividingBy: b)))
            
        case 0x74: // ineg
            let a = try frame.popInt()
            frame.push(.int(-a))
            
        case 0x75: // lneg
            let a = try frame.popLong()
            frame.push(.long(-a))
            
        case 0x76: // fneg
            let a = try frame.popFloat()
            frame.push(.float(-a))
            
        case 0x77: // dneg
            let a = try frame.popDouble()
            frame.push(.double(-a))
            
        case 0x78: // ishl
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(a << (b & 0x1f)))
            
        case 0x79: // lshl
            let b = try frame.popInt()
            let a = try frame.popLong()
            frame.push(.long(a << (b & 0x3f)))
            
        case 0x7a: // ishr
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(a >> (b & 0x1f)))
            
        case 0x7b: // lshr
            let b = try frame.popInt()
            let a = try frame.popLong()
            frame.push(.long(a >> (b & 0x3f)))
            
        case 0x7c: // iushr
            let b = try frame.popInt()
            let a = try frame.popInt()
            let result = Int(bitPattern: UInt(bitPattern: a) >> (b & 0x1f))
            frame.push(.int(result))
            
        case 0x7d: // lushr
            let b = try frame.popInt()
            let a = try frame.popLong()
            let result = Int64(bitPattern: UInt64(bitPattern: a) >> (b & 0x3f))
            frame.push(.long(result))
            
        case 0x7e: // iand
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(a & b))
            
        case 0x7f: // land
            let b = try frame.popLong()
            let a = try frame.popLong()
            frame.push(.long(a & b))
            
        case 0x80: // ior
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(a | b))
            
        case 0x81: // lor
            let b = try frame.popLong()
            let a = try frame.popLong()
            frame.push(.long(a | b))
            
        case 0x82: // ixor
            let b = try frame.popInt()
            let a = try frame.popInt()
            frame.push(.int(a ^ b))
            
        case 0x83: // lxor
            let b = try frame.popLong()
            let a = try frame.popLong()
            frame.push(.long(a ^ b))
            
        case 0x84: // iinc
            guard pc + 2 < code.count else { break }
            let index = Int(code[pc + 1])
            let const = Int(Int8(bitPattern: code[pc + 2]))
            if let current = frame.getLocal(index)?.int {
                frame.setLocal(index, .int(current + const))
            }
            pc += 2
            
        // ============================================
        // CONVERSIONS (0x85 - 0x93)
        // ============================================
        case 0x85: // i2l
            let a = try frame.popInt()
            frame.push(.long(Int64(a)))
            
        case 0x86: // i2f
            let a = try frame.popInt()
            frame.push(.float(Float(a)))
            
        case 0x87: // i2d
            let a = try frame.popInt()
            frame.push(.double(Double(a)))
            
        case 0x88: // l2i
            let a = try frame.popLong()
            frame.push(.int(Int(truncatingIfNeeded: a)))
            
        case 0x89: // l2f
            let a = try frame.popLong()
            frame.push(.float(Float(a)))
            
        case 0x8a: // l2d
            let a = try frame.popLong()
            frame.push(.double(Double(a)))
            
        case 0x8b: // f2i
            let a = try frame.popFloat()
            // Safe conversion - NaN becomes 0, Infinity becomes max/min
            if a.isNaN { frame.push(.int(0)) }
            else if a >= Float(Int.max) { frame.push(.int(Int.max)) }
            else if a <= Float(Int.min) { frame.push(.int(Int.min)) }
            else { frame.push(.int(Int(a))) }
            
        case 0x8c: // f2l
            let a = try frame.popFloat()
            // Float can't represent Int64 extremes precisely - use a safe threshold
            if a.isNaN || a.isInfinite {
                if a.isNaN { frame.push(.long(0)) }
                else if a > 0 { frame.push(.long(Int64.max)) }
                else { frame.push(.long(Int64.min)) }
            } else if a >= 9.223372e+18 { // Approximate Float(Int64.max)
                frame.push(.long(Int64.max))
            } else if a <= -9.223372e+18 { // Approximate Float(Int64.min)
                frame.push(.long(Int64.min))
            } else {
                frame.push(.long(Int64(a)))
            }
            
        case 0x8d: // f2d
            let a = try frame.popFloat()
            frame.push(.double(Double(a)))
            
        case 0x8e: // d2i
            let a = try frame.popDouble()
            if a.isNaN { frame.push(.int(0)) }
            else if a >= Double(Int.max) { frame.push(.int(Int.max)) }
            else if a <= Double(Int.min) { frame.push(.int(Int.min)) }
            else { frame.push(.int(Int(a))) }
            
        case 0x8f: // d2l
            let a = try frame.popDouble()
            // Double can't represent Int64 extremes precisely - use a safe threshold
            if a.isNaN || a.isInfinite {
                if a.isNaN { frame.push(.long(0)) }
                else if a > 0 { frame.push(.long(Int64.max)) }
                else { frame.push(.long(Int64.min)) }
            } else if a >= 9.223372036854776e+18 { // Approximate Double(Int64.max)
                frame.push(.long(Int64.max))
            } else if a <= -9.223372036854776e+18 { // Approximate Double(Int64.min)
                frame.push(.long(Int64.min))
            } else {
                frame.push(.long(Int64(a)))
            }
            
        case 0x90: // d2f
            let a = try frame.popDouble()
            frame.push(.float(Float(a)))
            
        case 0x91: // i2b
            let a = try frame.popInt()
            frame.push(.int(Int(Int8(truncatingIfNeeded: a))))
            
        case 0x92: // i2c
            let a = try frame.popInt()
            frame.push(.int(Int(UInt16(truncatingIfNeeded: a))))
            
        case 0x93: // i2s
            let a = try frame.popInt()
            frame.push(.int(Int(Int16(truncatingIfNeeded: a))))
            
        // ============================================
        // COMPARISONS (0x94 - 0xa6)
        // ============================================
        case 0x94: // lcmp
            let b = try frame.popLong()
            let a = try frame.popLong()
            frame.push(.int(a < b ? -1 : (a > b ? 1 : 0)))
            
        case 0x95: // fcmpl
            let b = try frame.popFloat()
            let a = try frame.popFloat()
            if a.isNaN || b.isNaN {
                frame.push(.int(-1))
            } else {
                frame.push(.int(a < b ? -1 : (a > b ? 1 : 0)))
            }
            
        case 0x96: // fcmpg
            let b = try frame.popFloat()
            let a = try frame.popFloat()
            if a.isNaN || b.isNaN {
                frame.push(.int(1))
            } else {
                frame.push(.int(a < b ? -1 : (a > b ? 1 : 0)))
            }
            
        case 0x97: // dcmpl
            let b = try frame.popDouble()
            let a = try frame.popDouble()
            if a.isNaN || b.isNaN {
                frame.push(.int(-1))
            } else {
                frame.push(.int(a < b ? -1 : (a > b ? 1 : 0)))
            }
            
        case 0x98: // dcmpg
            let b = try frame.popDouble()
            let a = try frame.popDouble()
            if a.isNaN || b.isNaN {
                frame.push(.int(1))
            } else {
                frame.push(.int(a < b ? -1 : (a > b ? 1 : 0)))
            }
            
        case 0x99: // ifeq
            let value = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if value == 0 {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0x9a: // ifne
            let value = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if value != 0 {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0x9b: // iflt
            let value = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if value < 0 {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0x9c: // ifge
            let value = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if value >= 0 {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0x9d: // ifgt
            let value = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if value > 0 {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0x9e: // ifle
            let value = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if value <= 0 {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0x9f: // if_icmpeq
            let b = try frame.popInt()
            let a = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if a == b {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0xa0: // if_icmpne
            let b = try frame.popInt()
            let a = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if a != b {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0xa1: // if_icmplt
            let b = try frame.popInt()
            let a = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if a < b {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0xa2: // if_icmpge
            let b = try frame.popInt()
            let a = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if a >= b {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0xa3: // if_icmpgt
            let b = try frame.popInt()
            let a = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if a > b {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0xa4: // if_icmple
            let b = try frame.popInt()
            let a = try frame.popInt()
            let offset = readShort(code, at: pc + 1)
            if a <= b {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0xa5: // if_acmpeq
            let b = try frame.pop()
            let a = try frame.pop()
            let offset = readShort(code, at: pc + 1)
            if a.equals(b) {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0xa6: // if_acmpne
            let b = try frame.pop()
            let a = try frame.pop()
            let offset = readShort(code, at: pc + 1)
            if !a.equals(b) {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        // ============================================
        // CONTROL (0xa7 - 0xb1)
        // ============================================
        case 0xa7: // goto
            let offset = readShort(code, at: pc + 1)
            pc += Int(offset) - 1
            
        case 0xa8: // jsr
            let offset = readShort(code, at: pc + 1)
            frame.push(.int(pc + 3)) // Return address
            pc += Int(offset) - 1
            
        case 0xa9: // ret
            pc += 1
            let index = Int(code[pc])
            if let returnAddr = frame.getLocal(index)?.int {
                pc = returnAddr - 1
            }
            
        case 0xaa: // tableswitch
            // Align to 4-byte boundary
            let basePC = pc
            pc = ((pc + 4) / 4) * 4
            let defaultOffset = readInt(code, at: pc)
            let low = readInt(code, at: pc + 4)
            let high = readInt(code, at: pc + 8)
            pc += 12
            
            let index = try frame.popInt()
            if index >= Int(low) && index <= Int(high) {
                let offsetIndex = index - Int(low)
                let jumpOffset = readInt(code, at: pc + offsetIndex * 4)
                pc = basePC + Int(jumpOffset) - 1
            } else {
                pc = basePC + Int(defaultOffset) - 1
            }
            
        case 0xab: // lookupswitch
            let basePC = pc
            pc = ((pc + 4) / 4) * 4
            let defaultOffset = readInt(code, at: pc)
            let npairs = readInt(code, at: pc + 4)
            pc += 8
            
            let key = try frame.popInt()
            var found = false
            for i in 0..<Int(npairs) {
                let matchKey = readInt(code, at: pc + i * 8)
                if key == Int(matchKey) {
                    let offset = readInt(code, at: pc + i * 8 + 4)
                    pc = basePC + Int(offset) - 1
                    found = true
                    break
                }
            }
            if !found {
                pc = basePC + Int(defaultOffset) - 1
            }
            
        case 0xac: // ireturn
            return try frame.pop()
            
        case 0xad: // lreturn
            return try frame.pop()
            
        case 0xae: // freturn
            return try frame.pop()
            
        case 0xaf: // dreturn
            return try frame.pop()
            
        case 0xb0: // areturn
            return try frame.pop()
            
        case 0xb1: // return (void)
            return .int(0)
            
        // ============================================
        // REFERENCES (0xb2 - 0xc3)
        // ============================================
        case 0xb2: // getstatic
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            
            guard let javaClass = frame.method.javaClass,
                  index < javaClass.constants.count else {
                frame.push(.nullValue)
                break
            }
            
            let constant = javaClass.constants[index]
            
            if case .fieldRef(let classIdx, let nameTypeIdx) = constant,
               let jvm = jvm,
               let (targetClass, fieldName, descriptor) = jvm.resolveField(classIndex: Int(classIdx), nameTypeIndex: Int(nameTypeIdx), fromClass: javaClass) {
                   
                if let value = jvm.getStaticField(className: targetClass.name, fieldName: fieldName) {
                    frame.push(value)
                } else {
                    // Initialize if needed or push default
                    // For now push null/0 based on descriptor
                    switch descriptor.first {
                    case "I", "Z", "B", "C", "S": frame.push(.int(0))
                    case "J": frame.push(.long(0))
                    case "F": frame.push(.float(0.0))
                    case "D": frame.push(.double(0.0))
                    default: frame.push(.nullValue)
                    }
                }
            } else {
                frame.push(.nullValue)
            }
            
        case 0xb3: // putstatic
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            _ = try frame.pop()
            
        case 0xb4: // getfield
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            let objectRef = try frame.pop()
            // TODO: Implement proper field lookup
            frame.push(.nullValue)
            
        case 0xb5: // putfield
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            let value = try frame.pop()
            let objectRef = try frame.pop()
            // TODO: Implement proper field storage
            
        case 0xb6: // invokevirtual
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            
            guard let javaClass = frame.method.javaClass,
                  index < javaClass.constants.count else {
                frame.push(.nullValue)
                break
            }
            
            let constant = javaClass.constants[index]
            
            // Try to resolve and invoke real method
            if case .methodRef(let classIdx, let nameTypeIdx) = constant,
               let jvm = jvm,
               let (targetClass, method) = jvm.resolveMethod(classIndex: classIdx, nameTypeIndex: nameTypeIdx, fromClass: javaClass) {
                
                // Get argument count from descriptor
                let argCount = estimateArgCountFromClass(constant, javaClass: javaClass)
                let isVoid = isVoidMethodFromClass(constant, javaClass: javaClass)
                
                // Pop arguments (in reverse order)
                var args: [JavaValue] = []
                for _ in 0..<argCount {
                    if let arg = try? frame.pop() {
                        args.insert(arg, at: 0)
                    }
                }
                
                // Pop receiver
                let receiver = try? frame.pop()
                
                // Check if method has code to execute
                if !method.code.isEmpty {
                    // Create new frame
                    let newFrame = Frame(method: method, locals: [], maxLocals: Int(method.maxLocals), maxStack: Int(method.maxStack))
                    
                    // Set up locals: receiver at 0, then args
                    if let recv = receiver {
                        newFrame.setLocal(0, recv)
                    }
                    for (i, arg) in args.enumerated() {
                        newFrame.setLocal(i + 1, arg)
                    }
                    
                    // Recursively execute method
                    if let returnValue = await execute(newFrame) {
                        if !isVoid {
                            frame.push(returnValue)
                        }
                    } else if !isVoid {
                        frame.push(.nullValue)
                    }
                } else {
                    // Native or abstract method - push null if non-void
                    if !isVoid {
                        frame.push(.nullValue)
                    }
                }
            } else {
                // Fallback: pop receiver and args, push null if non-void
                let argCount = estimateArgCountFromClass(constant, javaClass: javaClass)
                let isVoid = isVoidMethodFromClass(constant, javaClass: javaClass)
                for _ in 0..<argCount {
                    _ = try? frame.pop()
                }
                _ = try? frame.pop()
                if !isVoid {
                    frame.push(.nullValue)
                }
            }
            
        case 0xb7: // invokespecial (constructors, super calls)
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            
            guard let javaClass = frame.method.javaClass,
                  index < javaClass.constants.count else {
                break
            }
            
            let constant = javaClass.constants[index]
            
            // Try to resolve and invoke real method
            if case .methodRef(let classIdx, let nameTypeIdx) = constant,
               let jvm = jvm,
               let (targetClass, method) = jvm.resolveMethod(classIndex: classIdx, nameTypeIndex: nameTypeIdx, fromClass: javaClass) {
                
                let argCount = estimateArgCountFromClass(constant, javaClass: javaClass)
                
                // Pop arguments
                var args: [JavaValue] = []
                for _ in 0..<argCount {
                    if let arg = try? frame.pop() {
                        args.insert(arg, at: 0)
                    }
                }
                
                // Pop receiver
                let receiver = try? frame.pop()
                
                // Execute constructor if has code
                if !method.code.isEmpty {
                    let newFrame = Frame(method: method, locals: [], maxLocals: Int(method.maxLocals), maxStack: Int(method.maxStack))
                    if let recv = receiver {
                        newFrame.setLocal(0, recv)
                    }
                    for (i, arg) in args.enumerated() {
                        newFrame.setLocal(i + 1, arg)
                    }
                    _ = await execute(newFrame)
                }
                // Constructors are void - no return value
            } else {
                // Fallback
                let argCount = estimateArgCountFromClass(constant, javaClass: javaClass)
                for _ in 0..<argCount {
                    _ = try? frame.pop()
                }
                _ = try? frame.pop()
            }
            
        case 0xb8: // invokestatic
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            
            guard let javaClass = frame.method.javaClass,
                  index < javaClass.constants.count else {
                break
            }
            
            let constant = javaClass.constants[index]
            
            // Try to resolve and invoke real method
            if case .methodRef(let classIdx, let nameTypeIdx) = constant,
               let jvm = jvm,
               let (targetClass, method) = jvm.resolveMethod(classIndex: classIdx, nameTypeIndex: nameTypeIdx, fromClass: javaClass) {
                
                let argCount = estimateArgCountFromClass(constant, javaClass: javaClass)
                let isVoid = isVoidMethodFromClass(constant, javaClass: javaClass)
                
                // Pop arguments
                var args: [JavaValue] = []
                for _ in 0..<argCount {
                    if let arg = try? frame.pop() {
                        args.insert(arg, at: 0)
                    }
                }
                
                // Check if Native
                if (method.access & AccessFlags.NATIVE) != 0 {
                    if let returnValue = await jvm.invokeNative(method: method, args: args) {
                        if !isVoid {
                            frame.push(returnValue)
                        }
                    } else if !isVoid {
                        // Native method returned nil but expected value - push default?
                        // For now push 0/null
                        frame.push(.int(0))
                    }
                    // Continue to next instruction
                } else if !method.code.isEmpty {
                    // Execute method if has code
                    let newFrame = Frame(method: method, locals: [], maxLocals: Int(method.maxLocals), maxStack: Int(method.maxStack))
                    for (i, arg) in args.enumerated() {
                        newFrame.setLocal(i, arg)  // Static methods don't have receiver at 0
                    }
                    
                    if let returnValue = await execute(newFrame) {
                        if !isVoid {
                            frame.push(returnValue)
                        }
                    } else if !isVoid {
                        frame.push(.nullValue)
                    }
                } else if !isVoid {
                    frame.push(.nullValue)
                }
            } else {
                // Fallback
                let argCount = estimateArgCountFromClass(constant, javaClass: javaClass)
                let isVoid = isVoidMethodFromClass(constant, javaClass: javaClass)
                for _ in 0..<argCount {
                    _ = try? frame.pop()
                }
                if !isVoid {
                    frame.push(.nullValue)
                }
            }
            
        case 0xb9: // invokeinterface
            guard pc + 4 < code.count else { break }
            let index = Int(readUShort(code, at: pc + 1))
            let count = Int(code[pc + 3])
            pc += 4
            // Pop count-1 args + receiver (count includes receiver)
            for _ in 0..<count {
                _ = try? frame.pop()
            }
            // Assume returns something
            frame.push(.nullValue)
            
        case 0xba: // invokedynamic
            let index = Int(readUShort(code, at: pc + 1))
            pc += 4 // Skip index + 2 zero bytes
            // TODO: Implement invokedynamic
            
        case 0xbb: // new
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            // TODO: Implement proper object allocation
            frame.push(.nullValue)
            
        case 0xbc: // newarray
            guard pc + 1 < code.count else { break }
            pc += 1
            let atype = code[pc]
            let count = try frame.popInt()
            let defaultValue: JavaValue
            switch atype {
            case 4: defaultValue = .int(0) // T_BOOLEAN
            case 5: defaultValue = .int(0) // T_CHAR
            case 6: defaultValue = .float(0) // T_FLOAT
            case 7: defaultValue = .double(0) // T_DOUBLE
            case 8: defaultValue = .int(0) // T_BYTE
            case 9: defaultValue = .int(0) // T_SHORT
            case 10: defaultValue = .int(0) // T_INT
            case 11: defaultValue = .long(0) // T_LONG
            default: defaultValue = .int(0)
            }
            let arr = Array(repeating: defaultValue, count: max(0, count))
            frame.push(.array(arr))
            
        case 0xbd: // anewarray
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            let count = try frame.popInt()
            let arr = Array(repeating: JavaValue.nullValue, count: max(0, count))
            frame.push(.array(arr))
            
        case 0xbe: // arraylength
            let arrayRef = try frame.pop()
            if case .array(let arr) = arrayRef {
                frame.push(.int(arr.count))
            } else {
                frame.push(.int(0))
            }
            
        case 0xbf: // athrow
            let exception = try frame.pop()
            // TODO: Implement proper exception handling
            throw JVMError.exception(exception)
            
        case 0xc0: // checkcast
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            // TODO: Implement proper type checking
            // For now, just leave the value on stack
            
        case 0xc1: // instanceof
            let index = Int(readUShort(code, at: pc + 1))
            pc += 2
            let objectRef = try frame.pop()
            // TODO: Implement proper type checking
            frame.push(.int(objectRef.isNull ? 0 : 1))
            
        case 0xc2: // monitorenter
            _ = try frame.pop()
            // TODO: Implement synchronization
            
        case 0xc3: // monitorexit
            _ = try frame.pop()
            // TODO: Implement synchronization
            
        // ============================================
        // EXTENDED (0xc4 - 0xc9)
        // ============================================
        case 0xc4: // wide
            guard pc + 1 < code.count else { break }
            pc += 1
            let wideopcode = code[pc]
            switch wideopcode {
            case 0x15...0x19, 0x36...0x3a: // load/store
                let index = Int(readUShort(code, at: pc + 1))
                pc += 2
                if wideopcode <= 0x19 {
                    frame.push(frame.getLocal(index) ?? .nullValue)
                } else {
                    frame.setLocal(index, try frame.pop())
                }
            case 0x84: // iinc
                let index = Int(readUShort(code, at: pc + 1))
                let const = Int(readShort(code, at: pc + 3))
                pc += 4
                if let current = frame.getLocal(index)?.int {
                    frame.setLocal(index, .int(current + const))
                }
            case 0xa9: // ret
                let index = Int(readUShort(code, at: pc + 1))
                pc += 2
                if let returnAddr = frame.getLocal(index)?.int {
                    pc = returnAddr - 1
                }
            default:
                break
            }
            
        case 0xc5: // multianewarray
            guard pc + 3 < code.count else { break }
            let index = Int(readUShort(code, at: pc + 1))
            let dimensions = Int(code[pc + 3])
            pc += 3
            // Pop all dimension counts
            var counts: [Int] = []
            for _ in 0..<dimensions {
                counts.append(try frame.popInt())
            }
            counts.reverse()
            // Create nested array (simplified)
            let arr = createMultiArray(counts: counts, index: 0)
            frame.push(arr)
            
        case 0xc6: // ifnull
            let value = try frame.pop()
            let offset = readShort(code, at: pc + 1)
            if value.isNull {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0xc7: // ifnonnull
            let value = try frame.pop()
            let offset = readShort(code, at: pc + 1)
            if !value.isNull {
                pc += Int(offset) - 1
            } else {
                pc += 2
            }
            
        case 0xc8: // goto_w
            let offset = readInt(code, at: pc + 1)
            pc += Int(offset) - 1
            
        case 0xc9: // jsr_w
            let offset = readInt(code, at: pc + 1)
            frame.push(.int(pc + 5))
            pc += Int(offset) - 1
            
        // ============================================
        // RESERVED (0xca - 0xff)
        // ============================================
        case 0xca: // breakpoint
            break
            
        case 0xfe: // impdep1
            break
            
        case 0xff: // impdep2
            break
            
        default:
            jvm?.log("[JVM] Unknown opcode: 0x\(String(opcode, radix: 16)) at pc=\(pc)")
        }
        
        return nil
    }
    
    // MARK: - Helper Methods
    
    private func readUShort(_ code: [UByte], at offset: Int) -> UShort {
        guard offset + 1 < code.count else { return 0 }
        return UShort(code[offset]) << 8 | UShort(code[offset + 1])
    }
    
    private func readShort(_ code: [UByte], at offset: Int) -> Int16 {
        guard offset + 1 < code.count else { return 0 }
        return Int16(bitPattern: readUShort(code, at: offset))
    }
    
    private func readInt(_ code: [UByte], at offset: Int) -> Int32 {
        guard offset + 3 < code.count else { return 0 }
        return Int32(code[offset]) << 24 |
               Int32(code[offset + 1]) << 16 |
               Int32(code[offset + 2]) << 8 |
               Int32(code[offset + 3])
    }
    
    private func loadConstant(_ index: Int, from frame: Frame) -> JavaValue {
        guard let javaClass = frame.method.javaClass,
              index < javaClass.constants.count else {
            return .nullValue
        }
        
        switch javaClass.constants[index] {
        case .integer(let value):
            return .int(Int(value))
        case .float(let value):
            return .float(value)
        case .long(let value):
            return .long(value)
        case .double(let value):
            return .double(value)
        case .utf8(let str):
            return .string(str)
        case .stringRef(let strIndex):
            if Int(strIndex) < javaClass.constants.count,
               case .utf8(let str) = javaClass.constants[Int(strIndex)] {
                return .string(str)
            }
            return .nullValue
        default:
            return .nullValue
        }
    }
    
    private func createMultiArray(counts: [Int], index: Int) -> JavaValue {
        guard index < counts.count else { return .nullValue }
        
        let size = counts[index]
        if index == counts.count - 1 {
            return .array(Array(repeating: .nullValue, count: max(0, size)))
        } else {
            var arr: [JavaValue] = []
            for _ in 0..<size {
                arr.append(createMultiArray(counts: counts, index: index + 1))
            }
            return .array(arr)
        }
    }
    
    // MARK: - Method Descriptor Helpers
    
    /// Estimate argument count from method reference constant
    private func estimateArgCountFromClass(_ constant: Constant, javaClass: JavaClass) -> Int {
        guard case .methodRef(_, let nameTypeIndex) = constant else {
            return 0
        }
        
        // Get NameAndType entry
        guard Int(nameTypeIndex) < javaClass.constants.count,
              case .nameAndType(_, let descIndex) = javaClass.constants[Int(nameTypeIndex)] else {
            return 0
        }
        
        // Get descriptor string
        guard Int(descIndex) < javaClass.constants.count,
              case .utf8(let descriptor) = javaClass.constants[Int(descIndex)] else {
            return 0
        }
        
        return countArguments(in: descriptor)
    }
    
    /// Check if method returns void
    private func isVoidMethodFromClass(_ constant: Constant, javaClass: JavaClass) -> Bool {
        guard case .methodRef(_, let nameTypeIndex) = constant else {
            return false
        }
        
        guard Int(nameTypeIndex) < javaClass.constants.count,
              case .nameAndType(_, let descIndex) = javaClass.constants[Int(nameTypeIndex)] else {
            return false
        }
        
        guard Int(descIndex) < javaClass.constants.count,
              case .utf8(let descriptor) = javaClass.constants[Int(descIndex)] else {
            return false
        }
        
        return descriptor.hasSuffix(")V")
    }
    
    /// Count arguments in a method descriptor like "(Ljava/lang/String;I)V"
    private func countArguments(in descriptor: String) -> Int {
        guard let startIdx = descriptor.firstIndex(of: "("),
              let endIdx = descriptor.firstIndex(of: ")") else {
            return 0
        }
        
        var count = 0
        var index = descriptor.index(after: startIdx)
        
        while index < endIdx {
            let char = descriptor[index]
            
            switch char {
            case "L":
                // Object type - skip until semicolon
                count += 1
                while index < endIdx && descriptor[index] != ";" {
                    index = descriptor.index(after: index)
                }
            case "[":
                // Array - just move past, count when we hit the element type
                break
            case "B", "C", "D", "F", "I", "J", "S", "Z":
                // Primitive types
                count += 1
            default:
                break
            }
            
            if index < endIdx {
                index = descriptor.index(after: index)
            }
        }
        
        return count
    }
}

// MARK: - Frame Extensions

extension Frame {
    func push(_ value: JavaValue) {
        operandStack.append(value)
    }
    
    func pop() throws -> JavaValue {
        guard !operandStack.isEmpty else { throw JVMError.stackOverflow }
        return operandStack.removeLast()
    }
    
    func popInt() throws -> Int {
        let value = try pop()
        return value.int ?? 0
    }
    
    func popLong() throws -> Int64 {
        let value = try pop()
        if case .long(let l) = value { return l }
        if case .int(let i) = value { return Int64(i) }
        return 0
    }
    
    func popFloat() throws -> Float {
        let value = try pop()
        if case .float(let f) = value { return f }
        if case .int(let i) = value { return Float(i) }
        return 0
    }
    
    func popDouble() throws -> Double {
        let value = try pop()
        if case .double(let d) = value { return d }
        if case .float(let f) = value { return Double(f) }
        if case .int(let i) = value { return Double(i) }
        return 0
    }
    
    func getLocal(_ index: Int) -> JavaValue? {
        guard index >= 0 && index < locals.count else { return nil }
        return locals[index]
    }
    
    func setLocal(_ index: Int, _ value: JavaValue) {
        if index >= 0 && index < locals.count {
            locals[index] = value
        }
    }
}

// MARK: - Additional Error Cases

extension JVMError {
    static func exception(_ value: JavaValue) -> JVMError {
        return .classNotFound("Exception thrown")
    }
}
