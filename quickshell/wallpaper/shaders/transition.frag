#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float aspect;
    float mode;     // 0=wave, 1=wipe, 2=grow(random origin), 3=outer, 4=center, 5=fade
    float originX;
    float originY;
};

layout(binding = 1) uniform sampler2D from;
layout(binding = 2) uniform sampler2D to;

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 cFrom = texture(from, uv);
    vec4 cTo = texture(to, uv);

    float mask = 0.0;
    float feather = 0.006; // crisp anti-aliased edge, no blurry blend
    int m = int(mode + 0.5);

    if (m == 0) {
        // Wave: sweeping diagonal sine-wave curtain
        float diag = (uv.x * 0.75 + uv.y * 0.25);
        float wave = sin(uv.y * 10.0 + progress * 4.0) * 0.045;
        float edge = progress * (1.0 + feather * 2.0) - feather;
        mask = 1.0 - smoothstep(edge - feather, edge + feather, diag + wave);
    } else if (m == 1) {
        // Wipe: clean angled diagonal wipe
        float diag = uv.x * 0.7 + uv.y * 0.3;
        float edge = progress * (1.0 + feather * 2.0) - feather;
        mask = 1.0 - smoothstep(edge - feather, edge + feather, diag);
    } else if (m == 2) {
        // Grow: expanding true circle from origin
        vec2 origin = vec2(originX, originY);
        vec2 diff = uv - origin;
        diff.x *= aspect;
        float maxD = length(vec2(max(origin.x, 1.0 - origin.x) * aspect, max(origin.y, 1.0 - origin.y)));
        float dist = length(diff) / max(maxD, 0.001);
        float r = progress * (1.0 + feather);
        mask = 1.0 - smoothstep(r - feather, r, dist);
    } else if (m == 3) {
        // Outer: shrinking iris from outer edges inward toward random origin
        vec2 origin = vec2(originX, originY);
        vec2 diff = uv - origin;
        diff.x *= aspect;
        float maxD = length(vec2(max(origin.x, 1.0 - origin.x) * aspect, max(origin.y, 1.0 - origin.y)));
        float dist = length(diff) / max(maxD, 0.001);
        float r = (1.0 - progress) * (1.0 + feather);
        mask = smoothstep(r - feather, r, dist);
    } else if (m == 4) {
        // Center: expanding true circle from center
        vec2 diff = uv - vec2(0.5, 0.5);
        diff.x *= aspect;
        float maxD = length(vec2(0.5 * aspect, 0.5));
        float dist = length(diff) / maxD;
        float r = progress * (1.0 + feather);
        mask = 1.0 - smoothstep(r - feather, r, dist);
    } else {
        // Fade: smooth crossfade
        mask = progress;
    }

    fragColor = mix(cFrom, cTo, clamp(mask, 0.0, 1.0)) * qt_Opacity;
}
