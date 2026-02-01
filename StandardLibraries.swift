import Foundation

/// Provides native implementations of core Java standard library classes
class StandardLibraries {
    weak var jvm: SimpleJVM?
    
    init(jvm: SimpleJVM) {
        self.jvm = jvm
    }
    
    func registerAll(classLoader: BootstrapClassLoader) {
        // java.lang
        registerObject(classLoader)
        registerClass(classLoader)
        registerString(classLoader)
        registerStringBuilder(classLoader)
        registerSystem(classLoader)
        registerMath(classLoader)
        registerInteger(classLoader)
        registerLong(classLoader)
        registerFloat(classLoader)
        registerDouble(classLoader)
        registerBoolean(classLoader)
        registerCharacter(classLoader)
        registerThrowable(classLoader)
        registerException(classLoader)
        registerRuntimeException(classLoader)
        registerThread(classLoader)
        
        // java.io
        registerPrintStream(classLoader)
        registerInputStream(classLoader)
        registerOutputStream(classLoader)
        registerFile(classLoader)
        
        // java.util
        registerArrayList(classLoader)
        registerHashMap(classLoader)
        registerArrays(classLoader)
        registerCollections(classLoader)
        registerOptional(classLoader)
        
        // java.nio
        registerNIO(classLoader)
        
        jvm?.log("[StdLib] Registered \(classLoader.getAllLoadedClasses().count) core classes")
    }
    
    // MARK: - java.lang.Object
    
    private func registerObject(_ cl: BootstrapClassLoader) {
        let obj = JavaClass(name: "java/lang/Object")
        
        // <init>()V
        obj.addMethod(JavaMethod(
            name: "<init>", descriptor: "()V",
            access: AccessFlags.PUBLIC, code: [0xb1],
            isStatic: false, javaClass: obj
        ))
        
        // toString()Ljava/lang/String;
        obj.addMethod(JavaMethod(
            name: "toString", descriptor: "()Ljava/lang/String;",
            access: AccessFlags.PUBLIC, code: [0x01, 0xb0],
            isStatic: false, javaClass: obj
        ))
        
        // hashCode()I
        obj.addMethod(JavaMethod(
            name: "hashCode", descriptor: "()I",
            access: AccessFlags.PUBLIC, code: [0x03, 0xac],
            isStatic: false, javaClass: obj
        ))
        
        // equals(Ljava/lang/Object;)Z
        obj.addMethod(JavaMethod(
            name: "equals", descriptor: "(Ljava/lang/Object;)Z",
            access: AccessFlags.PUBLIC, code: [0x03, 0xac],
            isStatic: false, javaClass: obj
        ))
        
        // getClass()Ljava/lang/Class;
        obj.addMethod(JavaMethod(
            name: "getClass", descriptor: "()Ljava/lang/Class;",
            access: AccessFlags.PUBLIC | AccessFlags.FINAL,
            code: [0x01, 0xb0], isStatic: false, javaClass: obj
        ))
        
        cl.registerClass(obj)
    }
    
    // MARK: - java.lang.Class
    
    private func registerClass(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Class")
        
        cls.addMethod(JavaMethod(
            name: "getName", descriptor: "()Ljava/lang/String;",
            access: AccessFlags.PUBLIC, code: [0x01, 0xb0],
            isStatic: false, javaClass: cls
        ))
        
        cls.addMethod(JavaMethod(
            name: "forName", descriptor: "(Ljava/lang/String;)Ljava/lang/Class;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x01, 0xb0], isStatic: true, javaClass: cls
        ))
        
        cl.registerClass(cls)
    }
    
    // MARK: - java.lang.String
    
    private func registerString(_ cl: BootstrapClassLoader) {
        let str = JavaClass(name: "java/lang/String")
        
        str.addMethod(JavaMethod(
            name: "<init>", descriptor: "()V",
            access: AccessFlags.PUBLIC, code: [0xb1],
            isStatic: false, javaClass: str
        ))
        
        str.addMethod(JavaMethod(
            name: "<init>", descriptor: "([C)V",
            access: AccessFlags.PUBLIC, code: [0xb1],
            isStatic: false, javaClass: str
        ))
        
        str.addMethod(JavaMethod(
            name: "length", descriptor: "()I",
            access: AccessFlags.PUBLIC, code: [0x03, 0xac],
            isStatic: false, javaClass: str
        ))
        
        str.addMethod(JavaMethod(
            name: "charAt", descriptor: "(I)C",
            access: AccessFlags.PUBLIC, code: [0x03, 0xac],
            isStatic: false, javaClass: str
        ))
        
        str.addMethod(JavaMethod(
            name: "equals", descriptor: "(Ljava/lang/Object;)Z",
            access: AccessFlags.PUBLIC, code: [0x03, 0xac],
            isStatic: false, javaClass: str
        ))
        
        str.addMethod(JavaMethod(
            name: "valueOf", descriptor: "(I)Ljava/lang/String;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x01, 0xb0], isStatic: true, javaClass: str
        ))
        
        str.addMethod(JavaMethod(
            name: "valueOf", descriptor: "(Ljava/lang/Object;)Ljava/lang/String;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x01, 0xb0], isStatic: true, javaClass: str
        ))
        
        cl.registerClass(str)
    }
    
    // MARK: - java.lang.StringBuilder
    
    private func registerStringBuilder(_ cl: BootstrapClassLoader) {
        let sb = JavaClass(name: "java/lang/StringBuilder")
        
        sb.addMethod(JavaMethod(
            name: "<init>", descriptor: "()V",
            access: AccessFlags.PUBLIC, code: [0xb1],
            isStatic: false, javaClass: sb
        ))
        
        sb.addMethod(JavaMethod(
            name: "append", descriptor: "(Ljava/lang/String;)Ljava/lang/StringBuilder;",
            access: AccessFlags.PUBLIC, code: [0x2a, 0xb0],
            isStatic: false, javaClass: sb
        ))
        
        sb.addMethod(JavaMethod(
            name: "append", descriptor: "(I)Ljava/lang/StringBuilder;",
            access: AccessFlags.PUBLIC, code: [0x2a, 0xb0],
            isStatic: false, javaClass: sb
        ))
        
        sb.addMethod(JavaMethod(
            name: "toString", descriptor: "()Ljava/lang/String;",
            access: AccessFlags.PUBLIC, code: [0x01, 0xb0],
            isStatic: false, javaClass: sb
        ))
        
        cl.registerClass(sb)
    }
    
    // MARK: - java.lang.System
    
    private func registerSystem(_ cl: BootstrapClassLoader) {
        let sys = JavaClass(name: "java/lang/System")
        
        sys.addField(JavaField(
            name: "out", descriptor: "Ljava/io/PrintStream;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.FINAL
        ))
        
        sys.addField(JavaField(
            name: "err", descriptor: "Ljava/io/PrintStream;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.FINAL
        ))
        
        sys.addField(JavaField(
            name: "in", descriptor: "Ljava/io/InputStream;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.FINAL
        ))
        
        sys.addMethod(JavaMethod(
            name: "currentTimeMillis", descriptor: "()J",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.NATIVE,
            code: [0x09, 0xad], isStatic: true, javaClass: sys
        ))
        
        sys.addMethod(JavaMethod(
            name: "nanoTime", descriptor: "()J",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.NATIVE,
            code: [0x09, 0xad], isStatic: true, javaClass: sys
        ))
        
        sys.addMethod(JavaMethod(
            name: "exit", descriptor: "(I)V",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0xb1], isStatic: true, javaClass: sys
        ))
        
        sys.addMethod(JavaMethod(
            name: "getProperty", descriptor: "(Ljava/lang/String;)Ljava/lang/String;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x01, 0xb0], isStatic: true, javaClass: sys
        ))
        
        sys.addMethod(JavaMethod(
            name: "arraycopy", descriptor: "(Ljava/lang/Object;ILjava/lang/Object;II)V",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.NATIVE,
            code: [0xb1], isStatic: true, javaClass: sys
        ))
        
        cl.registerClass(sys)
    }
    
    // MARK: - java.lang.Math
    
    private func registerMath(_ cl: BootstrapClassLoader) {
        let math = JavaClass(name: "java/lang/Math")
        
        math.addMethod(JavaMethod(
            name: "abs", descriptor: "(I)I",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x1a, 0xac], isStatic: true, javaClass: math
        ))
        
        math.addMethod(JavaMethod(
            name: "abs", descriptor: "(D)D",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x26, 0xaf], isStatic: true, javaClass: math
        ))
        
        math.addMethod(JavaMethod(
            name: "max", descriptor: "(II)I",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x1a, 0xac], isStatic: true, javaClass: math
        ))
        
        math.addMethod(JavaMethod(
            name: "min", descriptor: "(II)I",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x1a, 0xac], isStatic: true, javaClass: math
        ))
        
        math.addMethod(JavaMethod(
            name: "random", descriptor: "()D",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x0e, 0xaf], isStatic: true, javaClass: math
        ))
        
        math.addMethod(JavaMethod(
            name: "sqrt", descriptor: "(D)D",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x26, 0xaf], isStatic: true, javaClass: math
        ))
        
        math.addMethod(JavaMethod(
            name: "pow", descriptor: "(DD)D",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x26, 0xaf], isStatic: true, javaClass: math
        ))
        
        math.addMethod(JavaMethod(
            name: "floor", descriptor: "(D)D",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x26, 0xaf], isStatic: true, javaClass: math
        ))
        
        math.addMethod(JavaMethod(
            name: "ceil", descriptor: "(D)D",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x26, 0xaf], isStatic: true, javaClass: math
        ))
        
        cl.registerClass(math)
    }
    
    // MARK: - Wrapper Classes
    
    private func registerInteger(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Integer")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(I)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "intValue", descriptor: "()I", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "valueOf", descriptor: "(I)Ljava/lang/Integer;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "parseInt", descriptor: "(Ljava/lang/String;)I", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x03, 0xac], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerLong(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Long")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(J)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "longValue", descriptor: "()J", access: AccessFlags.PUBLIC, code: [0x09, 0xad], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "valueOf", descriptor: "(J)Ljava/lang/Long;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerFloat(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Float")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(F)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "floatValue", descriptor: "()F", access: AccessFlags.PUBLIC, code: [0x0b, 0xae], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "valueOf", descriptor: "(F)Ljava/lang/Float;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerDouble(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Double")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(D)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "doubleValue", descriptor: "()D", access: AccessFlags.PUBLIC, code: [0x0e, 0xaf], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "valueOf", descriptor: "(D)Ljava/lang/Double;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerBoolean(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Boolean")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Z)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "booleanValue", descriptor: "()Z", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "valueOf", descriptor: "(Z)Ljava/lang/Boolean;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerCharacter(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Character")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(C)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "charValue", descriptor: "()C", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - Exception Classes
    
    private func registerThrowable(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Throwable")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getMessage", descriptor: "()Ljava/lang/String;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "printStackTrace", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerException(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Exception")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerRuntimeException(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/RuntimeException")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerThread(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/lang/Thread")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "start", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "run", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "currentThread", descriptor: "()Ljava/lang/Thread;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "sleep", descriptor: "(J)V", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - java.io
    
    private func registerPrintStream(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/io/PrintStream")
        cls.addMethod(JavaMethod(name: "println", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "println", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "println", descriptor: "(I)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "println", descriptor: "(Ljava/lang/Object;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "print", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "printf", descriptor: "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/io/PrintStream;", access: AccessFlags.PUBLIC, code: [0x2a, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerInputStream(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/io/InputStream")
        cls.addMethod(JavaMethod(name: "read", descriptor: "()I", access: AccessFlags.PUBLIC | AccessFlags.ABSTRACT, code: [0x02, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "close", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerOutputStream(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/io/OutputStream")
        cls.addMethod(JavaMethod(name: "write", descriptor: "(I)V", access: AccessFlags.PUBLIC | AccessFlags.ABSTRACT, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "close", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "flush", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerFile(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/io/File")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "exists", descriptor: "()Z", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "isDirectory", descriptor: "()Z", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "isFile", descriptor: "()Z", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getName", descriptor: "()Ljava/lang/String;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getPath", descriptor: "()Ljava/lang/String;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getAbsolutePath", descriptor: "()Ljava/lang/String;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - java.util
    
    private func registerArrayList(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/util/ArrayList")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "add", descriptor: "(Ljava/lang/Object;)Z", access: AccessFlags.PUBLIC, code: [0x04, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "get", descriptor: "(I)Ljava/lang/Object;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "size", descriptor: "()I", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "isEmpty", descriptor: "()Z", access: AccessFlags.PUBLIC, code: [0x04, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "remove", descriptor: "(I)Ljava/lang/Object;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "clear", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerHashMap(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/util/HashMap")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "put", descriptor: "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "get", descriptor: "(Ljava/lang/Object;)Ljava/lang/Object;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "containsKey", descriptor: "(Ljava/lang/Object;)Z", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "size", descriptor: "()I", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerArrays(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/util/Arrays")
        cls.addMethod(JavaMethod(name: "asList", descriptor: "([Ljava/lang/Object;)Ljava/util/List;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "sort", descriptor: "([I)V", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "toString", descriptor: "([I)Ljava/lang/String;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerCollections(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/util/Collections")
        cls.addMethod(JavaMethod(name: "emptyList", descriptor: "()Ljava/util/List;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "emptyMap", descriptor: "()Ljava/util/Map;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "singletonList", descriptor: "(Ljava/lang/Object;)Ljava/util/List;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerOptional(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "java/util/Optional")
        cls.addMethod(JavaMethod(name: "empty", descriptor: "()Ljava/util/Optional;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "of", descriptor: "(Ljava/lang/Object;)Ljava/util/Optional;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "isPresent", descriptor: "()Z", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "get", descriptor: "()Ljava/lang/Object;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - java.nio

    
    private func registerNIO(_ cl: BootstrapClassLoader) {
        // java.nio.Buffer
        let buffer = JavaClass(name: "java/nio/Buffer")
        buffer.addMethod(JavaMethod(name: "position", descriptor: "(I)Ljava/nio/Buffer;", access: AccessFlags.PUBLIC, code: [0xb0], isStatic: false, javaClass: buffer)) // Stub returns self
        buffer.addMethod(JavaMethod(name: "limit", descriptor: "(I)Ljava/nio/Buffer;", access: AccessFlags.PUBLIC, code: [0xb0], isStatic: false, javaClass: buffer))
        buffer.addMethod(JavaMethod(name: "flip", descriptor: "()Ljava/nio/Buffer;", access: AccessFlags.PUBLIC, code: [0xb0], isStatic: false, javaClass: buffer))
        buffer.addMethod(JavaMethod(name: "clear", descriptor: "()Ljava/nio/Buffer;", access: AccessFlags.PUBLIC, code: [0xb0], isStatic: false, javaClass: buffer))
        buffer.addMethod(JavaMethod(name: "rewind", descriptor: "()Ljava/nio/Buffer;", access: AccessFlags.PUBLIC, code: [0xb0], isStatic: false, javaClass: buffer))
        cl.registerClass(buffer)
        
        // java.nio.ByteBuffer
        let byteBuffer = JavaClass(name: "java/nio/ByteBuffer")
        byteBuffer.addMethod(JavaMethod(name: "allocateDirect", descriptor: "(I)Ljava/nio/ByteBuffer;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: byteBuffer))
        byteBuffer.addMethod(JavaMethod(name: "put", descriptor: "(B)Ljava/nio/ByteBuffer;", access: AccessFlags.PUBLIC, code: [0x2a, 0xb0], isStatic: false, javaClass: byteBuffer)) // returns self
        byteBuffer.addMethod(JavaMethod(name: "put", descriptor: "([B)Ljava/nio/ByteBuffer;", access: AccessFlags.PUBLIC, code: [0x2a, 0xb0], isStatic: false, javaClass: byteBuffer))
        byteBuffer.addMethod(JavaMethod(name: "get", descriptor: "()B", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: byteBuffer))
        byteBuffer.addMethod(JavaMethod(name: "order", descriptor: "(Ljava/nio/ByteOrder;)Ljava/nio/ByteBuffer;", access: AccessFlags.PUBLIC, code: [0x2a, 0xb0], isStatic: false, javaClass: byteBuffer))
        byteBuffer.addMethod(JavaMethod(name: "asIntBuffer", descriptor: "()Ljava/nio/IntBuffer;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: byteBuffer))
        byteBuffer.addMethod(JavaMethod(name: "asFloatBuffer", descriptor: "()Ljava/nio/FloatBuffer;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: byteBuffer))
        cl.registerClass(byteBuffer)
        
        // java.nio.IntBuffer
        let intBuffer = JavaClass(name: "java/nio/IntBuffer")
        intBuffer.addMethod(JavaMethod(name: "put", descriptor: "(I)Ljava/nio/IntBuffer;", access: AccessFlags.PUBLIC, code: [0x2a, 0xb0], isStatic: false, javaClass: intBuffer))
        intBuffer.addMethod(JavaMethod(name: "put", descriptor: "([I)Ljava/nio/IntBuffer;", access: AccessFlags.PUBLIC, code: [0x2a, 0xb0], isStatic: false, javaClass: intBuffer))
        intBuffer.addMethod(JavaMethod(name: "get", descriptor: "()I", access: AccessFlags.PUBLIC, code: [0x03, 0xac], isStatic: false, javaClass: intBuffer))
        cl.registerClass(intBuffer)

        // java.nio.FloatBuffer
        let floatBuffer = JavaClass(name: "java/nio/FloatBuffer")
        floatBuffer.addMethod(JavaMethod(name: "put", descriptor: "(F)Ljava/nio/FloatBuffer;", access: AccessFlags.PUBLIC, code: [0x2a, 0xb0], isStatic: false, javaClass: floatBuffer))
        floatBuffer.addMethod(JavaMethod(name: "put", descriptor: "([F)Ljava/nio/FloatBuffer;", access: AccessFlags.PUBLIC, code: [0x2a, 0xb0], isStatic: false, javaClass: floatBuffer))
        cl.registerClass(floatBuffer)
        
        // java.nio.ByteOrder
        let byteOrder = JavaClass(name: "java/nio/ByteOrder")
        byteOrder.addMethod(JavaMethod(name: "nativeOrder", descriptor: "()Ljava/nio/ByteOrder;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: byteOrder))
        cl.registerClass(byteOrder)
    }
}
