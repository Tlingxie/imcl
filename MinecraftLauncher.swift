import Foundation

/// Minecraft Launcher Core
class MinecraftLauncher: ObservableObject {
    @Published var versions: [MinecraftVersion] = []
    @Published var installedVersions: Set<String> = []
    @Published var selectedVersion: MinecraftVersion?
    @Published var accounts: [MinecraftAccount] = []
    @Published var selectedAccount: MinecraftAccount?
    @Published var isLoading = false
    @Published var isRunning = false
    @Published var downloadProgress: Double = 0
    @Published var statusMessage = "Ready"
    @Published var logs: [String] = []
    
    private let versionsURL = "https://launchermeta.mojang.com/mc/game/version_manifest_v2.json"
    private var gameDirectory: URL
    private var jvm: SimpleJVM?
    
    init() {
        gameDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("minecraft")
        
        // Create game directory
        try? FileManager.default.createDirectory(at: gameDirectory, withIntermediateDirectories: true)
        
        // Load saved data
        loadAccounts()
        loadInstalledVersions()
        
        // Initialize JVM
        jvm = SimpleJVM()
        
        // Fetch versions
        Task {
            await fetchVersions()
        }
    }
    
    // MARK: - Version Management
    
    func fetchVersions() async {
        await MainActor.run { 
            isLoading = true 
            statusMessage = "Fetching versions..."
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: URL(string: versionsURL)!)
            let manifest = try JSONDecoder().decode(VersionManifest.self, from: data)
            
            await MainActor.run {
                self.versions = manifest.versions
                self.isLoading = false
                self.statusMessage = "Found \(manifest.versions.count) versions"
                self.log("Loaded \(manifest.versions.count) Minecraft versions")
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
                self.statusMessage = "Failed to fetch versions"
                self.log("Error: \(error.localizedDescription)")
            }
        }
    }
    
    func isVersionInstalled(_ version: MinecraftVersion) -> Bool {
        return installedVersions.contains(version.id)
    }
    
    // MARK: - Download & Install
    
    func downloadVersion(_ version: MinecraftVersion) async {
        // Check if already installed
        if isVersionInstalled(version) {
            log("\(version.id) is already installed")
            await MainActor.run {
                statusMessage = "\(version.id) ready"
            }
            return
        }
        
        await MainActor.run {
            isLoading = true
            downloadProgress = 0
            statusMessage = "Downloading \(version.id)..."
        }
        
        log("Starting download for \(version.id)")
        
        do {
            // 1. Fetch version JSON
            await MainActor.run { downloadProgress = 0.1 }
            let (versionData, _) = try await URLSession.shared.data(from: URL(string: version.url)!)
            let versionInfo = try JSONDecoder().decode(VersionInfo.self, from: versionData)
            
            // 2. Create version directory
            let versionDir = gameDirectory.appendingPathComponent("versions/\(version.id)")
            try FileManager.default.createDirectory(at: versionDir, withIntermediateDirectories: true)
            
            // Save version JSON
            try versionData.write(to: versionDir.appendingPathComponent("\(version.id).json"))
            await MainActor.run { downloadProgress = 0.2 }
            
            // 3. Download client JAR
            log("Downloading client.jar...")
            let clientURL = URL(string: versionInfo.downloads.client.url)!
            let (clientData, _) = try await URLSession.shared.data(from: clientURL)
            try clientData.write(to: versionDir.appendingPathComponent("\(version.id).jar"))
            await MainActor.run { downloadProgress = 0.5 }
            
            log("Downloaded client.jar (\(clientData.count / 1024 / 1024) MB)")
            
            // 4. Download libraries
            let librariesDir = gameDirectory.appendingPathComponent("libraries")
            try FileManager.default.createDirectory(at: librariesDir, withIntermediateDirectories: true)
            
            if let libraries = versionInfo.libraries {
                log("Downloading \(libraries.count) libraries...")
                var downloadedCount = 0
                
                for library in libraries {
                    // Check platform rules
                    if let rules = library.rules {
                        var allowed = false
                        for rule in rules {
                            if rule.action == "allow" {
                                if rule.os == nil {
                                    allowed = true
                                } else if rule.os?.name == "osx" {
                                    allowed = true
                                }
                            } else if rule.action == "disallow" {
                                if rule.os?.name == "osx" {
                                    allowed = false
                                    break
                                }
                            }
                        }
                        if !allowed { continue }
                    }
                    
                    // Download artifact
                    if let artifact = library.downloads?.artifact {
                        let destPath = librariesDir.appendingPathComponent(artifact.path)
                        
                        // Skip if already exists
                        if FileManager.default.fileExists(atPath: destPath.path) {
                            downloadedCount += 1
                            continue
                        }
                        
                        // Create parent directories
                        let parentDir = destPath.deletingLastPathComponent()
                        try? FileManager.default.createDirectory(at: parentDir, withIntermediateDirectories: true)
                        
                        // Download
                        do {
                            let (libData, _) = try await URLSession.shared.data(from: URL(string: artifact.url)!)
                            try libData.write(to: destPath)
                            downloadedCount += 1
                            
                            // Update progress
                            let progress = 0.5 + (0.4 * Double(downloadedCount) / Double(libraries.count))
                            await MainActor.run { downloadProgress = progress }
                        } catch {
                            log("Warning: Failed to download \(library.name): \(error.localizedDescription)")
                        }
                    }
                }
                
                log("Downloaded \(downloadedCount) libraries")
            }
            
            await MainActor.run { downloadProgress = 0.7 }
            
            // 5. Download assets
            if let assetIndex = versionInfo.assetIndex {
                log("Downloading asset index \(assetIndex.id)...")
                let assetsDir = gameDirectory.appendingPathComponent("assets")
                let indexesDir = assetsDir.appendingPathComponent("indexes")
                let objectsDir = assetsDir.appendingPathComponent("objects")
                
                try FileManager.default.createDirectory(at: indexesDir, withIntermediateDirectories: true)
                try FileManager.default.createDirectory(at: objectsDir, withIntermediateDirectories: true)
                
                // Download asset index JSON
                let indexPath = indexesDir.appendingPathComponent("\(assetIndex.id).json")
                if !FileManager.default.fileExists(atPath: indexPath.path) {
                    let (indexData, _) = try await URLSession.shared.data(from: URL(string: assetIndex.url)!)
                    try indexData.write(to: indexPath)
                    log("Downloaded asset index")
                    
                    // Parse and download asset objects
                    if let indexJson = try? JSONSerialization.jsonObject(with: indexData) as? [String: Any],
                       let objects = indexJson["objects"] as? [String: [String: Any]] {
                        log("Downloading \(objects.count) asset objects...")
                        var assetCount = 0
                        let totalAssets = objects.count
                        
                        for (_, info) in objects {
                            if let hash = info["hash"] as? String {
                                let prefix = String(hash.prefix(2))
                                let objectDir = objectsDir.appendingPathComponent(prefix)
                                let objectPath = objectDir.appendingPathComponent(hash)
                                
                                if !FileManager.default.fileExists(atPath: objectPath.path) {
                                    try FileManager.default.createDirectory(at: objectDir, withIntermediateDirectories: true)
                                    let assetURL = URL(string: "https://resources.download.minecraft.net/\(prefix)/\(hash)")!
                                    do {
                                        let (assetData, _) = try await URLSession.shared.data(from: assetURL)
                                        try assetData.write(to: objectPath)
                                    } catch {
                                        // Skip failed assets silently
                                    }
                                }
                                assetCount += 1
                                
                                // Update progress periodically
                                if assetCount % 100 == 0 {
                                    let progress = 0.7 + (0.25 * Double(assetCount) / Double(totalAssets))
                                    await MainActor.run { downloadProgress = progress }
                                    log("Assets: \(assetCount)/\(totalAssets)")
                                }
                            }
                        }
                        log("Downloaded \(assetCount) assets")
                    }
                } else {
                    log("Asset index already exists")
                }
            }
            
            await MainActor.run { downloadProgress = 0.95 }
            
            // 6. Mark as installed
            installedVersions.insert(version.id)
            saveInstalledVersions()
            
            await MainActor.run {
                isLoading = false
                downloadProgress = 1.0
                statusMessage = "Installed \(version.id)"
            }
            log("Installed \(version.id)")
            
        } catch {
            await MainActor.run {
                isLoading = false
                statusMessage = "Download failed"
            }
            log("Error: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Launch Game
    
    func launchGame() async {
        guard let version = selectedVersion else {
            log("No version selected")
            return
        }
        
        guard let account = selectedAccount else {
            log("No account selected")
            return
        }
        
        // Ensure version is installed
        if !isVersionInstalled(version) {
            await downloadVersion(version)
        }
        
        await MainActor.run {
            isRunning = true
            statusMessage = "Launching Minecraft \(version.id)..."
        }
        
        log("═══════════════════════════════════")
        log("Launching Minecraft \(version.id)")
        log("Player: \(account.username)")
        log("═══════════════════════════════════")
        
        let versionDir = gameDirectory.appendingPathComponent("versions/\(version.id)")
        let jarPath = versionDir.appendingPathComponent("\(version.id).jar")
        let jsonPath = versionDir.appendingPathComponent("\(version.id).json")
        
        // Read version JSON to get main class
        var mainClassName = "net.minecraft.client.Main" // Default
        
        if let jsonData = try? Data(contentsOf: jsonPath),
           let versionInfo = try? JSONDecoder().decode(VersionInfo.self, from: jsonData) {
            mainClassName = versionInfo.mainClass
            log("Main class: \(mainClassName)")
        }
        
        if FileManager.default.fileExists(atPath: jarPath.path) {
            let fileSize = (try? FileManager.default.attributesOfItem(atPath: jarPath.path)[.size] as? Int) ?? 0
            log("Loading \(jarPath.lastPathComponent) (\(fileSize / 1024 / 1024) MB)")
            
            // Reset JVM for clean state
            jvm = SimpleJVM()
            
            // Load JAR
            await jvm?.loadJAR(jarPath)
            
            // Copy initial JVM logs
            if let jvmLogs = jvm?.logOutput {
                for logLine in jvmLogs {
                    log(logLine)
                }
            }
            
            log("───────────────────────────────────")
            log("Executing main class...")
            log("Note: Minecraft requires OpenGL, LWJGL, and full Java runtime")
            log("Our JVM provides core bytecode execution only")
            log("───────────────────────────────────")
            
            await jvm?.executeMain()
            
            // Copy final JVM logs
            if let jvmLogs = jvm?.logOutput {
                let newLogs = jvmLogs.suffix(50)
                for logLine in newLogs {
                    if !logs.contains(logLine) {
                        log(logLine)
                    }
                }
            }
            
            log("═══════════════════════════════════")
            log("Game session ended")
            log("═══════════════════════════════════")
        } else {
            log("ERROR: Game JAR not found")
            log("Path: \(jarPath.path)")
        }
        
        await MainActor.run {
            // isRunning = false // Keep window open for debugging
            statusMessage = "Game exited (Code 0)"
            log("Game exited. Close window manually to return.")
        }
    }
    
    // MARK: - Launch with System Java (macOS)
    
    #if os(macOS)
    func launchWithSystemJava() async {
        guard let version = selectedVersion else {
            log("No version selected")
            return
        }
        
        guard let account = selectedAccount else {
            log("No account selected")
            return
        }
        
        // Ensure version is installed
        if !isVersionInstalled(version) {
            await downloadVersion(version)
        }
        
        await MainActor.run {
            isRunning = true
            statusMessage = "Launching with System Java..."
        }
        
        log("═══════════════════════════════════")
        log("Launching Minecraft \(version.id) with System Java")
        log("Player: \(account.username)")
        log("═══════════════════════════════════")
        
        // Find Java
        let javaPath = findSystemJava()
        guard let java = javaPath else {
            log("ERROR: Java not found! Please install Java 17 or later.")
            log("Download from: https://adoptium.net/")
            await MainActor.run {
                isRunning = false
                statusMessage = "Java not found"
            }
            return
        }
        
        log("Using Java: \(java)")
        
        let versionDir = gameDirectory.appendingPathComponent("versions/\(version.id)")
        let jarPath = versionDir.appendingPathComponent("\(version.id).jar")
        let jsonPath = versionDir.appendingPathComponent("\(version.id).json")
        
        // Read version JSON
        guard let jsonData = try? Data(contentsOf: jsonPath),
              let versionInfo = try? JSONDecoder().decode(VersionInfo.self, from: jsonData) else {
            log("ERROR: Could not read version JSON")
            return
        }
        
        let mainClass = versionInfo.mainClass
        log("Main class: \(mainClass)")
        
        // Build classpath
        let librariesDir = gameDirectory.appendingPathComponent("libraries")
        
        // Copy JNA Platform to libraries if not present (it's missing from Minecraft's default download)
        let jnaPlatformDir = librariesDir.appendingPathComponent("net/java/dev/jna/jna-platform/5.15.0")
        let jnaPlatformDest = jnaPlatformDir.appendingPathComponent("jna-platform-5.15.0.jar")
        if !FileManager.default.fileExists(atPath: jnaPlatformDest.path) {
            let jnaPlatformSource = "/Users/xietianling/imcl/extra-libs/jna-platform-5.15.0.jar"
            if FileManager.default.fileExists(atPath: jnaPlatformSource) {
                try? FileManager.default.createDirectory(at: jnaPlatformDir, withIntermediateDirectories: true)
                try? FileManager.default.copyItem(atPath: jnaPlatformSource, toPath: jnaPlatformDest.path)
                log("Copied JNA Platform 5.15.0 to libraries")
            } else {
                log("WARNING: JNA Platform source not found")
            }
        }
        
        var classpath = [jarPath.path]
        
        // Recursively find all JAR files in libraries directory
        log("Scanning libraries directory for JARs...")
        if let enumerator = FileManager.default.enumerator(
            at: librariesDir,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) {
            var jarCount = 0
            for case let fileURL as URL in enumerator {
                if fileURL.pathExtension.lowercased() == "jar" {
                    classpath.append(fileURL.path)
                    jarCount += 1
                }
            }
            log("Found \(jarCount) library JARs")
        }
        
        // Add extra libraries from bundle (JNA, etc.)
        if let bundlePath = Bundle.main.resourcePath {
            let extraLibsPath = URL(fileURLWithPath: bundlePath).appendingPathComponent("extra-libs")
            if FileManager.default.fileExists(atPath: extraLibsPath.path) {
                if let extras = try? FileManager.default.contentsOfDirectory(at: extraLibsPath, includingPropertiesForKeys: nil) {
                    for extra in extras where extra.pathExtension == "jar" {
                        classpath.append(extra.path)
                        log("Added extra library: \(extra.lastPathComponent)")
                    }
                }
            }
        }
        
        let classpathString = classpath.joined(separator: ":")
        
        // Native library path
        let nativesDir = gameDirectory.appendingPathComponent("natives")
        try? FileManager.default.createDirectory(at: nativesDir, withIntermediateDirectories: true)
        
        // Create JNA temp directory
        let jnaTmpDir = gameDirectory.appendingPathComponent("jna-tmp")
        try? FileManager.default.createDirectory(at: jnaTmpDir, withIntermediateDirectories: true)
        log("Created JNA temp directory: \(jnaTmpDir.path)")
        
        // Build arguments
        var arguments: [String] = []
        
        // JVM arguments
        arguments.append(contentsOf: [
            "-XstartOnFirstThread",  // Required for macOS GLFW
            "-Xmx2G",
            "-Xms512M",
            "-Djava.library.path=\(nativesDir.path)",
            "-Dorg.lwjgl.util.Debug=true",
            "-Djna.nosys=false",  // Use system JNA if available
            "-Djna.nounpack=true",  // Don't unpack native libs (use system ones)
            "-Djna.tmpdir=/tmp/jna-imcl",  // Use system temp outside sandbox
            "-Doshi.os.windows.loadaverage=false",  // Disable Windows-specific OSHI
            "-cp", classpathString,
            mainClass
        ])
        
        // Game arguments
        arguments.append(contentsOf: [
            "--username", account.username,
            "--version", version.id,
            "--gameDir", gameDirectory.path,
            "--assetsDir", gameDirectory.appendingPathComponent("assets").path,
            "--accessToken", account.accessToken ?? "0"
        ])
        
        log("───────────────────────────────────")
        log("Starting Java process...")
        log("Arguments: \(arguments.joined(separator: " "))")
        log("───────────────────────────────────")
        
        // Create and run process
        let process = Process()
        process.executableURL = URL(fileURLWithPath: java)
        process.arguments = arguments
        process.currentDirectoryURL = gameDirectory
        
        // Capture output
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        
        // Read output asynchronously
        Task {
            for try await line in outputPipe.fileHandleForReading.bytes.lines {
                await MainActor.run {
                    self.log("[MC] \(line)")
                }
            }
        }
        
        Task {
            for try await line in errorPipe.fileHandleForReading.bytes.lines {
                await MainActor.run {
                    self.log("[MC-ERR] \(line)")
                }
            }
        }
        
        do {
            try process.run()
            log("Java process started (PID: \(process.processIdentifier))")
            
            // Wait for process in background
            Task {
                process.waitUntilExit()
                let exitCode = process.terminationStatus
                await MainActor.run {
                    self.log("═══════════════════════════════════")
                    self.log("Game exited with code: \(exitCode)")
                    self.log("═══════════════════════════════════")
                    self.isRunning = false
                    self.statusMessage = "Game exited (Code \(exitCode))"
                }
            }
        } catch {
            log("ERROR: Failed to start Java: \(error.localizedDescription)")
            await MainActor.run {
                isRunning = false
                statusMessage = "Launch failed"
            }
        }
    }
    
    private func findSystemJava() -> String? {
        // Check common Java locations - prioritize Java 21
        let candidates = [
            "/Library/Java/JavaVirtualMachines/jdk-21.jdk/Contents/Home/bin/java",  // Oracle Java 21 (user's system)
            "/Library/Java/JavaVirtualMachines/temurin-21.jdk/Contents/Home/bin/java",
            "/opt/homebrew/opt/openjdk@21/bin/java",
            "/Library/Java/JavaVirtualMachines/liberica-jdk-17.jdk/Contents/Home/bin/java", // Liberica 17 (user's system)
            "/Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home/bin/java",
            "/opt/homebrew/opt/openjdk@17/bin/java",
            "/opt/homebrew/opt/openjdk/bin/java",
            "/usr/bin/java"
        ]
        
        for path in candidates {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        // Try JAVA_HOME
        if let javaHome = ProcessInfo.processInfo.environment["JAVA_HOME"] {
            let javaPath = "\(javaHome)/bin/java"
            if FileManager.default.fileExists(atPath: javaPath) {
                return javaPath
            }
        }
        
        return nil
    }
    #endif
    
    // MARK: - Launch with Embedded JVM (iOS)
    
    func launchWithEmbeddedJVM() async {
        guard let version = selectedVersion else {
            log("No version selected")
            return
        }
        
        guard let account = selectedAccount else {
            log("No account selected")
            return
        }
        
        // Ensure version is installed
        if !isVersionInstalled(version) {
            await downloadVersion(version)
        }
        
        await MainActor.run {
            isRunning = true
            statusMessage = "Loading embedded JVM..."
        }
        
        log("═══════════════════════════════════")
        log("Launching Minecraft \(version.id) with Embedded JVM")
        log("Player: \(account.username)")
        log("═══════════════════════════════════")
        
        // Check for JRE
        guard let jrePath = JVMLoader.shared.getJREPath() else {
            log("ERROR: Embedded JRE not found!")
            log("Place the JRE in:")
            log("  - App Bundle: imcl.app/jre/")
            log("  - OR Documents: ~/Documents/jre/")
            log("")
            log("Download from: https://github.com/nicholasking/openjdk-mobile/releases")
            await MainActor.run {
                isRunning = false
                statusMessage = "JRE not found"
            }
            return
        }
        
        log("Found JRE at: \(jrePath.path)")
        
        // Load JVM library
        log("Loading JVM library...")
        guard JVMLoader.shared.loadJVM() else {
            log("ERROR: Failed to load JVM library")
            await MainActor.run {
                isRunning = false
                statusMessage = "JVM load failed"
            }
            return
        }
        
        // Build classpath
        let versionDir = gameDirectory.appendingPathComponent("versions/\(version.id)")
        let jarPath = versionDir.appendingPathComponent("\(version.id).jar")
        let librariesDir = gameDirectory.appendingPathComponent("libraries")
        
        var classpath = [jarPath.path]
        if let libs = try? FileManager.default.contentsOfDirectory(atPath: librariesDir.path) {
            for lib in libs where lib.hasSuffix(".jar") {
                classpath.append(librariesDir.appendingPathComponent(lib).path)
            }
        }
        let classpathString = classpath.joined(separator: ":")
        
        log("Classpath: \(classpath.count) entries")
        
        // Create JVM
        log("Creating JVM instance...")
        let options = [
            "-Xmx1G",  // iOS memory is limited
            "-Xms256M",
            "-Djava.library.path=\(gameDirectory.appendingPathComponent("natives").path)"
        ]
        
        guard JVMLoader.shared.createJVM(classpath: classpathString, options: options) else {
            log("ERROR: Failed to create JVM")
            await MainActor.run {
                isRunning = false
                statusMessage = "JVM creation failed"
            }
            return
        }
        
        // Read main class from version JSON
        let jsonPath = versionDir.appendingPathComponent("\(version.id).json")
        var mainClass = "net.minecraft.client.Main"
        
        if let jsonData = try? Data(contentsOf: jsonPath),
           let versionInfo = try? JSONDecoder().decode(VersionInfo.self, from: jsonData) {
            mainClass = versionInfo.mainClass
        }
        
        log("Main class: \(mainClass)")
        log("───────────────────────────────────")
        log("Executing main method...")
        
        // Execute main
        let args = [
            "--username", account.username,
            "--version", version.id,
            "--gameDir", gameDirectory.path,
            "--accessToken", account.accessToken ?? "0"
        ]
        
        let success = JVMLoader.shared.executeMain(className: mainClass, args: args)
        
        if success {
            log("Main method execution completed")
        } else {
            log("ERROR: Main method execution failed")
        }
        
        log("═══════════════════════════════════")
        log("Game session ended")
        
        await MainActor.run {
            isRunning = false
            statusMessage = "Game exited"
        }
    }
    
    // MARK: - Persistence
    
    private func loadInstalledVersions() {
        let file = gameDirectory.appendingPathComponent("installed.json")
        if let data = try? Data(contentsOf: file),
           let saved = try? JSONDecoder().decode([String].self, from: data) {
            installedVersions = Set(saved)
            log("Found \(installedVersions.count) installed versions")
        }
    }
    
    private func saveInstalledVersions() {
        let file = gameDirectory.appendingPathComponent("installed.json")
        if let data = try? JSONEncoder().encode(Array(installedVersions)) {
            try? data.write(to: file)
        }
    }
    
    // MARK: - Account Management
    
    func addOfflineAccount(username: String) {
        let account = MinecraftAccount(
            id: UUID().uuidString,
            username: username,
            type: .offline,
            accessToken: nil
        )
        accounts.append(account)
        if selectedAccount == nil {
            selectedAccount = account
        }
        saveAccounts()
        log("Added offline account: \(username)")
    }
    
    func removeAccount(_ account: MinecraftAccount) {
        accounts.removeAll { $0.id == account.id }
        if selectedAccount?.id == account.id {
            selectedAccount = accounts.first
        }
        saveAccounts()
    }
    
    private func loadAccounts() {
        let accountsFile = gameDirectory.appendingPathComponent("accounts.json")
        if let data = try? Data(contentsOf: accountsFile),
           let saved = try? JSONDecoder().decode([MinecraftAccount].self, from: data) {
            accounts = saved
            selectedAccount = accounts.first
        }
    }
    
    private func saveAccounts() {
        let accountsFile = gameDirectory.appendingPathComponent("accounts.json")
        if let data = try? JSONEncoder().encode(accounts) {
            try? data.write(to: accountsFile)
        }
    }
    
    // MARK: - Logging
    
    func log(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        let timestamp = formatter.string(from: Date())
        DispatchQueue.main.async {
            self.logs.append("[\(timestamp)] \(message)")
        }
        print("[\(timestamp)] \(message)")
    }
    
    // MARK: - Renderer Access
    
    func getRenderer() -> MetalRenderer? {
        return jvm?.metalRenderer
    }
}

// MARK: - Models

struct VersionManifest: Codable {
    let latest: LatestVersions
    let versions: [MinecraftVersion]
}

struct LatestVersions: Codable {
    let release: String
    let snapshot: String
}

struct MinecraftVersion: Codable, Identifiable, Hashable {
    let id: String
    let type: String
    let url: String
    let time: String
    let releaseTime: String
    
    var isRelease: Bool { type == "release" }
    var isSnapshot: Bool { type == "snapshot" }
    var displayName: String {
        switch type {
        case "release": return "🎮 \(id)"
        case "snapshot": return "🔬 \(id)"
        case "old_beta": return "📦 \(id) (Beta)"
        case "old_alpha": return "🏛 \(id) (Alpha)"
        default: return id
        }
    }
}

struct VersionInfo: Codable {
    let id: String
    let downloads: VersionDownloads
    let mainClass: String
    let libraries: [Library]?
    let assetIndex: AssetIndex?
    let assets: String?
}

struct AssetIndex: Codable {
    let id: String
    let sha1: String
    let size: Int
    let totalSize: Int
    let url: String
}

struct VersionDownloads: Codable {
    let client: DownloadInfo
}

struct DownloadInfo: Codable {
    let sha1: String
    let size: Int
    let url: String
}

struct Library: Codable {
    let name: String
    let downloads: LibraryDownloads?
    let rules: [LibraryRule]?
}

struct LibraryDownloads: Codable {
    let artifact: LibraryArtifact?
}

struct LibraryArtifact: Codable {
    let path: String
    let sha1: String
    let size: Int
    let url: String
}

struct LibraryRule: Codable {
    let action: String
    let os: LibraryOS?
}

struct LibraryOS: Codable {
    let name: String?
}

struct MinecraftAccount: Codable, Identifiable, Hashable {
    let id: String
    let username: String
    let type: AccountType
    let accessToken: String?
    
    enum AccountType: String, Codable {
        case offline
        case microsoft
    }
}
