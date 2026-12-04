#version 330 compatibility

#include "/settings.glsl"

#ifdef BLOOM

in vec2 texCoord; // full-res input
uniform sampler2D colortex3;
float offset = BLOOM_SPREAD;        
uniform float viewWidth;
uniform float viewHeight;
vec2 frameSizeRCP = vec2(1.0 / viewWidth, 1.0 / viewHeight);
float gaussianWeight(float x, float sigma)
{
	/* e ^ ( - x² / 2 σ² ) */
	return exp(-(x * x) / (2.0 * sigma * sigma));
}
vec2 direction = vec2(1.0, 0.0); // Horizontal blur
void main() {

    int kernel_size = int(BLOOM_SPREAD); 

	vec4 sum = vec4(0.0);
	/* Sum of all weights */
	float weightSum = 0.0;
	
	/* How big one side of the sampled line is */

	/* Sample along the direction vector (horizontal or vertical) */
	for (int i = -kernel_size; i <= kernel_size; ++i) {
		/* Calculate the required weight for this 1D sample */
		float w = gaussianWeight(float(i), 0.333333333*kernel_size);
		
		/* Offset from the current pixel along the specified direction */
		vec2 offset = vec2(i) * direction * frameSizeRCP;

		/* Read and sum up the contribution of that pixel, weighted */
		sum += texture2D(colortex3, texCoord + offset) * w;
		weightSum += w;
	}

	/* Return the sum, divided by the total weight (normalization) */
	

    /*DRAWBUFFERS:3 */
    
	gl_FragData[0] = (sum / weightSum);

}

#else
void main() {
    discard;
}
#endif
