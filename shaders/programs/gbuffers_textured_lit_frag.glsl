#version 330 compatibility

uniform sampler2D lightmap;
uniform sampler2D gtexture;
uniform float sunAngle;
uniform float rainStrength;
uniform float alphaTestRef = 0.02;

#include "/settings.glsl"
#include "/programs/include/SunColorCalc.glsl"
in vec2 lmcoord;
in vec2 texcoord;
in vec4 glcolor;
    
/* RENDERTARGETS: 5 */
layout(location = 0) out vec4 color;

void main() {
	vec3 skyLight = vec3(clamp(lmcoord.y-0.1, 0.0, 1.0));
    float skylightval = clamp(lmcoord.y-0.1, 0.0, 1.0);
	vec3 blockLight = pow(texture2D(lightmap, vec2(lmcoord.x, 1.0/32.0)).rgb, vec3(2.2));
    vec3 blockcolor = vec3(BLOCKCOLR, BLOCKCOLG, BLOCKCOLB);
    vec3 darkcolor = vec3(DARKCOLR, DARKCOLG, DARKCOLB);
    #if TONEMAP == 0
		blockcolor = blockcolor*0.6;
	#endif
    float blockLightLevel = dot(blockLight, vec3(0.299, 0.587, 0.114));
    blockcolor = mix(darkcolor, blockcolor, smoothstep(0.0, 0.8, blockLightLevel));


	vec3 ambientLight = (blockLight*2.0*(AMBIENT_INTENSITY)*blockcolor + 0.2*skyLight*SKYLIGHT_INTENSITY);



	vec3 sunColor = vec3(1.0);
    sunColor = SunColor(sunAngle, rainStrength);
      
    if (sunAngle > 0.0 && sunAngle < 0.01) {
    sunColor = sunColor*mix(0.0, 1.0, 100.0 * (sunAngle));
    }
    if (sunAngle-0.5 > 0.0 && sunAngle-0.5 < 0.01) {
    sunColor = sunColor*mix(0.0, 1.0, 100.0 * (sunAngle-0.5));
    }    if (0.5-sunAngle > 0.0 && 0.5-sunAngle < 0.01) {
    sunColor = sunColor*mix(0.0, 1.0, 100.0 * (0.5-sunAngle));
    }
    if (1.0-sunAngle > 0.0 && 1.0-sunAngle < 0.01) {
    sunColor = sunColor*mix(0.0, 1.0, 100.0 * (1.0-sunAngle));
    }



	vec3 directlight = SHADOW_INTENSITY*skylightval*skylightval*sunColor;
	color = texture(gtexture, texcoord) * glcolor;
	color.rgb = color.rgb * (ambientLight + 0.5 * MINIMUMLIGHT + 0.1*directlight);
	if (color.a < alphaTestRef) {
		discard;
	}
}