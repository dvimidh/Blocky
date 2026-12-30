#version 330 compatibility

uniform sampler2D gtexture;
uniform vec4 entityColor;

in vec2 texCoord;
in vec3 foliageColor;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor0;

void main() {
    vec4 tex = texture2D(gtexture, texCoord);

    if (tex.a < 0.1) {
        discard;
    }

    vec3 albedo = pow(
        tex.rgb * foliageColor,
        vec3(2.2)
    );

    outColor0 = vec4(albedo * 4.8, 1.0);

}