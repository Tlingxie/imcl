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
            await MainActor.run { downloadProgress = 0.8 }
            
            log("Downloaded client.jar (\(clientData.count / 1024 / 1024) MB)")
            
            // 4. Mark as installed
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
}

struct VersionDownloads: Codable {
    let client: DownloadInfo
}

struct DownloadInfo: Codable {
    let sha1: String
    let size: Int
    let url: String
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
