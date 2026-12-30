#version 330 compatibility

#include "/settings.glsl"

#ifdef BLOOM
in vec2 texCoord;
uniform sampler2D colortex10;
uniform float viewWidth;
uniform float viewHeight;
layout(location = 0) out vec4 fragColor;

void main() {
    vec2 halfpixel = vec2(0.5 / viewWidth, 0.5 / viewHeight);
    vec3 col = texture2D(colortex10, texCoord + vec2(-halfpixel.x * 2.0, 0.0)).rgb;
    col += texture2D(colortex10, texCoord + vec2( halfpixel.x * 2.0, 0.0)).rgb;
    col += texture2D(colortex10, texCoord + vec2(0.0, -halfpixel.y * 2.0)).rgb;
    col += texture2D(colortex10, texCoord + vec2(0.0,  halfpixel.y * 2.0)).rgb;
    col += texture2D(colortex10, texCoord + vec2(-halfpixel.x,  halfpixel.y)).rgb * 2.0;
    col += texture2D(colortex10, texCoord + vec2( halfpixel.x,  halfpixel.y)).rgb * 2.0;
    col += texture2D(colortex10, texCoord + vec2(-halfpixel.x, -halfpixel.y)).rgb * 2.0;
    col += texture2D(colortex10, texCoord + vec2( halfpixel.x, -halfpixel.y)).rgb * 2.0;
    /* RENDERTARGETS: 3 */
    fragColor = vec4(col / 12.0, 1.0);
}
#else
void main() {
    discard;
}
#endif
