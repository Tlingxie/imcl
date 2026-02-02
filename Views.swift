import SwiftUI
import UniformTypeIdentifiers

#if os(iOS)
import UIKit
#else
import AppKit
#endif

struct ContentView: View {
    @EnvironmentObject var jvm: SimpleJVM
    @State private var isImporting = false
    @State private var selectedJAR: URL?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Main content
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // JAR Selection
                        jarSelectionCard
                        
                        // Console Output
                        consoleCard
                    }
                    .padding()
                }
            }
            .background(Color.gray.opacity(0.1))
            #if os(iOS)
            .navigationBarHidden(true)
            #endif
        }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [UTType(filenameExtension: "jar") ?? .data],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    selectedJAR = url
                    Task {
                        // Get access to the file
                        guard url.startAccessingSecurityScopedResource() else { return }
                        defer { url.stopAccessingSecurityScopedResource() }
                        
                        // Copy to documents
                        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                        let destURL = documentsURL.appendingPathComponent(url.lastPathComponent)
                        
                        try? FileManager.default.removeItem(at: destURL)
                        try? FileManager.default.copyItem(at: url, to: destURL)
                        
                        await jvm.loadJAR(destURL)
                    }
                }
            case .failure(let error):
                jvm.log("Error selecting file: \(error)")
            }
        }
    }
    
    private var headerView: some View {
        VStack(spacing: 4) {
            HStack {
                Image(systemName: "cube.box.fill")
                    .font(.title)
                    .foregroundColor(.orange)
                Text("iMCL")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                Spacer()
                
                if jvm.isRunning {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .orange))
                }
            }
            
            Text("iOS Minecraft Launcher - Swift JVM")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(Color.white.opacity(0.9))
    }
    
    private var jarSelectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("JAR File", systemImage: "doc.zipper")
                .font(.headline)
            
            HStack {
                if let jarURL = selectedJAR {
                    VStack(alignment: .leading) {
                        Text(jarURL.lastPathComponent)
                            .font(.body)
                            .foregroundColor(.primary)
                        Text(jarURL.path)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                } else {
                    Text("No JAR file selected")
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button("Select") {
                    isImporting = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
            
            Divider()
            
            HStack(spacing: 12) {
                Button(action: {
                    Task {
                        await jvm.executeMain()
                    }
                }) {
                    Label("Run", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(selectedJAR == nil || jvm.isRunning)
                
                Button(action: {
                    jvm.reset()
                    selectedJAR = nil
                }) {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color.white.opacity(0.9))
        .cornerRadius(12)
    }
    
    private var consoleCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Console", systemImage: "terminal")
                    .font(.headline)
                Spacer()
                Text("\(jvm.logOutput.count) lines")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(jvm.logOutput.enumerated()), id: \.offset) { index, line in
                            Text(line)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(lineColor(for: line))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(index)
                        }
                    }
                    .padding(8)
                }
                .frame(minHeight: 300)
                .background(Color.black.opacity(0.9))
                .cornerRadius(8)
                .onChange(of: jvm.logOutput.count) { _ in
                    withAnimation {
                        proxy.scrollTo(jvm.logOutput.count - 1, anchor: .bottom)
                    }
                }
            }
        }
        .padding()
        .background(Color.white.opacity(0.9))
        .cornerRadius(12)
    }
    
    private func lineColor(for line: String) -> Color {
        if line.contains("ERROR") {
            return .red
        } else if line.contains("WARNING") {
            return .yellow
        } else if line.contains("[System.out]") {
            return .cyan
        } else {
            return .green
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(SimpleJVM())
}
