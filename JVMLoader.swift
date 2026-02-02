import Foundation

/// JVMLoader - Simplified loader for embedded JVM
/// For full JNI support, import the actual JNI headers via bridging header
class JVMLoader {
    static let shared = JVMLoader()
    
    private var jvmHandle: UnsafeMutableRawPointer?
    private var isLoaded = false
    
    private init() {}
    
    // MARK: - JRE Path
    
    /// Get path to embedded JRE
    func getJREPath() -> URL? {
        print("[JVMLoader] Searching for JRE...")
        
        // Check in Documents for extracted JRE
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let jrePath = documentsPath.appendingPathComponent("jre")
        let libjliPath = jrePath.appendingPathComponent("lib/libjli.dylib")
        
        print("[JVMLoader] Documents JRE path: \(jrePath.path)")
        print("[JVMLoader] Looking for: \(libjliPath.path)")
        
        if FileManager.default.fileExists(atPath: libjliPath.path) {
            print("[JVMLoader] Found extracted JRE in Documents!")
            return jrePath
        }
        
        // Try to extract from bundle
        print("[JVMLoader] JRE not in Documents, trying to extract from bundle...")
        if extractBundledJRE() {
            // Check again after extraction
            if FileManager.default.fileExists(atPath: libjliPath.path) {
                print("[JVMLoader] JRE extracted successfully!")
                return jrePath
            }
        }
        
        // Check in app bundle (if added as folder reference)
        if let bundlePath = Bundle.main.resourcePath {
            let bundleJRE = URL(fileURLWithPath: bundlePath).appendingPathComponent("jre")
            let bundleLibjli = bundleJRE.appendingPathComponent("lib/libjli.dylib")
            print("[JVMLoader] Bundle JRE path: \(bundleJRE.path)")
            if FileManager.default.fileExists(atPath: bundleLibjli.path) {
                print("[JVMLoader] Found JRE in bundle!")
                return bundleJRE
            }
        }
        
        print("[JVMLoader] JRE not found anywhere!")
        return nil
    }
    
    /// Extract jre.zip from bundle to Documents directory
    func extractBundledJRE() -> Bool {
        guard let zipURL = Bundle.main.url(forResource: "jre", withExtension: "zip") else {
            print("[JVMLoader] jre.zip not found in bundle")
            return false
        }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let jrePath = documentsPath.appendingPathComponent("jre")
        
        // Check if already extracted
        if FileManager.default.fileExists(atPath: jrePath.appendingPathComponent("lib/libjli.dylib").path) {
            print("[JVMLoader] JRE already extracted")
            return true
        }
        
        print("[JVMLoader] Extracting JRE from bundle to: \(jrePath.path)")
        
        // Create jre directory
        try? FileManager.default.removeItem(at: jrePath)
        try? FileManager.default.createDirectory(at: jrePath, withIntermediateDirectories: true)
        
        #if os(macOS)
        // On macOS, use Process to call unzip
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        process.arguments = ["-o", zipURL.path, "-d", jrePath.path]
        
        do {
            try process.run()
            process.waitUntilExit()
            
            if process.terminationStatus == 0 {
                print("[JVMLoader] JRE extracted successfully")
                return true
            }
        } catch {
            print("[JVMLoader] unzip failed: \(error)")
        }
        #else
        // On iOS, use pure Swift zip extraction
        print("[JVMLoader] Starting iOS zip extraction...")
        
        do {
            let zipData = try Data(contentsOf: zipURL)
            print("[JVMLoader] Loaded zip file: \(zipData.count) bytes")
            
            // Use FileManager to extract
            let tempZipPath = documentsPath.appendingPathComponent("_temp_jre.zip")
            try zipData.write(to: tempZipPath)
            
            // Try using Coordinator for extraction (iOS 16+)
            if #available(iOS 16.0, *) {
                // iOS 16 has built-in zip handling but not directly exposed
                // Use legacy approach instead
            }
            
            // Manual zip extraction using command line via FileHandle
            // Since iOS doesn't have unzip, we need to use a different approach
            // For now, copy the zip and provide instructions
            
            // Actually, let's try to use the ditto command if available
            // Or use the Archive class from third-party
            
            // Simple approach: Use files app hint + provide directory structure
            let destZip = documentsPath.appendingPathComponent("jre.zip")
            try? FileManager.default.removeItem(at: destZip)
            try FileManager.default.copyItem(at: zipURL, to: destZip)
            
            print("[JVMLoader] ⚠️ ZIP extraction on iOS requires manual step:")
            print("[JVMLoader] 1. Open the Files app on your device")
            print("[JVMLoader] 2. Go to: On My iPhone > imcl")
            print("[JVMLoader] 3. Tap on jre.zip to extract it")
            print("[JVMLoader] 4. Re-launch the game after extraction")
            
            // Clean up temp
            try? FileManager.default.removeItem(at: tempZipPath)
            
            return false
        } catch {
            print("[JVMLoader] Failed to process zip: \(error)")
        }
        #endif
        
        return false
    }
    
    // MARK: - Load JVM
    
    /// Load the JVM library using dlopen
    func loadJVM() -> Bool {
        guard let jrePath = getJREPath() else {
            print("[JVMLoader] JRE not found")
            return false
        }
        
        // Path to libjli.dylib or libjvm.dylib
        let libjliPath = jrePath.appendingPathComponent("lib/libjli.dylib")
        let libjvmPath = jrePath.appendingPathComponent("lib/server/libjvm.dylib")
        
        // Try libjli first (preferred for iOS)
        var libPath = libjliPath.path
        if !FileManager.default.fileExists(atPath: libPath) {
            libPath = libjvmPath.path
        }
        
        // Also check lib/jli/ subdirectory
        if !FileManager.default.fileExists(atPath: libPath) {
            let altPath = jrePath.appendingPathComponent("lib/jli/libjli.dylib").path
            if FileManager.default.fileExists(atPath: altPath) {
                libPath = altPath
            }
        }
        
        guard FileManager.default.fileExists(atPath: libPath) else {
            print("[JVMLoader] JVM library not found")
            print("[JVMLoader] Searched: \(libjliPath.path)")
            print("[JVMLoader] Searched: \(libjvmPath.path)")
            return false
        }
        
        print("[JVMLoader] Loading JVM from: \(libPath)")
        
        // Load the library
        jvmHandle = dlopen(libPath, RTLD_NOW | RTLD_GLOBAL)
        
        if jvmHandle == nil {
            if let error = dlerror() {
                print("[JVMLoader] dlopen failed: \(String(cString: error))")
            }
            return false
        }
        
        isLoaded = true
        print("[JVMLoader] JVM library loaded successfully")
        return true
    }
    
    // MARK: - Check Status
    
    func isJVMLoaded() -> Bool {
        return isLoaded && jvmHandle != nil
    }
    
    // MARK: - Create JVM (Stub - requires JNI bridging header)
    
    /// Create a new JVM instance
    /// Note: Full implementation requires JNI headers via bridging header
    func createJVM(classpath: String, options: [String] = []) -> Bool {
        guard jvmHandle != nil else {
            print("[JVMLoader] JVM library not loaded")
            return false
        }
        
        // Get JNI_CreateJavaVM function pointer
        guard let createVMPtr = dlsym(jvmHandle, "JNI_CreateJavaVM") else {
            if let error = dlerror() {
                print("[JVMLoader] Could not find JNI_CreateJavaVM: \(String(cString: error))")
            }
            return false
        }
        
        print("[JVMLoader] Found JNI_CreateJavaVM at: \(createVMPtr)")
        print("[JVMLoader] Classpath: \(classpath)")
        print("[JVMLoader] Options: \(options)")
        
        // TODO: Actual JVM creation requires proper JNI header integration
        // For now, we've verified the library loads and has the symbol
        print("[JVMLoader] JVM creation requires JNI bridging header")
        print("[JVMLoader] Add jni.h via Objective-C bridging header for full support")
        
        return true
    }
    
    // MARK: - Execute Main (Stub)
    
    /// Execute a main class
    func executeMain(className: String, args: [String] = []) -> Bool {
        print("[JVMLoader] executeMain called for: \(className)")
        print("[JVMLoader] Args: \(args)")
        print("[JVMLoader] Full JNI integration pending")
        return false
    }
    
    // MARK: - Cleanup
    
    func destroyJVM() {
        if let handle = jvmHandle {
            dlclose(handle)
        }
        jvmHandle = nil
        isLoaded = false
        print("[JVMLoader] JVM unloaded")
    }
    
    // MARK: - Get Symbol
    
    /// Get a symbol from the loaded JVM library
    func getSymbol(_ name: String) -> UnsafeMutableRawPointer? {
        guard let handle = jvmHandle else { return nil }
        return dlsym(handle, name)
    }
}
