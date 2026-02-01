import Foundation
import Metal
import MetalKit
import simd

/// Metal Rendering Backend for Minecraft
/// Translates OpenGL-style commands to Metal primitive draws
class MetalRenderer: NSObject, MTKViewDelegate {
    
    // Core Metal objects
    var device: MTLDevice!
    var commandQueue: MTLCommandQueue!
    var renderPipeline: MTLRenderPipelineState!
    
    // Viewport state
    var viewportSize: vector_uint2 = vector_uint2(0, 0)
    
    // Rendering state
    private var currentColor: SIMD4<Float> = SIMD4<Float>(1, 1, 1, 1)
    
    // Queue of commands from JVM
    private struct RenderCommand {
        enum CommandType {
            case clear(r: Double, g: Double, b: Double, a: Double)
            case draw(vertices: [Float])
            case viewport(x: Int, y: Int, w: Int, h: Int)
        }
        let type: CommandType
    }
    
    private var commandList: [RenderCommand] = []
    private let commandLock = NSLock()
    
    override init() {
        super.init()
        
        // Setup Metal
        guard let defaultDevice = MTLCreateSystemDefaultDevice() else {
            print("Metal is not supported on this device")
            return
        }
        
        self.device = defaultDevice
        self.commandQueue = device.makeCommandQueue()
        
        setupPipeline()
    }
    
    private var pipelineState: MTLRenderPipelineState?

    private func setupPipeline() {
        guard let device = device else { return }
        
        let library = device.makeDefaultLibrary()
        let vertexFunction = library?.makeFunction(name: "vertex_main")
        let fragmentFunction = library?.makeFunction(name: "fragment_main")
        
        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.label = "Basic Pipeline"
        pipelineDescriptor.vertexFunction = vertexFunction
        pipelineDescriptor.fragmentFunction = fragmentFunction
        pipelineDescriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        
        // Vertex Descriptor
        let vertexDescriptor = MTLVertexDescriptor()
        // Attribute 0: Position
        vertexDescriptor.attributes[0].format = .float4
        vertexDescriptor.attributes[0].offset = 0
        vertexDescriptor.attributes[0].bufferIndex = 0
        // Attribute 1: TexCoord
        vertexDescriptor.attributes[1].format = .float2
        vertexDescriptor.attributes[1].offset = 16
        vertexDescriptor.attributes[1].bufferIndex = 0
        vertexDescriptor.layouts[0].stride = 24
        
        pipelineDescriptor.vertexDescriptor = vertexDescriptor
        
        do {
            pipelineState = try device.makeRenderPipelineState(descriptor: pipelineDescriptor)
        } catch {
            print("Failed to create pipeline state: \(error)")
        }
    }

    
    // MARK: - MTKViewDelegate
    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        viewportSize.x = UInt32(size.width)
        viewportSize.y = UInt32(size.height)
    }
    
    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let renderPassDescriptor = view.currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let renderEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
            return
        }
        
        // Process collected commands
        commandLock.lock()
        let commands = self.commandList
        self.commandList.removeAll()
        commandLock.unlock()
        
        for cmd in commands {
            switch cmd.type {
            case .clear(let r, let g, let b, let a):
                // In Metal, clear is usually done via loadAction in renderPassDescriptor
                // But since we are mid-frame, we might need a separate mechanism
                // For simplicity in this bridge, we assume clear happens at start
                // and is handled by the view's default clear color if possible
                // or we could use a clear-rect draw
                break
                
            case .viewport(let x, let y, let w, let h):
                let viewport = MTLViewport(
                    originX: Double(x), originY: Double(y),
                    width: Double(w), height: Double(h),
                    znear: 0.0, zfar: 1.0
                )
                renderEncoder.setViewport(viewport)
                
            case .draw(_):
                // Draw logic would go here
                break
            }
        }
        
        renderEncoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
    
    // MARK: - Public API (called from JVM Stubs)
    
    func clear(r: Float, g: Float, b: Float, a: Float) {
        commandLock.lock()
        commandList.append(RenderCommand(type: .clear(r: Double(r), g: Double(g), b: Double(b), a: Double(a))))
        commandLock.unlock()
    }
    
    func setViewport(x: Int, y: Int, w: Int, h: Int) {
        commandLock.lock()
        commandList.append(RenderCommand(type: .viewport(x: x, y: y, w: w, h: h)))
        commandLock.unlock()
    }
    

}
