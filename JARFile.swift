import Foundation
import Compression

class JARFileParser {
    let url: URL
    private(set) var entries: [JAREntry] = []
    private(set) var mainClass: String?
    private var data: Data?
    
    init(url: URL) {
        self.url = url
    }
    
    func parse() throws {
        data = try Data(contentsOf: url)
        guard let data = data else { throw JVMError.zipError("Could not read file") }
        
        // JAR/ZIP files start with PK\x03\x04
        guard data.count >= 4 else { throw JVMError.zipError("File too small") }
        guard data[0] == 0x50 && data[1] == 0x4b else {
            throw JVMError.zipError("Invalid ZIP signature")
        }
        
        // Find End of Central Directory (EOCD)
        guard let eocdOffset = findEOCD(in: data) else {
            throw JVMError.zipError("Could not find End of Central Directory")
        }
        
        // Read EOCD
        let centralDirOffset = Int(data.readUInt32LE(at: eocdOffset + 16))
        let centralDirSize = Int(data.readUInt32LE(at: eocdOffset + 12))
        let numEntries = Int(data.readUInt16LE(at: eocdOffset + 10))
        
        print("[JARParser] Central directory at: \(centralDirOffset), size: \(centralDirSize), entries: \(numEntries)")
        
        // Parse central directory
        var offset = centralDirOffset
        for _ in 0..<numEntries {
            guard offset + 46 <= data.count else { break }
            
            // Check signature
            guard data[offset] == 0x50 && data[offset + 1] == 0x4b &&
                  data[offset + 2] == 0x01 && data[offset + 3] == 0x02 else {
                break
            }
            
            let compressionMethod = data.readUInt16LE(at: offset + 10)
            let compressedSize = Int(data.readUInt32LE(at: offset + 20))
            let uncompressedSize = Int(data.readUInt32LE(at: offset + 24))
            let fileNameLength = Int(data.readUInt16LE(at: offset + 28))
            let extraFieldLength = Int(data.readUInt16LE(at: offset + 30))
            let commentLength = Int(data.readUInt16LE(at: offset + 32))
            let localHeaderOffset = Int(data.readUInt32LE(at: offset + 42))
            
            let fileNameStart = offset + 46
            let fileNameEnd = fileNameStart + fileNameLength
            guard fileNameEnd <= data.count else { break }
            
            let fileNameData = data.subdata(in: fileNameStart..<fileNameEnd)
            let fileName = String(data: fileNameData, encoding: .utf8) ?? ""
            
            entries.append(JAREntry(
                name: fileName,
                localHeaderOffset: localHeaderOffset,
                compressedSize: compressedSize,
                uncompressedSize: uncompressedSize,
                compressionMethod: compressionMethod
            ))
            
            offset = fileNameEnd + extraFieldLength + commentLength
        }
        
        // Parse manifest for Main-Class
        if let manifestEntry = entries.first(where: { $0.name == "META-INF/MANIFEST.MF" }) {
            if let manifestData = try? extractEntry(manifestEntry) {
                if let manifestStr = String(data: manifestData, encoding: .utf8) {
                    parseManifest(manifestStr)
                }
            }
        }
    }
    
    private func findEOCD(in data: Data) -> Int? {
        // EOCD signature: 0x50 0x4b 0x05 0x06
        // Search backwards from end
        let minEOCDSize = 22
        for i in stride(from: data.count - minEOCDSize, to: max(0, data.count - 65557), by: -1) {
            if data[i] == 0x50 && data[i + 1] == 0x4b &&
               data[i + 2] == 0x05 && data[i + 3] == 0x06 {
                return i
            }
        }
        return nil
    }
    
    private func parseManifest(_ manifest: String) {
        let lines = manifest.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("Main-Class:") {
                mainClass = trimmed.replacingOccurrences(of: "Main-Class:", with: "")
                    .trimmingCharacters(in: .whitespaces)
                break
            }
        }
    }
    
    func extractEntry(_ entry: JAREntry) throws -> Data {
        guard let data = data else { throw JVMError.zipError("No data loaded") }
        
        let localOffset = entry.localHeaderOffset
        guard localOffset + 30 <= data.count else {
            throw JVMError.zipError("Invalid local header offset")
        }
        
        // Verify local file header signature
        guard data[localOffset] == 0x50 && data[localOffset + 1] == 0x4b &&
              data[localOffset + 2] == 0x03 && data[localOffset + 3] == 0x04 else {
            throw JVMError.zipError("Invalid local file header")
        }
        
        let localFileNameLength = Int(data.readUInt16LE(at: localOffset + 26))
        let localExtraLength = Int(data.readUInt16LE(at: localOffset + 28))
        let dataStart = localOffset + 30 + localFileNameLength + localExtraLength
        let dataEnd = dataStart + entry.compressedSize
        
        guard dataEnd <= data.count else {
            throw JVMError.zipError("Data extends beyond file")
        }
        
        let compressedData = data.subdata(in: dataStart..<dataEnd)
        
        if entry.compressionMethod == 0 {
            // Stored (no compression)
            return compressedData
        } else if entry.compressionMethod == 8 {
            // Deflate
            return try decompress(compressedData, uncompressedSize: entry.uncompressedSize)
        } else {
            throw JVMError.zipError("Unsupported compression method: \(entry.compressionMethod)")
        }
    }
    
    func extractClass(named name: String) throws -> Data? {
        guard let entry = entries.first(where: { $0.name == name }) else {
            return nil
        }
        return try extractEntry(entry)
    }
    
    private func decompress(_ data: Data, uncompressedSize: Int) throws -> Data {
        // Use Apple's Compression framework for DEFLATE
        let destinationBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: uncompressedSize)
        defer { destinationBuffer.deallocate() }
        
        let decompressedSize = data.withUnsafeBytes { (sourcePtr: UnsafeRawBufferPointer) -> Int in
            guard let sourceAddress = sourcePtr.baseAddress else { return 0 }
            return compression_decode_buffer(
                destinationBuffer,
                uncompressedSize,
                sourceAddress.assumingMemoryBound(to: UInt8.self),
                data.count,
                nil,
                COMPRESSION_ZLIB
            )
        }
        
        if decompressedSize == 0 {
            throw JVMError.zipError("Decompression failed")
        }
        
        return Data(bytes: destinationBuffer, count: decompressedSize)
    }
}

struct JAREntry {
    let name: String
    let localHeaderOffset: Int
    let compressedSize: Int
    let uncompressedSize: Int
    let compressionMethod: UShort
}

// Data extension for little-endian reading
extension Data {
    func readUInt16LE(at offset: Int) -> UShort {
        guard offset + 1 < count else { return 0 }
        return UShort(self[offset]) | (UShort(self[offset + 1]) << 8)
    }
    
    func readUInt32LE(at offset: Int) -> UInt32 {
        guard offset + 3 < count else { return 0 }
        return UInt32(self[offset]) |
               (UInt32(self[offset + 1]) << 8) |
               (UInt32(self[offset + 2]) << 16) |
               (UInt32(self[offset + 3]) << 24)
    }
}
