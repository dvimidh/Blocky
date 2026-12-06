#version 330 compatibility

#include "/settings.glsl"

//uniforms
uniform sampler2D gtexture;

//vertexToFragment
in vec2 texCoord;
in vec3 foliageColor;
in vec3 viewpos;
uniform float rainStrength;
uniform mat4 gbufferModelView;
uniform float sunAngle;
uniform vec3 sunPosition;
float sunAmount = dot(normalize(viewpos), normalize(sunPosition));

/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 outColor0;
 

void main() {

    float upDot = dot(normalize(viewpos), gbufferModelView[1].xyz); 

    vec4 outputColorData = texture2D(gtexture,texCoord);
    vec3 albedo = pow(clamp(outputColorData.rgb, 0.0, 1.0),vec3(2.2)) * pow(clamp(foliageColor, 0.0, 1.0),vec3(2.2));
    float transparency = clamp(outputColorData.a, 0.0, 1.0);


    if(outputColorData.a < 0.01) {
        discard;
    }   

    outColor0 = vec4(outputColorData.rgb, transparency);

    transparency *= clamp(upDot + 0.15, 0.0, 1.0);
    if (sunAmount < 0.0) {
        albedo *= 4.0;
        #if TONEMAP == 0
            albedo *= 0.5;
        #endif
    }
    if (sunAmount > 0.0) {
        albedo *= (2.0 - sunAmount) * vec3(1.7, 0.5, 0.1);
        albedo *= 20.0;
        albedo *= mix(vec3(15.0, 0.0001, 0.0005), vec3(1.00), pow(clamp(upDot, 0.0, 1.0), 0.1));
        #if TONEMAP == 0
            albedo *= 0.1;
        #endif
    }

    outColor0 = vec4(pow(albedo, vec3(1.0 / 2.2)), transparency * (1.0 - rainStrength * 0.9));

}
    