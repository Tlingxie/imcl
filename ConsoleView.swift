import SwiftUI

struct ConsoleView: View {
    let logs: [String]
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(logs.enumerated()), id: \.offset) { index, line in
                        Text(line)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(lineColor(for: line))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(index)
                    }
                }
                .padding(8)
            }
            .background(Color.black.opacity(0.95))
            .cornerRadius(8)
            .onChange(of: logs.count) { _ in
                withAnimation {
                    if !logs.isEmpty {
                        proxy.scrollTo(logs.count - 1, anchor: .bottom)
                    }
                }
            }
        }
    }
    
    private func lineColor(for line: String) -> Color {
        if line.contains("ERROR") {
            return .red
        } else if line.contains("WARNING") {
            return .yellow
        } else if line.contains("[System.out]") {
            return .cyan
        } else if line.contains("[JNI]") {
            return .purple
        } else if line.contains("[ClassParser]") {
            return .orange
        } else if line.contains("[JARParser]") {
            return .blue
        } else {
            return .green
        }
    }
}

#Preview {
    ConsoleView(logs: [
        "[12:00:00] Initializing iMCL JVM...",
        "[12:00:00] JVM initialization complete",
        "[12:00:01] Loading JAR file: test.jar",
        "[12:00:01] ERROR: File not found",
        "[12:00:02] WARNING: Missing class",
        "[12:00:03] [System.out] Hello World!"
    ])
    .frame(height: 200)
    .padding()
}
