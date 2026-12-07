#version 330 compatibility

#include "/settings.glsl"
//based on https://moonjump.com/game-dev-mechanics-volumetric-lighting-god-rays-how-it-works/
in vec2 texCoord;
uniform sampler2D colortex4;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform mat4 gbufferProjection;

float density = 0.9;
int steps = GODRAYS_SAMPLES;
float decay = 0.8;
vec2 getLightUV(vec3 lightPosition, out bool inFront) {
    vec4 lightClip = gbufferProjection * vec4(normalize(lightPosition), 0.0);
    inFront = lightClip.w > 0.0;

    if (!inFront) {
        return vec2(0.0);
    }

    return lightClip.xy / lightClip.w * 0.5 + 0.5;
}

float interleavedGradientNoise(vec2 p) {
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

vec3 radialBlur(vec2 uv, vec2 lightUV) {
    vec2 uvStep = (uv - lightUV) * density / float(steps);
    float jitter = interleavedGradientNoise(gl_FragCoord.xy);
    vec2 sampleUV = uv + uvStep * (1.0 - jitter*0.5);
    float lightmult = 1.0;
    vec3 color = vec3(0.0);
    float weightSum = 0.0;
    float stepDecay = pow(decay, 16.0 / float(steps));
    for (int i = 0; i < steps; i++) {
        sampleUV -= uvStep;
        if (sampleUV.x >= 0.0 && sampleUV.x <= 1.0 &&
            sampleUV.y >= 0.0 && sampleUV.y <= 1.0) {
            color += texture2D(colortex4, sampleUV).rgb * lightmult;
        }
        weightSum += lightmult;
        lightmult *= stepDecay;
    }

    return color / max(weightSum, 1e-5);
}

void main() {

    #ifndef GODRAYS
        discard;
    #endif
    bool sunInFront;
    bool moonInFront;
    vec2 sunUV = getLightUV(sunPosition, sunInFront);
    vec2 moonUV = getLightUV(moonPosition, moonInFront);
    vec3 color = vec3(0.0);

    if (sunInFront) {
        color += radialBlur(texCoord, sunUV);
    }
    if (moonInFront) {
        color += radialBlur(texCoord, moonUV);
    }
    #if TONEMAP == 0
        color = min(color, vec3(0.1));
    #endif
    /*DRAWBUFFERS:2*/
    gl_FragData[0] = vec4(color, 1.0);
}
