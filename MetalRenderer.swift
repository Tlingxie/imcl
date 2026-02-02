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
    
    // Pipeline states
    private var colorPipeline: MTLRenderPipelineState?
    private var texturePipeline: MTLRenderPipelineState?
    
    // Viewport state
    var viewportSize: vector_uint2 = vector_uint2(800, 600)
    
    // OpenGL Emulation State
    private var clearColor: (r: Float, g: Float, b: Float, a: Float) = (0.2, 0.3, 0.4, 1.0)
    private var currentColor: SIMD4<Float> = SIMD4<Float>(1, 1, 1, 1)
    private var currentTexCoord: SIMD2<Float> = SIMD2<Float>(0, 0)
    
    // Vertex collection (glBegin/glEnd emulation)
    private var isCollectingVertices = false
    private var currentPrimitiveType: MTLPrimitiveType = .triangle
    private var collectedVertices: [Vertex] = []
    
    // Batched draw calls for this frame
    private var pendingBatches: [DrawBatch] = []
    private let batchLock = NSLock()
    
    // Matrix stacks (OpenGL emulation)
    private var projectionMatrix: simd_float4x4 = matrix_identity_float4x4
    private var modelViewMatrix: simd_float4x4 = matrix_identity_float4x4
    private var matrixStack: [simd_float4x4] = []
    private var currentMatrixMode: Int = 0x1701 // GL_MODELVIEW
    
    // Current bound texture
    private var boundTextureId: Int = 0
    
    // Vertex structure matching shader
    struct Vertex {
        var position: SIMD4<Float>
        var texCoord: SIMD2<Float>
        var color: SIMD4<Float>
    }
    
    struct DrawBatch {
        var vertices: [Vertex]
        var primitiveType: MTLPrimitiveType
        var textureId: Int
        var mvpMatrix: simd_float4x4
    }
    
    // Uniforms for shader
    struct Uniforms {
        var mvpMatrix: simd_float4x4
    }
    
    override init() {
        super.init()
        
        guard let defaultDevice = MTLCreateSystemDefaultDevice() else {
            print("[MetalRenderer] Metal is not supported")
            return
        }
        
        self.device = defaultDevice
        self.commandQueue = device.makeCommandQueue()
        
        setupPipelines()
        print("[MetalRenderer] Initialized successfully")
    }
    
    private func setupPipelines() {
        guard let device = device else { return }
        
        let library = device.makeDefaultLibrary()
        let vertexFunction = library?.makeFunction(name: "vertex_main")
        let colorFragment = library?.makeFunction(name: "fragment_color")
        let textureFragment = library?.makeFunction(name: "fragment_textured")
        
        // Vertex descriptor with position, texcoord, and color
        let vertexDescriptor = MTLVertexDescriptor()
        // Position (float4) at offset 0
        vertexDescriptor.attributes[0].format = .float4
        vertexDescriptor.attributes[0].offset = 0
        vertexDescriptor.attributes[0].bufferIndex = 0
        // TexCoord (float2) at offset 16
        vertexDescriptor.attributes[1].format = .float2
        vertexDescriptor.attributes[1].offset = 16
        vertexDescriptor.attributes[1].bufferIndex = 0
        // Color (float4) at offset 24
        vertexDescriptor.attributes[2].format = .float4
        vertexDescriptor.attributes[2].offset = 24
        vertexDescriptor.attributes[2].bufferIndex = 0
        vertexDescriptor.layouts[0].stride = 40 // 16 + 8 + 16
        
        // Color pipeline
        let colorDesc = MTLRenderPipelineDescriptor()
        colorDesc.label = "Color Pipeline"
        colorDesc.vertexFunction = vertexFunction
        colorDesc.fragmentFunction = colorFragment
        colorDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        colorDesc.colorAttachments[0].isBlendingEnabled = true
        colorDesc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        colorDesc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        colorDesc.vertexDescriptor = vertexDescriptor
        
        do {
            colorPipeline = try device.makeRenderPipelineState(descriptor: colorDesc)
        } catch {
            print("[MetalRenderer] Failed to create color pipeline: \(error)")
        }
        
        // Texture pipeline (if shader exists)
        if textureFragment != nil {
            let texDesc = MTLRenderPipelineDescriptor()
            texDesc.label = "Texture Pipeline"
            texDesc.vertexFunction = vertexFunction
            texDesc.fragmentFunction = textureFragment
            texDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
            texDesc.colorAttachments[0].isBlendingEnabled = true
            texDesc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
            texDesc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
            texDesc.vertexDescriptor = vertexDescriptor
            
            do {
                texturePipeline = try device.makeRenderPipelineState(descriptor: texDesc)
            } catch {
                print("[MetalRenderer] Failed to create texture pipeline: \(error)")
            }
        }
    }
    
    // MARK: - MTKViewDelegate
    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        viewportSize.x = UInt32(size.width)
        viewportSize.y = UInt32(size.height)
    }
    
    func draw(in view: MTKView) {
        view.clearColor = MTLClearColor(
            red: Double(clearColor.r),
            green: Double(clearColor.g),
            blue: Double(clearColor.b),
            alpha: Double(clearColor.a)
        )
        
        guard let drawable = view.currentDrawable,
              let renderPassDescriptor = view.currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let renderEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
            return
        }
        
        // Collect batches
        batchLock.lock()
        let batches = self.pendingBatches
        self.pendingBatches.removeAll()
        batchLock.unlock()
        
        // If no batches, draw a test quad
        if batches.isEmpty {
            drawTestQuad(encoder: renderEncoder)
        } else {
            // Render all batches
            for batch in batches {
                renderBatch(batch, encoder: renderEncoder)
            }
        }
        
        renderEncoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
    
    private func drawTestQuad(encoder: MTLRenderCommandEncoder) {
        guard let pipeline = colorPipeline else { return }
        
        encoder.setRenderPipelineState(pipeline)
        
        let vertices: [Vertex] = [
            Vertex(position: SIMD4(-0.5, -0.5, 0, 1), texCoord: SIMD2(0, 0), color: SIMD4(1, 0, 1, 1)),
            Vertex(position: SIMD4( 0.5, -0.5, 0, 1), texCoord: SIMD2(1, 0), color: SIMD4(1, 0, 1, 1)),
            Vertex(position: SIMD4(-0.5,  0.5, 0, 1), texCoord: SIMD2(0, 1), color: SIMD4(1, 0, 1, 1)),
            Vertex(position: SIMD4( 0.5, -0.5, 0, 1), texCoord: SIMD2(1, 0), color: SIMD4(1, 0, 1, 1)),
            Vertex(position: SIMD4( 0.5,  0.5, 0, 1), texCoord: SIMD2(1, 1), color: SIMD4(1, 0, 1, 1)),
            Vertex(position: SIMD4(-0.5,  0.5, 0, 1), texCoord: SIMD2(0, 1), color: SIMD4(1, 0, 1, 1)),
        ]
        
        let buffer = device.makeBuffer(bytes: vertices, length: MemoryLayout<Vertex>.stride * vertices.count, options: [])
        encoder.setVertexBuffer(buffer, offset: 0, index: 0)
        
        var uniforms = Uniforms(mvpMatrix: matrix_identity_float4x4)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 1)
        
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)
    }
    
    private func renderBatch(_ batch: DrawBatch, encoder: MTLRenderCommandEncoder) {
        guard !batch.vertices.isEmpty else { return }
        
        // For now, always use color pipeline (texturing will be added later)
        guard let pipeline = colorPipeline else { return }
        encoder.setRenderPipelineState(pipeline)
        
        // Set vertex buffer
        let buffer = device.makeBuffer(bytes: batch.vertices, length: MemoryLayout<Vertex>.stride * batch.vertices.count, options: [])
        encoder.setVertexBuffer(buffer, offset: 0, index: 0)
        
        // Set uniforms
        var uniforms = Uniforms(mvpMatrix: batch.mvpMatrix)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 1)
        
        encoder.drawPrimitives(type: batch.primitiveType, vertexStart: 0, vertexCount: batch.vertices.count)
    }
    
    // MARK: - OpenGL Emulation API
    
    func glClearColor(_ r: Float, _ g: Float, _ b: Float, _ a: Float) {
        clearColor = (r, g, b, a)
    }
    
    func glClear(_ mask: Int) {
        // Clear is handled automatically by MTKView
    }
    
    func glColor4f(_ r: Float, _ g: Float, _ b: Float, _ a: Float) {
        currentColor = SIMD4(r, g, b, a)
    }
    
    func glColor3f(_ r: Float, _ g: Float, _ b: Float) {
        currentColor = SIMD4(r, g, b, 1.0)
    }
    
    func glTexCoord2f(_ u: Float, _ v: Float) {
        currentTexCoord = SIMD2(u, v)
    }
    
    func glVertex3f(_ x: Float, _ y: Float, _ z: Float) {
        guard isCollectingVertices else { return }
        
        let vertex = Vertex(
            position: SIMD4(x, y, z, 1.0),
            texCoord: currentTexCoord,
            color: currentColor
        )
        collectedVertices.append(vertex)
    }
    
    func glVertex2f(_ x: Float, _ y: Float) {
        glVertex3f(x, y, 0)
    }
    
    func glBegin(_ mode: Int) {
        isCollectingVertices = true
        collectedVertices.removeAll()
        
        // Map OpenGL mode to Metal
        switch mode {
        case 0x0004: // GL_TRIANGLES
            currentPrimitiveType = .triangle
        case 0x0005: // GL_TRIANGLE_STRIP
            currentPrimitiveType = .triangleStrip
        case 0x0006: // GL_TRIANGLE_FAN
            currentPrimitiveType = .triangle // Will convert
        case 0x0007: // GL_QUADS
            currentPrimitiveType = .triangle // Will convert to triangles
        case 0x0001: // GL_LINES
            currentPrimitiveType = .line
        case 0x0002: // GL_LINE_LOOP
            currentPrimitiveType = .lineStrip
        case 0x0003: // GL_LINE_STRIP
            currentPrimitiveType = .lineStrip
        case 0x0000: // GL_POINTS
            currentPrimitiveType = .point
        default:
            currentPrimitiveType = .triangle
        }
    }
    
    func glEnd() {
        guard isCollectingVertices else { return }
        isCollectingVertices = false
        
        var finalVertices = collectedVertices
        
        // Convert quads to triangles (Metal doesn't support quads)
        if collectedVertices.count >= 4 && collectedVertices.count % 4 == 0 {
            finalVertices = []
            for i in stride(from: 0, to: collectedVertices.count, by: 4) {
                // Quad: v0, v1, v2, v3 -> Triangles: (v0, v1, v2), (v0, v2, v3)
                finalVertices.append(collectedVertices[i])
                finalVertices.append(collectedVertices[i + 1])
                finalVertices.append(collectedVertices[i + 2])
                finalVertices.append(collectedVertices[i])
                finalVertices.append(collectedVertices[i + 2])
                finalVertices.append(collectedVertices[i + 3])
            }
        }
        
        guard !finalVertices.isEmpty else { return }
        
        let mvp = projectionMatrix * modelViewMatrix
        let batch = DrawBatch(
            vertices: finalVertices,
            primitiveType: currentPrimitiveType,
            textureId: boundTextureId,
            mvpMatrix: mvp
        )
        
        batchLock.lock()
        pendingBatches.append(batch)
        batchLock.unlock()
    }
    
    func glBindTexture(_ target: Int, _ textureId: Int) {
        boundTextureId = textureId
    }
    
    // MARK: - Matrix Operations
    
    func glMatrixMode(_ mode: Int) {
        currentMatrixMode = mode
    }
    
    func glLoadIdentity() {
        if currentMatrixMode == 0x1701 { // GL_MODELVIEW
            modelViewMatrix = matrix_identity_float4x4
        } else {
            projectionMatrix = matrix_identity_float4x4
        }
    }
    
    func glPushMatrix() {
        if currentMatrixMode == 0x1701 {
            matrixStack.append(modelViewMatrix)
        } else {
            matrixStack.append(projectionMatrix)
        }
    }
    
    func glPopMatrix() {
        guard let last = matrixStack.popLast() else { return }
        if currentMatrixMode == 0x1701 {
            modelViewMatrix = last
        } else {
            projectionMatrix = last
        }
    }
    
    func glTranslatef(_ x: Float, _ y: Float, _ z: Float) {
        let translation = simd_float4x4(columns: (
            SIMD4(1, 0, 0, 0),
            SIMD4(0, 1, 0, 0),
            SIMD4(0, 0, 1, 0),
            SIMD4(x, y, z, 1)
        ))
        
        if currentMatrixMode == 0x1701 {
            modelViewMatrix = modelViewMatrix * translation
        } else {
            projectionMatrix = projectionMatrix * translation
        }
    }
    
    func glScalef(_ x: Float, _ y: Float, _ z: Float) {
        let scale = simd_float4x4(columns: (
            SIMD4(x, 0, 0, 0),
            SIMD4(0, y, 0, 0),
            SIMD4(0, 0, z, 0),
            SIMD4(0, 0, 0, 1)
        ))
        
        if currentMatrixMode == 0x1701 {
            modelViewMatrix = modelViewMatrix * scale
        } else {
            projectionMatrix = projectionMatrix * scale
        }
    }
    
    func glRotatef(_ angle: Float, _ x: Float, _ y: Float, _ z: Float) {
        let radians = angle * .pi / 180.0
        let c = cos(radians)
        let s = sin(radians)
        let len = sqrt(x*x + y*y + z*z)
        guard len > 0 else { return }
        
        let nx = x / len, ny = y / len, nz = z / len
        
        let rotation = simd_float4x4(columns: (
            SIMD4(nx*nx*(1-c)+c, nx*ny*(1-c)+nz*s, nx*nz*(1-c)-ny*s, 0),
            SIMD4(nx*ny*(1-c)-nz*s, ny*ny*(1-c)+c, ny*nz*(1-c)+nx*s, 0),
            SIMD4(nx*nz*(1-c)+ny*s, ny*nz*(1-c)-nx*s, nz*nz*(1-c)+c, 0),
            SIMD4(0, 0, 0, 1)
        ))
        
        if currentMatrixMode == 0x1701 {
            modelViewMatrix = modelViewMatrix * rotation
        } else {
            projectionMatrix = projectionMatrix * rotation
        }
    }
    
    func glOrtho(_ left: Float, _ right: Float, _ bottom: Float, _ top: Float, _ near: Float, _ far: Float) {
        let ortho = simd_float4x4(columns: (
            SIMD4(2/(right-left), 0, 0, 0),
            SIMD4(0, 2/(top-bottom), 0, 0),
            SIMD4(0, 0, -2/(far-near), 0),
            SIMD4(-(right+left)/(right-left), -(top+bottom)/(top-bottom), -(far+near)/(far-near), 1)
        ))
        projectionMatrix = ortho
    }
    
    func glFrustum(_ left: Float, _ right: Float, _ bottom: Float, _ top: Float, _ near: Float, _ far: Float) {
        let frustum = simd_float4x4(columns: (
            SIMD4(2*near/(right-left), 0, 0, 0),
            SIMD4(0, 2*near/(top-bottom), 0, 0),
            SIMD4((right+left)/(right-left), (top+bottom)/(top-bottom), -(far+near)/(far-near), -1),
            SIMD4(0, 0, -2*far*near/(far-near), 0)
        ))
        projectionMatrix = frustum
    }
    
    func gluPerspective(_ fovy: Float, _ aspect: Float, _ zNear: Float, _ zFar: Float) {
        let f = 1.0 / tan(fovy * .pi / 360.0)
        let perspective = simd_float4x4(columns: (
            SIMD4(f/aspect, 0, 0, 0),
            SIMD4(0, f, 0, 0),
            SIMD4(0, 0, (zFar+zNear)/(zNear-zFar), -1),
            SIMD4(0, 0, 2*zFar*zNear/(zNear-zFar), 0)
        ))
        projectionMatrix = perspective
    }
    
    func glViewport(_ x: Int, _ y: Int, _ width: Int, _ height: Int) {
        viewportSize = vector_uint2(UInt32(width), UInt32(height))
    }
}
