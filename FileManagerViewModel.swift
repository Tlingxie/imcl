import SwiftUI

class FileManagerViewModel: ObservableObject {
    @Published var jarFiles: [JARFileItem] = []
    @Published var isLoading = false
    
    private let documentsURL: URL
    
    init() {
        documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        loadJARFiles()
    }
    
    func loadJARFiles() {
        isLoading = true
        
        do {
            let files = try FileManager.default.contentsOfDirectory(
                at: documentsURL,
                includingPropertiesForKeys: [.fileSizeKey, .creationDateKey],
                options: [.skipsHiddenFiles]
            )
            
            jarFiles = files
                .filter { $0.pathExtension.lowercased() == "jar" }
                .compactMap { url -> JARFileItem? in
                    let resourceValues = try? url.resourceValues(forKeys: [.fileSizeKey, .creationDateKey])
                    return JARFileItem(
                        id: UUID(),
                        name: url.lastPathComponent,
                        url: url,
                        size: resourceValues?.fileSize ?? 0,
                        createdAt: resourceValues?.creationDate ?? Date()
                    )
                }
                .sorted { $0.createdAt > $1.createdAt }
        } catch {
            print("Error loading JAR files: \(error)")
        }
        
        isLoading = false
    }
    
    func deleteJAR(_ item: JARFileItem) {
        do {
            try FileManager.default.removeItem(at: item.url)
            jarFiles.removeAll { $0.id == item.id }
        } catch {
            print("Error deleting JAR: \(error)")
        }
    }
    
    func importJAR(from sourceURL: URL) throws -> URL {
        let destURL = documentsURL.appendingPathComponent(sourceURL.lastPathComponent)
        
        if FileManager.default.fileExists(atPath: destURL.path) {
            try FileManager.default.removeItem(at: destURL)
        }
        
        try FileManager.default.copyItem(at: sourceURL, to: destURL)
        loadJARFiles()
        
        return destURL
    }
}

struct JARFileItem: Identifiable {
    let id: UUID
    let name: String
    let url: URL
    let size: Int
    let createdAt: Date
    
    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(size))
    }
}

struct JARFileListView: View {
    @StateObject private var viewModel = FileManagerViewModel()
    let onSelect: (URL) -> Void
    
    var body: some View {
        List {
            if viewModel.isLoading {
                ProgressView("Loading...")
            } else if viewModel.jarFiles.isEmpty {
                Text("No JAR files found")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(viewModel.jarFiles) { item in
                    JARFileRow(item: item) {
                        onSelect(item.url)
                    }
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        viewModel.deleteJAR(viewModel.jarFiles[index])
                    }
                }
            }
        }
        .refreshable {
            viewModel.loadJARFiles()
        }
    }
}

struct JARFileRow: View {
    let item: JARFileItem
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                Image(systemName: "doc.zipper")
                    .foregroundColor(.orange)
                    .font(.title2)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(item.formattedSize)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
    }
}

#Preview {
    JARFileListView { url in
        print("Selected: \(url)")
    }
}
