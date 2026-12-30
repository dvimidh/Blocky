#version 330 compatibility

#include "/settings.glsl"

#ifdef BLOOM
in vec2 texCoord;
uniform sampler2D colortex14;
uniform float viewWidth;
uniform float viewHeight;
layout(location = 0) out vec4 fragColor;

float gaussianWeight(float x, float sigma) {
    return exp(-(x * x) / (2.0 * sigma * sigma));
}

void main() {
    int kernelSize = int(BLOOM_SPREAD);
    vec2 pixelSize = vec2(1.0 / viewWidth, 1.0 / viewHeight);
    vec4 sum = vec4(0.0);
    float weightSum = 0.0;

    for (int i = -kernelSize; i <= kernelSize; ++i) {
        float weight = gaussianWeight(float(i), float(kernelSize) * 0.3333333);
        vec2 sampleOffset = vec2(0.0, float(i) * pixelSize.y);
        sum += texture2D(colortex14, texCoord + sampleOffset) * weight;
        weightSum += weight;
    }

    /* RENDERTARGETS: 13 */
    fragColor = sum / weightSum;
}
#else
void main() {
    discard;
}
#endif
