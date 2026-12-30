#version 330 compatibility

#include "/settings.glsl"


//uniforms
uniform sampler2D gtexture;
uniform sampler2D lightmap;
uniform sampler2D normals;
uniform sampler2D specular;
uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;
uniform sampler2D depthtex0;
uniform sampler2DShadow shadowtex0HW;
uniform usampler3D cSampler1;
uniform usampler3D cSampler2;
uniform mat4 gbufferModelViewInverse;
uniform mat4 modelViewMatrixInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferProjection;
uniform int worldTime;
uniform int entityId;
uniform float far;
uniform float dhNearPlane;
uniform vec3 shadowLightPosition;
uniform vec3 cameraPosition;
uniform float sunAngle;
uniform float viewHeight;
uniform float viewWidth;
uniform float rainStrength;

 vec3 projectAndDivide(mat4 projectionMatrix, vec3 position){
    vec4 homPos = projectionMatrix * vec4(position, 1.0);
    return homPos.xyz / homPos.w;
}

//vertexToFragment
in vec2 texCoord;
in vec3 foliageColor;
in vec2 lightMapCoords;
in vec3 viewSpacePosition;
in vec3 geoNormal;
in vec4 tangent;
in float ao;
in float EntityID;
uniform vec4 entityColor;
in vec3 foot_pos;
vec3 sunColor = vec3(1);
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 outColor0;
#include "/programs/include/wave.glsl"
#include "/programs/include/functions.glsl"
#include "/programs/include/SunColorCalc.glsl"
void main() {

    vec4 outputColorData = texture2D(gtexture,texCoord);
    vec3 albedo = mix(pow(outputColorData.rgb,vec3(2.2)) * pow(foliageColor,vec3(2.2)), entityColor.rgb*10.0 + 0.4, entityColor.a);
    float transparency = outputColorData.a;
    if (abs(float(entityId)-10100.0) < 0.5) {
        albedo = albedo.rgb*2.0;
        //transparency = transparency * min((albedo.r + albedo.g + albedo.b + 1.0)/2.0, 1.0);
    }
    if(transparency < 0.001) {
        discard;
    }

    
   sunColor = SunColor(sunAngle, rainStrength);
    vec4 outputColor = lightingCalculations(albedo, sunColor, -1.0, sunAngle, worldTime, transparency, ao);

    float distanceFromCamera = distance(viewSpacePosition, vec3(0));
    float dhBlend = smoothstep(far-.5*far, far, distanceFromCamera);
    transparency = outputColor.a;
    outColor0 =vec4(pow(outputColor.rgb,vec3(1/2.2)), transparency);
}
