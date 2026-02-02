#include <metal_stdlib>
using namespace metal;

// Uniforms passed from CPU
struct Uniforms {
    float4x4 mvpMatrix;
};

// Vertex input from buffer
struct VertexIn {
    float4 position [[attribute(0)]];
    float2 texCoord [[attribute(1)]];
    float4 color [[attribute(2)]];
};

// Vertex output to fragment shader
struct VertexOut {
    float4 position [[position]];
    float2 texCoord;
    float4 color;
};

// Main Vertex Shader with MVP transformation
vertex VertexOut vertex_main(VertexIn in [[stage_in]],
                             constant Uniforms &uniforms [[buffer(1)]]) {
    VertexOut out;
    out.position = uniforms.mvpMatrix * in.position;
    out.texCoord = in.texCoord;
    out.color = in.color;
    return out;
}

// Fragment Shader for Solid Color rendering
fragment float4 fragment_color(VertexOut in [[stage_in]]) {
    return in.color;
}

// Fragment Shader for Textured rendering
fragment float4 fragment_textured(VertexOut in [[stage_in]],
                                  texture2d<float> texture [[texture(0)]],
                                  sampler textureSampler [[sampler(0)]]) {
    float4 texColor = texture.sample(textureSampler, in.texCoord);
    return texColor * in.color;
}

// Fragment Shader for Minecraft-style block rendering (with vertex color tinting)
fragment float4 fragment_block(VertexOut in [[stage_in]],
                               texture2d<float> texture [[texture(0)]],
                               sampler textureSampler [[sampler(0)]]) {
    float4 texColor = texture.sample(textureSampler, in.texCoord);
    // Discard fully transparent pixels
    if (texColor.a < 0.1) {
        discard_fragment();
    }
    return texColor * in.color;
}
