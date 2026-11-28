#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float aspect;
};

layout(binding = 1) uniform sampler2D from;
layout(binding = 2) uniform sampler2D to;

void main() {
    vec2 uv = qt_TexCoord0;

    // Subtle zoom-out settle on incoming wallpaper + slight zoom-in on outgoing
    vec2 toUv = (uv - 0.5) * mix(1.04, 1.0, progress) + 0.5;
    vec2 fromUv = (uv - 0.5) * mix(1.0, 0.97, progress) + 0.5;

    vec4 cFrom = texture(from, fromUv);
    vec4 cTo = texture(to, toUv);

    // Aspect-corrected distance from center (true circle on 16:9 displays)
    vec2 centered = uv - vec2(0.5, 0.5);
    centered.x *= aspect;
    float maxDist = length(vec2(0.5 * aspect, 0.5));
    float dist = length(centered) / maxDist;

    // Outer-to-center iris reveal (43PR / awww "outer" transition)
    float feather = 0.08;
    float radius = (1.0 - progress) * (1.0 + feather);
    float mask = smoothstep(radius - feather, radius, dist);

    fragColor = mix(cFrom, cTo, mask) * qt_Opacity;
}
