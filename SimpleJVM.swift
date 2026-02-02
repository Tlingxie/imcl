import Foundation

class SimpleJVM: ObservableObject {
    @Published var logOutput: [String] = []
    @Published var heapSize: Int = 256 * 1024 * 1024
    @Published var isRunning: Bool = false
    
    private var bootstrapClassLoader: BootstrapClassLoader?
    private var methodArea: MethodArea?
    private var heap: Heap?
    private var runtime: Runtime?
    private var jni: JNIInterface?
    private var standardLibraries: StandardLibraries?
    private var javaFXLibrary: JavaFXLibrary?
    private var lwjglLibrary: LWJGLLibrary?
    public var metalRenderer: MetalRenderer?
    private var audioBridge: AudioBridge?
    
    private var loadedClasses: [String: JavaClass] = [:]
    private var staticFields: [String: JavaValue] = [:]
    private var mainMethod: JavaMethod?
    private var mainClass: JavaClass?
    
    init() {
        initializeJVM()
    }
    
    private func initializeJVM() {
        log("Initializing iMCL JVM...")
        
        // Initialize subsystems
        heap = Heap(size: heapSize)
        runtime = Runtime(heap: heap!)
        bootstrapClassLoader = BootstrapClassLoader()
        runtime?.bootstrapClassLoader = bootstrapClassLoader
        methodArea = MethodArea()
        runtime?.methodArea = methodArea
        jni = JNIInterface(runtime: runtime!)
        standardLibraries = StandardLibraries(jvm: self)
        javaFXLibrary = JavaFXLibrary(jvm: self)
        
        // Register core classes
        standardLibraries?.registerAll(classLoader: bootstrapClassLoader!)
        javaFXLibrary?.registerAll(classLoader: bootstrapClassLoader!)
        
        // Initialize LWJGL stubs
        lwjglLibrary = LWJGLLibrary(jvm: self)
        lwjglLibrary?.registerAll(classLoader: bootstrapClassLoader!)
        
        // Initialize Metal Renderer
        metalRenderer = MetalRenderer()
        
        // Initialize Audio Bridge
        audioBridge = AudioBridge()
        
        log("JVM initialization complete")
        log("Heap size: \(heapSize / 1024 / 1024) MB")
    }
    
    func loadJAR(_ url: URL) async {
        log("Loading JAR file: \(url.lastPathComponent)")
        
        do {
            let jar = try JARFileParser(url: url)
            try jar.parse()
            currentJAR = jar
            
            log("JAR parsed successfully")
            log("  Entries: \(jar.entries.count)")
            
            // Find main class from manifest
            if let mainClassName = jar.mainClass {
                log("  Main-Class: \(mainClassName)")
                
                // Load all classes into class loader
                await bootstrapClassLoader?.loadJAR(jar)
                
                // Try multiple path formats to find main class
                // Minecraft uses net.minecraft.client.main.Main but manifest says net.minecraft.client.Main
                let classPath = mainClassName.replacingOccurrences(of: ".", with: "/")
                
                // Add common variants - Minecraft often has Main in a 'main' subpackage
                var possiblePaths = [
                    classPath + ".class",
                    classPath + "/Main.class",  // If manifest says package, class might be Main in subpackage
                ]
                
                // Special handling for Minecraft client
                if mainClassName == "net.minecraft.client.Main" {
                    possiblePaths.insert("net/minecraft/client/main/Main.class", at: 0)
                }
                
                var mainClassData: [UInt8]? = nil
                var foundPath: String? = nil
                var actualClassName = mainClassName
                
                for path in possiblePaths {
                    if let data = try? jar.extractClass(named: path) {
                        mainClassData = [UInt8](data)
                        foundPath = path
                        // Derive actual class name from path
                        actualClassName = path.replacingOccurrences(of: ".class", with: "")
                            .replacingOccurrences(of: "/", with: ".")
                        break
                    }
                }
                
                // Also search in all entries for EXACT match
                if mainClassData == nil {
                    // Try exact match first
                    let exactPath = classPath + ".class"
                    for entry in jar.entries where entry.name == exactPath {
                        if let data = try? jar.extractEntry(entry) {
                            mainClassData = [UInt8](data)
                            foundPath = entry.name
                        }
                        break
                    }
                }
                
                // If still not found, log available Main classes
                if mainClassData == nil {
                    log("  WARNING: Could not find exact match for \(classPath).class")
                    let mainClasses = jar.entries.filter { 
                        $0.name.hasSuffix("Main.class") 
                    }.prefix(5)
                    if !mainClasses.isEmpty {
                        log("  Available Main classes:")
                        for entry in mainClasses {
                            log("    - \(entry.name)")
                        }
                    }
                }
                
                if let classData = mainClassData, let path = foundPath {
                    log("  Found main class at: \(path)")
                    log("  Class size: \(classData.count) bytes")
                    
                    do {
                        let mainClass = try ClassFileParser.parse(Data(classData), name: actualClassName)
                        self.mainClass = mainClass
                        bootstrapClassLoader?.registerClass(mainClass)
                        
                        // Find actual main method in parsed class
                        if let existingMain = mainClass.methods.first(where: { 
                            $0.name == "main" && $0.descriptor == "([Ljava/lang/String;)V" 
                        }) {
                            self.mainMethod = existingMain
                            log("  ✓ Found main(String[] args) method")
                            log("  ✓ Code size: \(existingMain.code.count) bytes")
                        } else {
                            // Create main method stub if not found
                            let mainMethod = JavaMethod(
                                name: "main",
                                descriptor: "([Ljava/lang/String;)V",
                                access: AccessFlags.PUBLIC | AccessFlags.STATIC,
                                code: [0xb1],
                                isStatic: true,
                                javaClass: mainClass
                            )
                            mainClass.addMethod(mainMethod)
                            self.mainMethod = mainMethod
                            log("  ⚠ Main method not found, using stub")
                        }
                        
                        log("  ✓ Main class loaded successfully")
                    } catch {
                        log("ERROR parsing class: \(error)")
                    }
                } else {
                    log("WARNING: Could not find main class in JAR")
                    log("  Searched for: \(classPath).class")
                    
                    // List potential matches
                    let matches = jar.entries.filter { 
                        $0.name.lowercased().contains("main") && $0.name.hasSuffix(".class")
                    }.prefix(5)
                    if !matches.isEmpty {
                        log("  Possible matches:")
                        for match in matches {
                            log("    - \(match.name)")
                        }
                    }
                }
            } else {
                log("WARNING: No Main-Class found in manifest")
            }
            
            // List class file stats
            let classFiles = jar.entries.filter { $0.name.hasSuffix(".class") }
            log("  Class files: \(classFiles.count)")
            
            log("JAR loaded successfully")
        } catch {
            log("ERROR: Failed to load JAR: \(error)")
        }
    }
    
    private var currentJAR: JARFileParser?
    
    func executeMain() async {
        guard let method = mainMethod, let mainClass = mainClass else {
            log("ERROR: No main method to execute")
            return
        }
        
        isRunning = true
        
        // Synchronous print for debugging
        print("[iMCL] === Starting executeMain ===")
        print("[iMCL] Main class: \(mainClass.name)")
        print("[iMCL] Method: \(method.name)")
        print("[iMCL] Code bytes: \(method.code.count)")
        
        log("Executing \(mainClass.name).main()")
        log("Code size: \(method.code.count) bytes")
        
        if method.code.isEmpty {
            log("ERROR: Method has no bytecode!")
            isRunning = false
            return
        }
        
        // Show first opcodes
        let previewCount = min(5, method.code.count)
        var opcodeStr = "First \(previewCount) opcodes: "
        for i in 0..<previewCount {
            opcodeStr += String(format: "0x%02X ", method.code[i])
        }
        log(opcodeStr)
        
        // Create String[] args
        let emptyArgs = JavaValue.array([])
        
        // Create frame
        let frame = Frame(
            method: method,
            locals: [emptyArgs],
            maxLocals: 100,
            maxStack: 100
        )
        
        log("Frame created, starting interpreter...")
        
        // Execute  
        let interpreter = BytecodeInterpreter(jvm: self)
        let result = await interpreter.execute(frame)
        
        // Log result
        if let result = result {
            log("Execution returned: \(result)")
        } else {
            log("Execution returned nil")
        }
        
        log("Main method execution finished")
        isRunning = false
    }
    
    func reset() {
        mainMethod = nil
        mainClass = nil
        logOutput.removeAll()
        initializeJVM()
    }
    
    // MARK: - Native Method Interface
    
    func invokeNative(method: JavaMethod, args: [JavaValue]) async -> JavaValue? {
        let className = method.javaClass?.name ?? ""
        let methodName = method.name
        let signature = "\(className).\(methodName)"
        
        switch signature {
        case "java/lang/Thread.yield":
             await Task.yield()
             return nil
             
        case "java/lang/Thread.sleep":
             if let millis = args.first?.asLong {
                 try? await Task.sleep(nanoseconds: UInt64(millis) * 1_000_000)
             }
             return nil
             
        case "java/lang/System.currentTimeMillis":
            let millis = Int64(Date().timeIntervalSince1970 * 1000)
            return .long(millis)
            
        case "java/lang/System.nanoTime":
            let nanos = Int64(DispatchTime.now().uptimeNanoseconds)
            return .long(nanos)
             
        // GLFW calls
        case "org/lwjgl/glfw/GLFW.glfwSwapBuffers":
            await Task.yield()
            try? await Task.sleep(nanoseconds: 16_000_000) // ~60 FPS
            return nil
            
        case "org/lwjgl/glfw/GLFW.glfwPollEvents":
            await Task.yield()
            return nil
            
        // OpenGL State
        case "org/lwjgl/opengl/GL11.glClearColor":
            if args.count >= 4 {
                let r = args[0].asFloat ?? 0
                let g = args[1].asFloat ?? 0
                let b = args[2].asFloat ?? 0
                let a = args[3].asFloat ?? 1
                metalRenderer?.glClearColor(r, g, b, a)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glClear":
            if let mask = args.first?.int {
                metalRenderer?.glClear(mask)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glColor4f":
            if args.count >= 4 {
                let r = args[0].asFloat ?? 1
                let g = args[1].asFloat ?? 1
                let b = args[2].asFloat ?? 1
                let a = args[3].asFloat ?? 1
                metalRenderer?.glColor4f(r, g, b, a)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glColor3f":
            if args.count >= 3 {
                let r = args[0].asFloat ?? 1
                let g = args[1].asFloat ?? 1
                let b = args[2].asFloat ?? 1
                metalRenderer?.glColor3f(r, g, b)
            }
            return nil
            
        // Vertex submission
        case "org/lwjgl/opengl/GL11.glBegin":
            if let mode = args.first?.int {
                metalRenderer?.glBegin(mode)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glEnd":
            metalRenderer?.glEnd()
            return nil
            
        case "org/lwjgl/opengl/GL11.glVertex3f":
            if args.count >= 3 {
                let x = args[0].asFloat ?? 0
                let y = args[1].asFloat ?? 0
                let z = args[2].asFloat ?? 0
                metalRenderer?.glVertex3f(x, y, z)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glVertex2f":
            if args.count >= 2 {
                let x = args[0].asFloat ?? 0
                let y = args[1].asFloat ?? 0
                metalRenderer?.glVertex2f(x, y)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glTexCoord2f":
            if args.count >= 2 {
                let u = args[0].asFloat ?? 0
                let v = args[1].asFloat ?? 0
                metalRenderer?.glTexCoord2f(u, v)
            }
            return nil
            
        // Texture binding
        case "org/lwjgl/opengl/GL11.glBindTexture":
            if args.count >= 2, let target = args[0].int, let texId = args[1].int {
                metalRenderer?.glBindTexture(target, texId)
            }
            return nil
            
        // Matrix operations
        case "org/lwjgl/opengl/GL11.glMatrixMode":
            if let mode = args.first?.int {
                metalRenderer?.glMatrixMode(mode)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glLoadIdentity":
            metalRenderer?.glLoadIdentity()
            return nil
            
        case "org/lwjgl/opengl/GL11.glPushMatrix":
            metalRenderer?.glPushMatrix()
            return nil
            
        case "org/lwjgl/opengl/GL11.glPopMatrix":
            metalRenderer?.glPopMatrix()
            return nil
            
        case "org/lwjgl/opengl/GL11.glTranslatef":
            if args.count >= 3 {
                metalRenderer?.glTranslatef(args[0].asFloat ?? 0, args[1].asFloat ?? 0, args[2].asFloat ?? 0)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glScalef":
            if args.count >= 3 {
                metalRenderer?.glScalef(args[0].asFloat ?? 0, args[1].asFloat ?? 0, args[2].asFloat ?? 0)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glRotatef":
            if args.count >= 4 {
                metalRenderer?.glRotatef(args[0].asFloat ?? 0, args[1].asFloat ?? 0, args[2].asFloat ?? 0, args[3].asFloat ?? 0)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glOrtho":
            if args.count >= 6 {
                let left = Float(args[0].asDouble ?? 0)
                let right = Float(args[1].asDouble ?? 1)
                let bottom = Float(args[2].asDouble ?? 0)
                let top = Float(args[3].asDouble ?? 1)
                let near = Float(args[4].asDouble ?? -1)
                let far = Float(args[5].asDouble ?? 1)
                metalRenderer?.glOrtho(left, right, bottom, top, near, far)
            }
            return nil
            
        case "org/lwjgl/opengl/GL11.glViewport":
            if args.count >= 4 {
                metalRenderer?.glViewport(args[0].int ?? 0, args[1].int ?? 0, args[2].int ?? 800, args[3].int ?? 600)
            }
            return nil
             
        case "org/lwjgl/opengl/GL11.glTexImage2D":
             if args.count >= 9, 
                let width = args[3].int, 
                let height = args[4].int {
                 if let ref = args[8].asObjectRef,
                    let _ = heap?.getObject(ref) {
                     log("[Native] glTexImage2D: \(width)x\(height)")
                 }
             }
             return nil
             
        default:
            return nil
        }
    }
    
    private var logThrottleCounter = 0
    private let maxLogEntries = 500
    
    func log(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        let timestamp = formatter.string(from: Date())
        let logEntry = "[\(timestamp)] \(message)"
        
        // Always print to console
        print(logEntry)
        
        // Throttle UI updates during heavy execution
        logThrottleCounter += 1
        if logThrottleCounter % 10 == 0 || logThrottleCounter < 100 {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.logOutput.append(logEntry)
                // Limit log entries to prevent memory issues
                if self.logOutput.count > self.maxLogEntries {
                    self.logOutput.removeFirst(100)
                }
            }
        }
    }
    
    // MARK: - Class and Method Resolution
    
    /// Load a class by name (dot or slash notation)
    func loadClass(_ className: String) -> JavaClass? {
        let normalizedName = className.replacingOccurrences(of: "/", with: ".")
        
        // Check cache first
        if let cached = loadedClasses[normalizedName] {
            return cached
        }
        
        // Try loading via bootstrap class loader
        if let javaClass = bootstrapClassLoader?.loadClass(normalizedName) {
            loadedClasses[normalizedName] = javaClass
            return javaClass
        }
        
        return nil
    }
    
    /// Resolve a method from constant pool reference
    func resolveMethod(classIndex: UShort, nameTypeIndex: UShort, fromClass: JavaClass) -> (JavaClass, JavaMethod)? {
        // Get class name from constant pool
        guard Int(classIndex) < fromClass.constants.count,
              case .classRef(let nameIndex) = fromClass.constants[Int(classIndex)],
              Int(nameIndex) < fromClass.constants.count,
              case .utf8(let className) = fromClass.constants[Int(nameIndex)] else {
            return nil
        }
        
        // Get method name and descriptor
        guard Int(nameTypeIndex) < fromClass.constants.count,
              case .nameAndType(let mNameIdx, let descIdx) = fromClass.constants[Int(nameTypeIndex)],
              Int(mNameIdx) < fromClass.constants.count,
              case .utf8(let methodName) = fromClass.constants[Int(mNameIdx)],
              Int(descIdx) < fromClass.constants.count,
              case .utf8(let descriptor) = fromClass.constants[Int(descIdx)] else {
            return nil
        }
        
        // Load the target class
        guard let targetClass = loadClass(className) else {
            return nil
        }
        
        // Find the method
        if let method = targetClass.methods.first(where: { 
            $0.name == methodName && $0.descriptor == descriptor 
        }) {
            return (targetClass, method)
        }
        
        // Try superclass if not found
        // TODO: Implement superclass method resolution
        
        return nil
    }
    
    func resolveField(classIndex: Int, nameTypeIndex: Int, fromClass: JavaClass) -> (JavaClass, String, String)? {
        // Get class name
        guard classIndex < fromClass.constants.count,
              case .classRef(let nameIndex) = fromClass.constants[classIndex],
              Int(nameIndex) < fromClass.constants.count,
              case .utf8(let className) = fromClass.constants[Int(nameIndex)] else {
            return nil
        }
        
        // Get name and type
        guard nameTypeIndex < fromClass.constants.count,
              case .nameAndType(let mNameIdx, let descIdx) = fromClass.constants[nameTypeIndex],
              Int(mNameIdx) < fromClass.constants.count,
              case .utf8(let fieldName) = fromClass.constants[Int(mNameIdx)],
              Int(descIdx) < fromClass.constants.count,
              case .utf8(let descriptor) = fromClass.constants[Int(descIdx)] else {
            return nil
        }
        
        // Load target class
        guard let targetClass = loadClass(className) else {
            return nil
        }
        
        return (targetClass, fieldName, descriptor)
    }
    
    func getStaticField(className: String, fieldName: String) -> JavaValue? {
        // Check Runtime storage first
        if let val = runtime?.getStaticField(className: className, fieldName: fieldName) {
            return val
        }
        // Fallback to local storage (legacy)
        let key = "\(className).\(fieldName)"
        return staticFields[key]
    }
    
    func setStaticField(className: String, fieldName: String, value: JavaValue) {
        runtime?.setStaticField(className: className, fieldName: fieldName, value: value)
        // Also update local legacy for safety
        let key = "\(className).\(fieldName)"
        staticFields[key] = value
    }
    
    /// Get the bootstrap class loader
    func getClassLoader() -> BootstrapClassLoader? {
        return bootstrapClassLoader
    }
    
    /// Get the current JAR parser
    func getCurrentJAR() -> JARFileParser? {
        return currentJAR
    }
}
