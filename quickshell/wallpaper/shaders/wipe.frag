#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
};

layout(binding = 1) uniform sampler2D from;
layout(binding = 2) uniform sampler2D to;

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 cFrom = texture(from, uv);
    vec4 cTo = texture(to, uv);

    // Smooth radial reveal from center with soft feathered edge
    float dist = length(uv - vec2(0.5, 0.5)) / 0.70710678;
    float feather = 0.14;
    float radius = progress * (1.0 + feather);
    float mask = 1.0 - smoothstep(radius - feather, radius, dist);

    fragColor = mix(cFrom, cTo, mask) * qt_Opacity;
}
