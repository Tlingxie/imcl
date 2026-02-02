import Foundation
import Metal
import MetalKit
import CoreGraphics
import ImageIO

class TextureManager {
    static let shared = TextureManager()
    
    private var device: MTLDevice?
    private var textures: [Int: MTLTexture] = [:]
    private var namedTextures: [String: MTLTexture] = [:]
    private var nextTextureId = 1
    private var samplerState: MTLSamplerState?
    
    private init() {
        device = MTLCreateSystemDefaultDevice()
        setupSampler()
    }
    
    private func setupSampler() {
        guard let device = device else { return }
        let descriptor = MTLSamplerDescriptor()
        descriptor.minFilter = .nearest
        descriptor.magFilter = .nearest
        descriptor.mipFilter = .nearest
        descriptor.sAddressMode = .repeat
        descriptor.tAddressMode = .repeat
        samplerState = device.makeSamplerState(descriptor: descriptor)
    }
    
    func getSampler() -> MTLSamplerState? {
        return samplerState
    }
    
    // Create texture from raw pixel data
    func createTexture(width: Int, height: Int, pixels: [UInt8]) -> Int {
        let id = nextTextureId
        nextTextureId += 1
        
        guard let device = device, width > 0, height > 0 else { return 0 }
        
        let textureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        textureDescriptor.usage = [.shaderRead]
        
        guard let texture = device.makeTexture(descriptor: textureDescriptor) else { return 0 }
        
        let region = MTLRegionMake2D(0, 0, width, height)
        pixels.withUnsafeBytes { bufferPointer in
            if let baseAddress = bufferPointer.baseAddress {
                texture.replace(region: region, mipmapLevel: 0, withBytes: baseAddress, bytesPerRow: width * 4)
            }
        }
        
        textures[id] = texture
        return id
    }
    
    // Load texture from PNG file
    func loadTexture(from url: URL) -> MTLTexture? {
        guard let device = device else { return nil }
        
        // Check cache
        if let cached = namedTextures[url.path] {
            return cached
        }
        
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) else {
            print("[TextureManager] Failed to load image: \(url.lastPathComponent)")
            return nil
        }
        
        let width = cgImage.width
        let height = cgImage.height
        
        let textureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        textureDescriptor.usage = [.shaderRead]
        
        guard let texture = device.makeTexture(descriptor: textureDescriptor) else { return nil }
        
        // Convert CGImage to RGBA bytes
        var pixelData = [UInt8](repeating: 0, count: width * height * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        
        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        let region = MTLRegionMake2D(0, 0, width, height)
        texture.replace(region: region, mipmapLevel: 0, withBytes: pixelData, bytesPerRow: width * 4)
        
        namedTextures[url.path] = texture
        print("[TextureManager] Loaded texture: \(url.lastPathComponent) (\(width)x\(height))")
        return texture
    }
    
    // Load texture by name from assets directory
    func loadTexture(named name: String, from assetsDir: URL) -> MTLTexture? {
        let texturePath = assetsDir.appendingPathComponent(name)
        return loadTexture(from: texturePath)
    }
    
    func getTexture(_ id: Int) -> MTLTexture? {
        return textures[id]
    }
    
    func getNamedTexture(_ path: String) -> MTLTexture? {
        return namedTextures[path]
    }
    
    // Create a default "missing texture" (magenta/black checkerboard)
    func createMissingTexture() -> MTLTexture? {
        let size = 16
        var pixels = [UInt8](repeating: 0, count: size * size * 4)
        
        for y in 0..<size {
            for x in 0..<size {
                let i = (y * size + x) * 4
                let isOdd = ((x / 4) + (y / 4)) % 2 == 0
                if isOdd {
                    pixels[i] = 255     // R (magenta)
                    pixels[i + 1] = 0   // G
                    pixels[i + 2] = 255 // B
                    pixels[i + 3] = 255 // A
                } else {
                    pixels[i] = 0       // R (black)
                    pixels[i + 1] = 0   // G
                    pixels[i + 2] = 0   // B
                    pixels[i + 3] = 255 // A
                }
            }
        }
        
        let id = createTexture(width: size, height: size, pixels: pixels)
        return getTexture(id)
    }
}
