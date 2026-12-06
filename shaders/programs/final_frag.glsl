#version 330 compatibility

#include "/settings.glsl"
in vec2 texCoord;
uniform sampler2D colortex0;
uniform sampler2D colortex2;
uniform sampler2D colortex4;

// Timothy Lottes 2016, "Advanced Techniques and Optimization of HDR Color Pipelines"
// https://gpuopen.com/wp-content/uploads/2016/03/GdcVdrLottes.pdf
vec3 tonemap_lottes(vec3 rgb) {
	const vec3 a      = vec3(1.6); // Constrast
	const vec3 d      = vec3(1.02); // Shoulder contrast	
	const vec3 hdr_max = vec3(6.0);  // White point
	const vec3 mid_in  = vec3(0.13); // Fixed midpoint x		
	const vec3 mid_out = vec3(0.085); // Fixed midput y

	const vec3 b =
		(-pow(mid_in, a) + pow(hdr_max, a) * mid_out) /	
		((pow(hdr_max, a * d) - pow(mid_in, a * d)) * mid_out);
	const vec3 c =
		(pow(hdr_max, a * d) * pow(mid_in, a) - pow(hdr_max, a) * pow(mid_in, a * d) * mid_out) /
		((pow(hdr_max, a * d) - pow(mid_in, a * d)) * mid_out);

	return pow(rgb, a) / (pow(rgb, a * d) * b + c);
}

vec3 tonemapMe(vec3 color) {
	float exposure = 3.0;
	// Apply tonemapping operator here
	color = pow((1.-(1./(1.+pow(color, vec3(exposure))))), vec3(1./exposure));
	return color;
}
vec3 tonemapMe2(vec3 color) {
	float exposure = 10.0;
	// Apply tonemapping operator here
	color = 1.-(1./(1.+pow(color, vec3(exposure)))) - (color-1.-(1./(1.+pow(color, vec3(exposure)))));
	return color;
}
vec3 tonemapMe3(vec3 color) {
	float exposure = 6.*EXPOSURE;
	// Apply tonemapping operator here
	color = pow((pow(color, vec3(exposure)))/(1.+pow(color, vec3(exposure))), vec3(1./exposure));
	return color;
}
vec3 increaseSaturation(vec3 rgb, float adjustment) {
    const vec3 W = vec3(0.3333333, 0.3333333, 0.3333333); // Luminance weights
    vec3 intensity = vec3(dot(rgb, W)); // Calculate luminance (grayscale)
    return mix(intensity, rgb, adjustment); // Interpolate between grayscale and original color
}

void main() {
	vec3 color = texture2DLod(colortex0, texCoord, 0.0).rgb;
	#ifdef GODRAYS
        color = color + tonemapMe3(texture2D(colortex2, texCoord).rgb);
    #endif
	#if TONEMAP == 0
		color = tonemapMe3(color);
	#endif
	#if TONEMAP == 1
    color = mix(tonemap_lottes(color), color, 0.0); 
	#endif
	color = increaseSaturation(color, SATURATION);
	//color = vec3(0.0);

    /*DRAWBUFFERS:0 */
    //color = color / (color+vec3(1.0));
    //color = vec3(1.0) - exp(-color * exposure);
	//color = texture2D(colortex4, texCoord).rgb;
    gl_FragData[0] = vec4(color, 1.0);
	//gl_FragData[0] = vec4(color, 1.0);
}