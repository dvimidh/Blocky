#version 330 compatibility

#include "/settings.glsl"

#ifdef BLOOM
in vec2 texCoord;
uniform sampler2D colortex11;
layout(location = 0) out vec4 fragColor;

vec3 downsample13(sampler2D tex, vec2 uv) {
    vec2 t = 1.0 / vec2(textureSize(tex, 0)); // one SOURCE texel

    // outer 3x3, spaced 2 texels apart
    vec3 a = texture2D(tex, uv + t * vec2(-2.0,  2.0)).rgb;
    vec3 b = texture2D(tex, uv + t * vec2( 0.0,  2.0)).rgb;
    vec3 c = texture2D(tex, uv + t * vec2( 2.0,  2.0)).rgb;
    vec3 d = texture2D(tex, uv + t * vec2(-2.0,  0.0)).rgb;
    vec3 e = texture2D(tex, uv).rgb;
    vec3 f = texture2D(tex, uv + t * vec2( 2.0,  0.0)).rgb;
    vec3 g = texture2D(tex, uv + t * vec2(-2.0, -2.0)).rgb;
    vec3 h = texture2D(tex, uv + t * vec2( 0.0, -2.0)).rgb;
    vec3 i = texture2D(tex, uv + t * vec2( 2.0, -2.0)).rgb;

    // inner 2x2
    vec3 j = texture2D(tex, uv + t * vec2(-1.0,  1.0)).rgb;
    vec3 k = texture2D(tex, uv + t * vec2( 1.0,  1.0)).rgb;
    vec3 l = texture2D(tex, uv + t * vec2(-1.0, -1.0)).rgb;
    vec3 m = texture2D(tex, uv + t * vec2( 1.0, -1.0)).rgb;

    return e * 0.125
         + (a + c + g + i) * 0.03125
         + (b + d + f + h) * 0.0625
         + (j + k + l + m) * 0.125;
}

void main() {
    /* RENDERTARGETS: 13 */
    fragColor = vec4(downsample13(colortex11, texCoord), 1.0);
}
#else
void main() {
    discard;
}
#endif