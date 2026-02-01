import Foundation
import Metal
import MetalKit

class TextureManager {
    static let shared = TextureManager()
    
    private var textures: [Int: MTLTexture] = [:]
    private var nextTextureId = 1
    
    func createTexture(width: Int, height: Int, pixels: [UInt32]) -> Int {
        let id = nextTextureId
        nextTextureId += 1
        
        guard let device = MTLCreateSystemDefaultDevice() else { return 0 }
        
        let textureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        textureDescriptor.usage = [.shaderRead]
        
        guard let texture = device.makeTexture(descriptor: textureDescriptor) else { return 0 }
        
        let region = MTLRegionMake2D(0, 0, width, height)
        
        // Convert [UInt32] (ARGB/ABGR) to UInt8 RGBA buffer if needed
        // For simplicity, assumed direct mapping or handled by swizzle in shader
        // Minecraft usually sends ARGB or ABGR.
        
        // Swift Array to UnsafePointer
        pixels.withUnsafeBytes { bufferPointer in
            if let baseAddress = bufferPointer.baseAddress {
                texture.replace(region: region, mipmapLevel: 0, withBytes: baseAddress, bytesPerRow: width * 4)
            }
        }
        
        textures[id] = texture
        return id
    }
    
    func getTexture(_ id: Int) -> MTLTexture? {
        return textures[id]
    }
}
