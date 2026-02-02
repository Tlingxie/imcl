import Foundation

/// Implementations of LWJGL Native Libraries (GLFW, OpenGL, OpenAL)
class LWJGLLibrary {
    weak var jvm: SimpleJVM?
    
    init(jvm: SimpleJVM) {
        self.jvm = jvm
    }
    
    func registerAll(classLoader: BootstrapClassLoader) {
        // org.lwjgl.glfw
        registerGLFW(classLoader)
        registerGLFWErrorCallback(classLoader)
        registerGLFWKeyCallback(classLoader)
        registerGLFWWindowCloseCallback(classLoader)
        
        // org.lwjgl.opengl
        registerGL11(classLoader)
        registerGL(classLoader)
        
        // org.lwjgl.openal
        registerAL10(classLoader)
        registerALC10(classLoader)
        registerAL(classLoader)
        
        // org.lwjgl.system
        registerMemoryUtil(classLoader)
        
        jvm?.log("[LWJGL] Registered org.lwjgl.* stubs")
    }
    
    // MARK: - org.lwjgl.glfw.GLFW
    
    private func registerGLFW(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "org/lwjgl/glfw/GLFW")
        
        // boolean glfwInit()
        cls.addMethod(JavaMethod(
            name: "glfwInit", descriptor: "()Z",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x04, 0xac], // iconst_1 (true), ireturn
            isStatic: true, javaClass: cls
        ))
        
        // void glfwTerminate()
        cls.addMethod(JavaMethod(
            name: "glfwTerminate", descriptor: "()V",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0xb1], isStatic: true, javaClass: cls
        ))
        
        // long glfwCreateWindow(int width, int height, CharSequence title, long monitor, long share)
        cls.addMethod(JavaMethod(
            name: "glfwCreateWindow", descriptor: "(IILjava/lang/CharSequence;JJ)J",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            // push long 1 (window handle), lreturn
            code: [0x09, 0xad], 
            isStatic: true, javaClass: cls
        ))
        
        // void glfwMakeContextCurrent(long window)
        cls.addMethod(JavaMethod(
            name: "glfwMakeContextCurrent", descriptor: "(J)V",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0xb1], isStatic: true, javaClass: cls
        ))
        
        // void glfwShowWindow(long window)
        cls.addMethod(JavaMethod(
            name: "glfwShowWindow", descriptor: "(J)V",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0xb1], isStatic: true, javaClass: cls
        ))
        
        // void glfwSwapBuffers(long window)
        cls.addMethod(JavaMethod(
            name: "glfwSwapBuffers", descriptor: "(J)V",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.NATIVE,
            code: [0xb1], isStatic: true, javaClass: cls
        ))
        
        // void glfwPollEvents()
        cls.addMethod(JavaMethod(
            name: "glfwPollEvents", descriptor: "()V",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.NATIVE,
            code: [0xb1], isStatic: true, javaClass: cls
        ))
        
        // boolean glfwWindowShouldClose(long window)
        cls.addMethod(JavaMethod(
            name: "glfwWindowShouldClose", descriptor: "(J)Z",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC, // Kept as bytecode stub returning false
            code: [0x03, 0xac], // iconst_0 (false), ireturn
            isStatic: true, javaClass: cls
        ))
        
        // long glfwSetErrorCallback(GLFWErrorCallbackI callback)
        cls.addMethod(JavaMethod(
            name: "glfwSetErrorCallback", descriptor: "(Lorg/lwjgl/glfw/GLFWErrorCallbackI;)Lorg/lwjgl/glfw/GLFWErrorCallback;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x01, 0xb0], // aconst_null, areturn
            isStatic: true, javaClass: cls
        ))
        
        cl.registerClass(cls)
    }
    
    private func registerGLFWErrorCallback(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "org/lwjgl/glfw/GLFWErrorCallback")
        cls.addMethod(JavaMethod(name: "createPrint", descriptor: "(Ljava/io/PrintStream;)Lorg/lwjgl/glfw/GLFWErrorCallback;", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x01, 0xb0], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
        
        // Interfaces
        let iface = JavaClass(name: "org/lwjgl/glfw/GLFWErrorCallbackI")
        cl.registerClass(iface)
    }
    
    private func registerGLFWKeyCallback(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "org/lwjgl/glfw/GLFWKeyCallback")
        cl.registerClass(cls)
        
        let iface = JavaClass(name: "org/lwjgl/glfw/GLFWKeyCallbackI")
        cl.registerClass(iface)
    }
    
    // ... (rest of file)

    // MARK: - Update inside registerGL11 for glTexImage2D
    
    /* 
       Note: Need to apply this change to registerGL11 method separately or via multi-chunk if needed.
       Since I'm only allowed one chunk per call unless multi is used (which I don't see in my tools list explicitly as a single unified edit but I can do another call).
       Wait, I can only edit contiguous blocks. 
       glfwSwapBuffers and glfwPollEvents are close. glTexImage2D is far away.
       I will edit registerGLFW now and then glTexImage2D in next call.
    */
    
    private func registerGLFWWindowCloseCallback(_ cl: BootstrapClassLoader) {
        let iface = JavaClass(name: "org/lwjgl/glfw/GLFWWindowCloseCallbackI")
        cl.registerClass(iface)
    }
    
    // MARK: - org.lwjgl.opengl
    
    private func registerGL(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "org/lwjgl/opengl/GL")
        
        // GLCapabilities createCapabilities()
        cls.addMethod(JavaMethod(
            name: "createCapabilities", descriptor: "()Lorg/lwjgl/opengl/GLCapabilities;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x01, 0xb0], // aconst_null (should return object stub really), areturn
            isStatic: true, javaClass: cls
        ))
        
        cl.registerClass(cls)
        
        let caps = JavaClass(name: "org/lwjgl/opengl/GLCapabilities")
        cl.registerClass(caps)
    }

    private func registerGL11(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "org/lwjgl/opengl/GL11")
        
        // Mark rendering-critical methods as NATIVE so they go to invokeNative
        let NATIVE_STATIC = AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.NATIVE
        let STATIC = AccessFlags.PUBLIC | AccessFlags.STATIC
        
        // Clear operations
        cls.addMethod(JavaMethod(name: "glClear", descriptor: "(I)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glClearColor", descriptor: "(FFFF)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        
        // Enable/Disable (no-op for now)
        cls.addMethod(JavaMethod(name: "glEnable", descriptor: "(I)V", access: STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glDisable", descriptor: "(I)V", access: STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        
        // Viewport
        cls.addMethod(JavaMethod(name: "glViewport", descriptor: "(IIII)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        
        // Error handling
        cls.addMethod(JavaMethod(name: "glGetError", descriptor: "()I", access: STATIC, code: [0x03, 0xac], isStatic: true, javaClass: cls))
        
        // Texture operations
        cls.addMethod(JavaMethod(name: "glGenTextures", descriptor: "([I)V", access: STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glBindTexture", descriptor: "(II)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glTexImage2D", descriptor: "(IIIIIIIILjava/nio/ByteBuffer;)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glTexParameteri", descriptor: "(III)V", access: STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        
        // Color operations
        cls.addMethod(JavaMethod(name: "glColor3f", descriptor: "(FFF)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glColor4f", descriptor: "(FFFF)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        
        // Immediate mode rendering
        cls.addMethod(JavaMethod(name: "glBegin", descriptor: "(I)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glEnd", descriptor: "()V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glVertex2f", descriptor: "(FF)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glVertex3f", descriptor: "(FFF)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glTexCoord2f", descriptor: "(FF)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glNormal3f", descriptor: "(FFF)V", access: STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        
        // Matrix operations
        cls.addMethod(JavaMethod(name: "glMatrixMode", descriptor: "(I)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glLoadIdentity", descriptor: "()V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glPushMatrix", descriptor: "()V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glPopMatrix", descriptor: "()V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glTranslatef", descriptor: "(FFF)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glScalef", descriptor: "(FFF)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glRotatef", descriptor: "(FFFF)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glOrtho", descriptor: "(DDDDDD)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glFrustum", descriptor: "(DDDDDD)V", access: NATIVE_STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        
        // Blend operations
        cls.addMethod(JavaMethod(name: "glBlendFunc", descriptor: "(II)V", access: STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glAlphaFunc", descriptor: "(IF)V", access: STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glDepthFunc", descriptor: "(I)V", access: STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "glDepthMask", descriptor: "(Z)V", access: STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        
        cl.registerClass(cls)
    }
    
    // MARK: - org.lwjgl.openal
    
    private func registerAL(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "org/lwjgl/openal/AL")
        
        // ALCapabilities createCapabilities(ALCCapabilities capabilities)
        cls.addMethod(JavaMethod(
            name: "createCapabilities", descriptor: "(Lorg/lwjgl/openal/ALCCapabilities;)Lorg/lwjgl/openal/ALCapabilities;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x01, 0xb0],
            isStatic: true, javaClass: cls
        ))
        
        cl.registerClass(cls)
        
        cl.registerClass(JavaClass(name: "org/lwjgl/openal/ALCapabilities"))
    }
    
    private func registerALC10(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "org/lwjgl/openal/ALC10")
        
        // long alcOpenDevice(CharSequence deviceSpecifier)
        cls.addMethod(JavaMethod(
            name: "alcOpenDevice", descriptor: "(Ljava/lang/CharSequence;)J",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x09, 0xad], // lconst_1, lreturn
            isStatic: true, javaClass: cls
        ))
        
        // long alcCreateContext(long device, IntBuffer attrList)
        cls.addMethod(JavaMethod(
            name: "alcCreateContext", descriptor: "(JLjava/nio/IntBuffer;)J",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x09, 0xad], // lconst_1, lreturn
            isStatic: true, javaClass: cls
        ))
        
        // boolean alcMakeContextCurrent(long context)
        cls.addMethod(JavaMethod(
            name: "alcMakeContextCurrent", descriptor: "(J)Z",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x04, 0xac], // iconst_1 (true), ireturn
            isStatic: true, javaClass: cls
        ))
        
        // ALCCapabilities alcCreateCapabilities(long device)
        cls.addMethod(JavaMethod(
            name: "alcCreateCapabilities", descriptor: "(J)Lorg/lwjgl/openal/ALCCapabilities;",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x01, 0xb0], // null
            isStatic: true, javaClass: cls
        ))

        cl.registerClass(cls)
        cl.registerClass(JavaClass(name: "org/lwjgl/openal/ALCCapabilities"))
    }
    
    private func registerAL10(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "org/lwjgl/openal/AL10")
        
        // int alGetError()
        cls.addMethod(JavaMethod(
            name: "alGetError", descriptor: "()I",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x03, 0xac], // iconst_0 (no error)
            isStatic: true, javaClass: cls
        ))
        
        // void alGenSources(int[] sources)
        cls.addMethod(JavaMethod(
            name: "alGenSources", descriptor: "([I)V",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0xb1], isStatic: true, javaClass: cls
        ))
        
        // void alGenBuffers(int[] buffers)
        cls.addMethod(JavaMethod(
            name: "alGenBuffers", descriptor: "([I)V",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0xb1], isStatic: true, javaClass: cls
        ))
        
        cl.registerClass(cls)
    }
    
    // MARK: - org.lwjgl.system
    
    private func registerMemoryUtil(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "org/lwjgl/system/MemoryUtil")
        
        // long NULL
        cls.addField(JavaField(
            name: "NULL", descriptor: "J",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC | AccessFlags.FINAL
        ))
        
        // long memAddress(ByteBuffer buffer)
        cls.addMethod(JavaMethod(
            name: "memAddress", descriptor: "(Ljava/nio/ByteBuffer;)J",
            access: AccessFlags.PUBLIC | AccessFlags.STATIC,
            code: [0x0a, 0xad], // lconst_1 (fake address), lreturn
            isStatic: true, javaClass: cls
        ))
        
        cl.registerClass(cls)
    }
}
