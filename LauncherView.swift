import SwiftUI

struct LauncherView: View {
    @EnvironmentObject var launcher: MinecraftLauncher
    @State private var selectedTab = 0
    @State private var showAddAccount = false
    @State private var newUsername = ""
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [Color(hex: "1a1a2e"), Color(hex: "16213e")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    headerView
                    
                    // Main content
                    TabView(selection: $selectedTab) {
                        playTab
                            .tag(0)
                        
                        versionsTab
                            .tag(1)
                        
                        accountsTab
                            .tag(2)
                        
                        consoleTab
                            .tag(3)
                    }
                    #if os(iOS)
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    #endif
                    
                    // Tab bar
                    customTabBar
                }
            }
            .sheet(isPresented: $showAddAccount) {
                addAccountSheet
            }
            #if os(iOS)
            .fullScreenCover(isPresented: $launcher.isRunning) {
                if let renderer = launcher.getRenderer() {
                    ZStack {
                        GameView(renderer: renderer)
                            .ignoresSafeArea()
                        
                        // Overlay Close Button (for testing)
                        VStack {
                            HStack {
                                Spacer()
                                Button {
                                    launcher.isRunning = false
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.largeTitle)
                                        .foregroundColor(.white)
                                        .background(Color.black.opacity(0.5))
                                        .clipShape(Circle())
                                }
                                .padding()
                            }
                            Spacer()
                        }
                    }
                } else {
                    VStack {
                        ProgressView()
                        Text("Initializing Rendering Context...")
                            .foregroundColor(.gray)
                            .padding(.top)
                        Button("Cancel") {
                            launcher.isRunning = false
                        }
                        .padding(.top)
                    }
                }
            }
            #endif
        }
    }
    
    // MARK: - Header
    
    private var headerView: some View {
        HStack {
            Image(systemName: "cube.fill")
                .font(.title)
                .foregroundStyle(
                    LinearGradient(colors: [.green, .mint], startPoint: .top, endPoint: .bottom)
                )
            
            Text("iMCL")
                .font(.title.bold())
                .foregroundColor(.white)
            
            Spacer()
            
            if launcher.isLoading {
                ProgressView()
                    .tint(.white)
            }
            
            Text(launcher.statusMessage)
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding()
        .background(.ultraThinMaterial.opacity(0.3))
    }
    
    // MARK: - Play Tab
    
    private var playTab: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // Version selector
            VStack(alignment: .leading, spacing: 8) {
                Text("Version")
                    .font(.caption)
                    .foregroundColor(.gray)
                
                Menu {
                    ForEach(launcher.versions.filter { $0.isRelease }.prefix(20)) { version in
                        Button(version.displayName) {
                            launcher.selectedVersion = version
                        }
                    }
                } label: {
                    HStack {
                        Text(launcher.selectedVersion?.displayName ?? "Select Version")
                            .foregroundColor(.white)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .foregroundColor(.gray)
                    }
                    .padding()
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                }
            }
            .padding(.horizontal)
            
            // Account selector
            VStack(alignment: .leading, spacing: 8) {
                Text("Account")
                    .font(.caption)
                    .foregroundColor(.gray)
                
                Menu {
                    ForEach(launcher.accounts) { account in
                        Button(account.username) {
                            launcher.selectedAccount = account
                        }
                    }
                    Divider()
                    Button("Add Account...") {
                        showAddAccount = true
                    }
                } label: {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .foregroundColor(.green)
                        Text(launcher.selectedAccount?.username ?? "No Account")
                            .foregroundColor(.white)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .foregroundColor(.gray)
                    }
                    .padding()
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                }
            }
            .padding(.horizontal)
            
            Spacer()
            
            // Play button
            Button {
                Task {
                    if launcher.selectedVersion != nil {
                        await launcher.downloadVersion(launcher.selectedVersion!)
                        await launcher.launchGame()
                    }
                }
            } label: {
                HStack {
                    Image(systemName: "play.fill")
                    Text("PLAY")
                        .font(.title2.bold())
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(
                    LinearGradient(
                        colors: launcher.selectedVersion == nil ? [.gray, .gray.opacity(0.8)] : [.green, .mint],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: .green.opacity(0.4), radius: 10, y: 5)
            }
            .disabled(launcher.selectedVersion == nil || launcher.isLoading)
            .padding(.horizontal)
            
            // System Java button (macOS only)
            #if os(macOS)
            Button {
                print("[DEBUG] System Java button clicked!")
                launcher.log("System Java button clicked")
                Task {
                    print("[DEBUG] Task started, selectedVersion: \(String(describing: launcher.selectedVersion))")
                    if launcher.selectedVersion != nil {
                        print("[DEBUG] Downloading version...")
                        await launcher.downloadVersion(launcher.selectedVersion!)
                        print("[DEBUG] Launching with System Java...")
                        await launcher.launchWithSystemJava()
                        print("[DEBUG] Launch completed")
                    } else {
                        print("[DEBUG] No version selected!")
                        launcher.log("ERROR: No version selected")
                    }
                }
            } label: {
                HStack {
                    Image(systemName: "terminal.fill")
                    Text("System Java")
                        .font(.subheadline.bold())
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: launcher.selectedVersion == nil ? [.gray, .gray.opacity(0.8)] : [.orange, .yellow.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(12)
            }
            .disabled(launcher.selectedVersion == nil || launcher.isLoading)
            .padding(.horizontal)
            #endif
            
            // Embedded JVM button (iOS)
            #if os(iOS)
            Button {
                Task {
                    if launcher.selectedVersion != nil {
                        await launcher.downloadVersion(launcher.selectedVersion!)
                        await launcher.launchWithEmbeddedJVM()
                    }
                }
            } label: {
                HStack {
                    Image(systemName: "cpu.fill")
                    Text("Embedded JVM")
                        .font(.subheadline.bold())
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: launcher.selectedVersion == nil ? [.gray, .gray.opacity(0.8)] : [.purple, .blue.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(12)
            }
            .disabled(launcher.selectedVersion == nil || launcher.isLoading)
            .padding(.horizontal)
            #endif
            
            // Progress bar
            if launcher.isLoading {
                VStack(spacing: 4) {
                    ProgressView(value: launcher.downloadProgress)
                        .tint(.green)
                    Text("\(Int(launcher.downloadProgress * 100))%")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding(.horizontal)
            }
            
            Spacer()
        }
    }
    
    // MARK: - Versions Tab
    
    private var versionsTab: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Minecraft Versions")
                    .font(.title2.bold())
                    .foregroundColor(.white)
                
                Text("(\(launcher.versions.count))")
                    .font(.caption)
                    .foregroundColor(.gray)
                
                Spacer()
                
                if launcher.isLoading {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.8)
                }
                
                Button {
                    Task { await launcher.fetchVersions() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundColor(.green)
                }
            }
            .padding()
            
            if launcher.versions.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    if launcher.isLoading {
                        ProgressView()
                            .tint(.green)
                        Text("Loading versions...")
                            .foregroundColor(.gray)
                    } else {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.orange)
                        Text("No versions found")
                            .foregroundColor(.white)
                        Text("Tap refresh to try again")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(launcher.versions.prefix(1000)) { version in
                            versionRow(version)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
    
    private func versionRow(_ version: MinecraftVersion) -> some View {
        HStack {
            VStack(alignment: .leading) {
                HStack {
                    Text(version.displayName)
                        .foregroundColor(.white)
                    if launcher.isVersionInstalled(version) {
                        Text("✓")
                            .font(.caption)
                            .foregroundColor(.mint)
                    }
                }
                Text(version.releaseTime.prefix(10))
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            if launcher.isVersionInstalled(version) {
                Text("Installed")
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.3))
                    .cornerRadius(8)
                    .foregroundColor(.green)
            }
            
            if launcher.selectedVersion?.id == version.id {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(
            launcher.selectedVersion?.id == version.id 
                ? Color.green.opacity(0.2) 
                : Color.white.opacity(0.05)
        )
        .cornerRadius(12)
        .onTapGesture {
            launcher.selectedVersion = version
        }
    }
    
    // MARK: - Accounts Tab
    
    private var accountsTab: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Accounts")
                    .font(.title2.bold())
                    .foregroundColor(.white)
                Spacer()
                Button {
                    showAddAccount = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.green)
                }
            }
            .padding()
            
            if launcher.accounts.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("No Accounts")
                        .foregroundColor(.gray)
                    Button("Add Account") {
                        showAddAccount = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                }
                .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(launcher.accounts) { account in
                        HStack {
                            Image(systemName: account.type == .microsoft ? "apple.logo" : "person.fill")
                                .foregroundColor(.green)
                            
                            VStack(alignment: .leading) {
                                Text(account.username)
                                    .foregroundColor(.white)
                                Text(account.type == .microsoft ? "Microsoft" : "Offline")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            
                            Spacer()
                            
                            if launcher.selectedAccount?.id == account.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            }
                        }
                        .listRowBackground(Color.white.opacity(0.05))
                        .onTapGesture {
                            launcher.selectedAccount = account
                        }
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            launcher.removeAccount(launcher.accounts[index])
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
    }
    
    // MARK: - Console Tab
    
    private var consoleTab: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Console")
                    .font(.title2.bold())
                    .foregroundColor(.white)
                Spacer()
                
                Button {
                    // Copy all logs to clipboard
                    #if os(iOS)
                    UIPasteboard.general.string = launcher.logs.joined(separator: "\n")
                    #else
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(launcher.logs.joined(separator: "\n"), forType: .string)
                    #endif
                } label: {
                    Image(systemName: "doc.on.doc")
                        .foregroundColor(.green)
                }
                
                Button {
                    launcher.logs.removeAll()
                } label: {
                    Text("Clear")
                        .foregroundColor(.red)
                }
            }
            .padding()
            
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(launcher.logs.enumerated()), id: \.offset) { index, log in
                            Text(log)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(logColor(for: log))
                                .textSelection(.enabled)
                                .id(index)
                        }
                    }
                    .padding(.horizontal)
                }
                .onChange(of: launcher.logs.count) { _, _ in
                    if let last = launcher.logs.indices.last {
                        proxy.scrollTo(last, anchor: .bottom)
                    }
                }
            }
            .background(Color.black.opacity(0.3))
        }
    }
    
    private func logColor(for log: String) -> Color {
        if log.contains("ERROR") || log.contains("error") {
            return .red
        } else if log.contains("WARNING") || log.contains("warning") {
            return .yellow
        } else if log.contains("✓") || log.contains("success") || log.contains("complete") {
            return .green
        }
        return .green.opacity(0.8)
    }
    
    // MARK: - Tab Bar
    
    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabButton(icon: "play.fill", title: "Play", tag: 0)
            tabButton(icon: "list.bullet", title: "Versions", tag: 1)
            tabButton(icon: "person.2.fill", title: "Accounts", tag: 2)
            tabButton(icon: "terminal", title: "Console", tag: 3)
        }
        .padding(.vertical, 8)
        .background(.ultraThinMaterial.opacity(0.5))
    }
    
    private func tabButton(icon: String, title: String, tag: Int) -> some View {
        Button {
            withAnimation { selectedTab = tag }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.caption2)
            }
            .foregroundColor(selectedTab == tag ? .green : .gray)
            .frame(maxWidth: .infinity)
        }
    }
    
    // MARK: - Add Account Sheet
    
    private var addAccountSheet: some View {
        NavigationStack {
            Form {
                Section("Offline Account") {
                    TextField("Username", text: $newUsername)
                    
                    Button("Add Offline Account") {
                        if !newUsername.isEmpty {
                            launcher.addOfflineAccount(username: newUsername)
                            newUsername = ""
                            showAddAccount = false
                        }
                    }
                    .disabled(newUsername.isEmpty)
                }
                
                Section("Microsoft Account") {
                    Button("Sign in with Microsoft") {
                        // TODO: Implement Microsoft OAuth
                        launcher.log("Microsoft login not yet implemented")
                    }
                }
            }
            .navigationTitle("Add Account")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showAddAccount = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

#Preview {
    LauncherView()
        .environmentObject(MinecraftLauncher())
}
