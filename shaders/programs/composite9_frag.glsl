#version 330 compatibility

#include "/settings.glsl"

#ifdef BLOOM
in vec2 texCoord;
uniform sampler2D colortex11;
layout(location = 0) out vec4 fragColor;

vec3 upsampleTent(sampler2D tex, vec2 uv) {
    vec2 t = 1.0 / vec2(textureSize(tex, 0));

    vec3 col = texture(tex, uv).rgb * 4.0;

    col += texture(tex, uv + t * vec2(-1.0,  0.0)).rgb * 2.0;
    col += texture(tex, uv + t * vec2( 1.0,  0.0)).rgb * 2.0;
    col += texture(tex, uv + t * vec2( 0.0, -1.0)).rgb * 2.0;
    col += texture(tex, uv + t * vec2( 0.0,  1.0)).rgb * 2.0;

    col += texture(tex, uv + t * vec2(-1.0, -1.0)).rgb;
    col += texture(tex, uv + t * vec2( 1.0, -1.0)).rgb;
    col += texture(tex, uv + t * vec2(-1.0,  1.0)).rgb;
    col += texture(tex, uv + t * vec2( 1.0,  1.0)).rgb;

    return col / 16.0;
}

void main() {
    /* RENDERTARGETS: 10 */
    fragColor = vec4(upsampleTent(colortex11, texCoord), 1.0);
}
#else
void main() {
    discard;
}
#endif