#version 330 compatibility

#include "/settings.glsl"

uniform sampler2D texture;
uniform float sunAngle;
uniform float rainStrength;

varying vec2 texcoord;
varying vec4 glcolor;

void main() {
	float night = smoothstep(0.48, 0.55, sunAngle)
		* (1.0 - smoothstep(0.95, 1.0, sunAngle));
	vec3 dayTint = vec3(SKYDAYCOLR, SKYDAYCOLG, SKYDAYCOLB);
	vec3 nightTint = vec3(SKYNIGHTCOLR, SKYNIGHTCOLG, SKYNIGHTCOLB) * 0.5;
	vec3 cloudTint = mix(dayTint, nightTint, night);
	cloudTint = mix(cloudTint, vec3(0.55), rainStrength * 0.5);
	vec4 color = texture2D(texture, texcoord) * glcolor;
	/* DRAWBUFFERS:06 */
	gl_FragData[1] = color;
}