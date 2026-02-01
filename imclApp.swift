import SwiftUI

@main
struct imclApp: App {
    @StateObject private var launcher = MinecraftLauncher()
    
    var body: some Scene {
        WindowGroup {
            LauncherView()
                .environmentObject(launcher)
        }
    }
}
