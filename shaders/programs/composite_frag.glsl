#version 330 compatibility

#include "/settings.glsl"

varying vec2 texCoord;


uniform float frameTimeCounter;
uniform float sunAngle;
uniform float far;
uniform float viewWidth;
uniform float viewHeight;
uniform float aspectRatio;
uniform vec3 cameraPosition;
uniform vec3 fogColor;
uniform vec3 skyColor;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform sampler2D colortex9;
uniform sampler2D colortex15;
#ifdef VOXY
uniform sampler2D colortex16;
uniform sampler2D colortex17;
uniform sampler2D colortex18;
uniform sampler2D colortex19;
#endif
uniform sampler2D colortex0;
uniform sampler2D colortex6;
uniform sampler2D colortex5;
uniform sampler2D colortex7;
uniform sampler2D colortex8;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform sampler2D dhDepthTex0;
uniform mat4 dhProjectionInverse;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferModelView;
uniform float rainStrength;
uniform float playerMood;
uniform ivec2 eyeBrightnessSmooth;
uniform int isEyeInWater;
uniform int worldTime;
uniform vec3 shadowLightPosition;

float depth = texture2D(depthtex0, texCoord).r;
float depthT = texture2D(depthtex1, texCoord).r;
vec3 caveFogColor = vec3(0.2, 0.225, 0.25);
float caveFogFactor() {
	return 1.0 - smoothstep(32.0, 160.0, float(eyeBrightnessSmooth.y));
}
vec3 projectAndDivide(mat4 projectionMatrix, vec3 position){
	vec4 homPos = projectionMatrix * vec4(position, 1.0);
	return homPos.xyz / homPos.w;
}

vec3 viewSpacePosition = projectAndDivide(gbufferProjectionInverse, vec3(texCoord, depth)*2.0 -1.0);
vec3 viewSpacePositionT = projectAndDivide(gbufferProjectionInverse, vec3(texCoord, depthT)*2.0 -1.0);
vec3 viewRayDirection = normalize(projectAndDivide(gbufferProjectionInverse, vec3(texCoord, 0.0)*2.0 -1.0));
vec3 eyeCameraPosition = cameraPosition + gbufferModelViewInverse[3].xyz;
vec3 sunDirection = normalize(sunPosition);
vec3 moonDirection = normalize(moonPosition);
vec3 sunDirectionEyePlayerPos = (vec4(sunDirection, 1.0) * gbufferModelViewInverse).xyz;
vec3 moonDirectionEyePlayerPos = (vec4(moonDirection, 1.0) * gbufferModelViewInverse).xyz;
vec3 sunDirectionWorldPos = sunDirectionEyePlayerPos + cameraPosition;



float mixAmount = 1.;
#include "/programs/include/fogColorCalc.glsl"
#include "/programs/include/SkyColorCalc.glsl"
#include "/programs/include/SunColorCalc.glsl"
#include "/programs/include/cloud.glsl"
vec3 sunColor = SunColor(sunAngle, rainStrength);
vec3 upSky = calcSkyColor(gbufferModelView[1].xyz, skyColor + 0.1, sunAngle, 0.0);
float GetLuminance(vec3 color) {
	return dot(color, vec3(0.299, 0.587, 0.114));
}

vec3 tonemapMe3(vec3 color) {
	float exposure = 3.0 + 1.0/sqrt(mix(FOG_INTENSITY, RAIN_FOG_INTENSITY, rainStrength));
	// Apply tonemapping operator here
	color = pow((pow(color, vec3(exposure)))/(1.0+pow(color, vec3(exposure))), vec3(1.0/exposure));
	return color;
}

float sunAmount = max(dot(viewRayDirection, normalize(sunPosition)), 0.0);


vec3 myFogColor = vec3(0);

vec3 applyFog( in vec3  col,  // color of pixel
               in float t,    // distnace to point
               in vec3  ro,   // camera position
               in vec3  rd,   // camera to point vector
			   in vec3  lig,  // sun direction
			   in vec3 ligm,  // moon direction
			   in float a,    // constant
			   in float b,    // constant
			   in bool sky)   // if pixel is part of the sky
{

    float fogAmount = (a/b) * exp(-(ro.y+0.3)*b) * (1.0-exp(-t*(rd.y+0.3)*b))/(rd.y+0.3);
	float s = 10.0/(FOG_DECAY_END - FOG_DECAY_START);
	float h = (FOG_DECAY_START+FOG_DECAY_END)/2.0;
	float c3 = ro.y;		
	float p3 = ro.y + t*rd.y;
	//fogAmount = t*10*(-log(-pow(2.71828182846,-s*(p3-h))+1)/s - (-log(-pow(2.71828182846,-s*(c3-h))+1)/s))/(p3-c3);	
	float heightDelta = p3 - c3;
	float cameraExp = exp(clamp(-s * (c3 - h), -80.0, 80.0));
	float pointExp = exp(clamp(-s * (p3 - h), -80.0, 80.0));
	float fogProfile;
	if (abs(heightDelta) < 0.001) {
		fogProfile = cameraExp / (1.0 + cameraExp);
	} else {
		fogProfile = abs(
			(log(1.0 + pointExp) - log(1.0 + cameraExp)) /
			(s * heightDelta)
		);
	}
	fogAmount = t * 0.01 * mix(FOG_INTENSITY, RAIN_FOG_INTENSITY, rainStrength) * fogProfile * clamp(1.5 - caveFogFactor(), 0.0, 1.0);
	//if(sky) 
	
	
	vec3 riseColorMore = vec3(RISCOLR, RISCOLG, RISCOLB);

	vec3 fogTint = fogColorCalc(sunAngle, rainStrength);
	vec3 SunRiseColor = fogTint;
	if (sunAngle > 0.00 && sunAngle < 0.025) {
		SunRiseColor = riseColorMore;
	}
	if (sunAngle > 0.025 && sunAngle < 0.075) {
		SunRiseColor = mix(riseColorMore, fogTint, 1./0.05 * (sunAngle - 0.025));
	} 
	if (sunAngle > 0.425 && sunAngle < 0.475) {
		SunRiseColor = mix(fogTint, riseColorMore, 1./0.05 * (sunAngle-0.425));
	}
	if (sunAngle > 0.475 && sunAngle < 0.50) {
		SunRiseColor = riseColorMore;
	}
	if (sunAngle > 0.50 && sunAngle < 0.55) {
		SunRiseColor = mix(riseColorMore, fogTint, 1./0.05 * (sunAngle-0.5));
	}
	if ((sunAngle > 0.95 && sunAngle < 1.0) ) {
		SunRiseColor = mix(fogTint, riseColorMore, 1./0.05 * (sunAngle-0.95));
	}
	float upDot = dot(viewRayDirection, normalize(gbufferModelView[1].xyz));
	fogTint = mix(fogTint,SunRiseColor, max(clamp(pow((sunAmount+0.6)*1.0,1.5)/3.6, 0.0, 1.0) - clamp(abs(0.1*upDot)+upDot/5., 0.0, 1.0),0.0)*(1.-rainStrength));

	fogTint = mix(fogTint, caveFogColor, caveFogFactor());
	if (isEyeInWater == 1) {
		fogAmount = t * 0.02;
		fogTint = mix(fogColor, vec3(0.0, 0.3, 0.5), 0.5);
		col.r /= 2.5;
		col.g /= 1.5;
		return mix( col, fogTint, clamp(fogAmount, 0.0, 0.9));
	}
	if (isEyeInWater == 0) {
		if(sky) {
			return col;
		} else {
			return mix( col, fogTint, clamp(tonemapMe3(vec3(fogAmount*0.85)).r, 0.0, 1.0) );
	}
		}
		
    if (isEyeInWater == 2) {
		fogAmount = pow(1.1, t)/1.2;
		fogTint = vec3(0.7, 0.4, 0.1);
		col.b /= 2.5;
		return mix( col, fogTint, clamp(fogAmount, 0.0, 1.0));
	}
	if (isEyeInWater == 3) {
		fogAmount = pow(1.1, t)/1.5;
		fogTint = vec3(0.4, 0.45, 0.5) + 0.2;
		col.b /= 2.5;
		return mix( col, fogTint, clamp(fogAmount, 0.0, 1.0));
	}
}

bool calctransparency = true;

#ifdef SHADER_CLOUDS
bool cloud = true;
#else 
bool cloud = false;
#endif
#ifdef CLOUDS_LIGHT
bool cloudLightTrace = true;
#else
bool cloudLightTrace = false;
#endif


void main() {
	vec3 color = texture2DLod(colortex0, texCoord, 0.0).rgb + texture2DLod(colortex15, texCoord, 0.0).rgb;
	vec4 colorCloud = texture2DLod(colortex6, texCoord, 0.0);
	vec3 colorParticles = texture2DLod(colortex5, texCoord, 0.0).rgb;
	float Particlestransparency = texture2DLod(colortex5, texCoord, 0.0).a;
	vec4 transparencyFull = texture2D(colortex7, texCoord, 0.0);
	float transparency = transparencyFull.a;
	if(transparency < 0.01) {
		transparencyFull = vec4(1.0);
	}
	float upDot = dot(normalize(viewSpacePosition), normalize(gbufferModelView[1].xyz));
	vec3 sunRiseRayCol = vec3(1.5, 0.10, 0.05)*2.0;
	vec3 sunDayRayCol = vec3(1.0, 0.60, 0.45)*2.0;
	vec3 sunRayCol = mix(sunRiseRayCol, sunDayRayCol, pow(clamp(upDot, 0.0, 1.0), 0.5));
	vec3 moonRayCol = vec3(0.55, 0.68, 1.0)*0.5;
	vec3 sunRainCol = vec3(0.62, 0.67, 0.75)*0.5;
	vec3 moonRainCol = vec3(0.50, 0.56, 0.68)*0.25;
	float sunRayWeight = pow(max(dot(normalize(viewSpacePosition), normalize(sunPosition)), 0.0), 40.0);
	float moonRayWeight = pow(max(dot(normalize(viewSpacePosition), normalize(moonPosition)), 0.0), 40.0);
	vec3 rayColor = mix(sunRayCol, sunRainCol, rainStrength) * sunRayWeight
		+ mix(moonRayCol, moonRainCol, rainStrength) * moonRayWeight;
	vec3 mul = vec3(0.0);

	#ifdef DISTANT_HORIZONS
	float dhDepth = texture(dhDepthTex0, texCoord).r;
	vec3 dhNDCPos = vec3(texCoord.xy, dhDepth) * 2.0 - 1.0;
	vec3 dhviewPos = projectAndDivide(dhProjectionInverse, dhNDCPos);
	if (length(dhviewPos) < length(viewSpacePosition) && colorCloud.a > 0.01) {
		colorCloud =vec4(0.0);
		calctransparency = false;
		mul = vec3(0.0);
	}
	#endif

	bool skyPixel = depth >= 1.0 - 1e-6;
	bool ifsky = skyPixel;
	vec3 viewPos = viewSpacePosition;
	float myDistance = length(viewPos);
	vec3 eyePlayerPos = (gbufferModelViewInverse*vec4(viewPos, 1.0)).xyz;
	vec3 worldPos = eyePlayerPos + eyeCameraPosition; 
	vec3 cameraToPoint = worldPos - cameraPosition;
	cameraToPoint = normalize(cameraToPoint);


	myFogColor = fogColorCalc(sunAngle, rainStrength);

  if(skyPixel || !calctransparency) {
    #ifdef DISTANT_HORIZONS
	if (dhDepth >= 1.0 - 1e-6) {
		ifsky = true;
		mul = vec3(0.0);
		if (depthT >= 1.0 - 1e-6) {
			mul = rayColor;
		}
		myFogColor = fogColorCalc(sunAngle, rainStrength);
		myFogColor = calcSkyColor(viewRayDirection, myFogColor, sunAngle, 0.0);
		float sunAmount = dot(viewRayDirection, normalize(sunPosition));
	} else {
		ifsky = false;
		viewPos = dhviewPos;
		myDistance = length(dhviewPos);
		vec3 dhEyePlayerPos = mat3(gbufferModelViewInverse) * dhviewPos;
		vec3 dhWorldPos = dhEyePlayerPos + eyeCameraPosition;
		cameraToPoint = normalize(dhWorldPos - cameraPosition);
	}
	#endif

	color.rgb = applyFog(color.rgb, myDistance, cameraPosition, cameraToPoint, sunDirectionEyePlayerPos, moonDirectionEyePlayerPos, mix(6.*FOG_INTENSITY/1000., 6.*RAIN_FOG_INTENSITY/1000., rainStrength), 0.01, ifsky);
	
	
	
	}  else if(calctransparency) {
	//float dhDepth = texture(dhDepthTex0, texCoord).r;
	bool ifsky = false;
	
	color.rgb = applyFog(color.rgb, myDistance, cameraPosition, cameraToPoint, sunDirectionEyePlayerPos, moonDirectionEyePlayerPos, mix(6.*FOG_INTENSITY/1000., 6.*RAIN_FOG_INTENSITY/1000., rainStrength), 0.01, ifsky);
	
	if (depth < depthT) {	
		if(depthT < 1.0 - 1e-6) {
			ifsky = false;
			vec3 viewPosT = viewSpacePositionT;
			float myDistanceT = length(viewPosT) - myDistance;
			vec3 eyePlayerPosT = (gbufferModelViewInverse*vec4(viewPosT, 1.0)).xyz;
			vec3 worldPosT = eyePlayerPosT + eyeCameraPosition; 
			vec3 cameraToPointT = worldPosT - worldPos;
			cameraToPointT = normalize(cameraToPointT);
			color.rgb = mix(applyFog(color.rgb, myDistanceT, worldPos, cameraToPointT, sunDirectionEyePlayerPos, moonDirectionEyePlayerPos, mix((6.*FOG_INTENSITY/1000.), (6.*RAIN_FOG_INTENSITY/1000.), rainStrength), 0.01, ifsky), color.rgb, transparency);
		} else {
			#ifdef DISTANT_HORIZONS
				float dhDepth = texture(dhDepthTex0, texCoord).r;
				if (dhDepth >= 1.0 - 1e-6) {
					ifsky = false;
					vec3 NDCPosT  = vec3(texCoord.xy, depthT) * 2.0 - 1.0;
	  				vec3 viewPosT = projectAndDivide(dhProjectionInverse, NDCPosT);
					vec3 eyePlayerPosT = (gbufferModelViewInverse*vec4(viewPosT, 1.0)).xyz;
					vec3 worldPosT = eyePlayerPosT + eyeCameraPosition; 
					vec3 cameraToPointT = worldPosT - worldPos;
					float myDistanceT = length(viewPosT) - length(viewPos);
					cameraToPointT = normalize(cameraToPointT);
					mul = vec3(0.0);
					color.rgb = mix(applyFog(color.rgb, myDistanceT, worldPos, cameraToPointT, sunDirectionEyePlayerPos, moonDirectionEyePlayerPos, mix((6.*FOG_INTENSITY/1000.), (6.*RAIN_FOG_INTENSITY/1000.), rainStrength), 0.01, ifsky), color.rgb, transparency);				}
				else{
					ifsky = false;
					vec3 dhNDCPos = vec3(texCoord.xy, dhDepth) * 2.0 - 1.0;
					vec3 dhviewPos = projectAndDivide(dhProjectionInverse, dhNDCPos);
					float myDistanceD = length(dhviewPos) - length(viewPos);
					vec3 dheyePlayerPos = (gbufferModelViewInverse*vec4(dhviewPos, 1.0)).xyz;
					vec3 dhworldPos = dheyePlayerPos + eyeCameraPosition; 
					vec3 cameraToPoint = dhworldPos - worldPos;
					cameraToPoint = normalize(cameraToPoint);
					mul = vec3(0.0);
					color.rgb = mix(applyFog(color.rgb, myDistanceD, dhworldPos, cameraToPoint, sunDirectionEyePlayerPos, moonDirectionEyePlayerPos, mix((6.*FOG_INTENSITY/1000.), (6.*RAIN_FOG_INTENSITY/1000.), rainStrength), 0.01, ifsky), color.rgb, transparency);
				}
			#endif
		}
	}
	
}
  
    
#ifndef DISTANT_HORIZONS
	if (skyPixel) {
		myFogColor = fogColorCalc(sunAngle, rainStrength);
		myFogColor = calcSkyColor(viewRayDirection, myFogColor, sunAngle, 0.0);
		float sunAmount = dot(viewRayDirection, normalize(sunPosition));
		mul = vec3(0.0);
		if (depthT >= 1.0 - 1e-6) {
			mul = rayColor;
		}
	
	
	}
#ifndef VOXY
#ifdef CHUNK_FADE
if(!skyPixel && (colorCloud.r + colorCloud.g + colorCloud.b) == 0.0) {
	
	vec3 viewPos = viewSpacePosition;
	float myDistance = length(viewPos);
	vec3 eyePlayerPos = (gbufferModelViewInverse*vec4(viewPos, 1.0)).xyz;
	vec3 worldPos = eyePlayerPos + eyeCameraPosition; 
	vec3 cameraToPoint = worldPos - cameraPosition;
	cameraToPoint = normalize(cameraToPoint);


vec3 riseColorMore = vec3(RISCOLR, RISCOLG, RISCOLB);



float fogFactor = clamp(exp(-1.5 * (2.0 - (myDistance / far)*2.)), 0.0, 1.0);

myFogColor = fogColorCalc(sunAngle, rainStrength);

myFogColor = calcSkyColor(viewPos, myFogColor, sunAngle, 0.0);
myFogColor = mix(myFogColor, caveFogColor, caveFogFactor());
if (isEyeInWater == 0) {
color.rgb = mix(color.rgb, myFogColor, fogFactor);
if (depth < depthT-0.01) {
vec3 viewPosT = viewSpacePositionT;
vec3 eyePlayerPosT = (gbufferModelViewInverse*vec4(viewPosT, 1.0)).xyz;
vec3 worldPosT = eyePlayerPosT + eyeCameraPosition; 
vec3 cameraToPointT = worldPosT - worldPos;
float myDistanceT = length(viewPosT) - length(viewPos);
cameraToPointT = normalize(cameraToPointT);
float fogFactorT = clamp(exp(-1.5 * (2.0 - (myDistance / far)*2.)), 0.0, 1.0);

color.rgb = mix(color.rgb, mix(color.rgb, fogColor, fogFactorT), transparency);

}
}
if (isEyeInWater == 1) {
color.rgb = mix(color.rgb, mix(fogColor, mix(fogColor, vec3(0.0, 0.3, 0.5), 0.5), 0.9), fogFactor);
}

}
    #endif
	#endif
	#endif
#ifdef VOXY
vec4 voxyOpaqueColor = texture2D(colortex16, texCoord);
vec4 voxyViewDepth = texture2D(colortex18, texCoord);
float viewRayZ = abs(viewRayDirection.z);
float voxyDistance = abs(voxyViewDepth.r) / max(viewRayZ, 1e-6);
vec4 voxyTranslucentColor = texture2D(colortex17, texCoord);
vec4 voxyTranslucentDepth = texture2D(colortex19, texCoord);
float voxyTranslucentDistance = far;
if (voxyViewDepth.a > 0.0) {
	voxyTranslucentDistance = voxyDistance;
}
if (voxyTranslucentDepth.a > 0.0) {
	voxyTranslucentDistance = abs(voxyTranslucentDepth.r) / max(viewRayZ, 1e-6);
}
bool vanillaOpaqueInFront = depth < 1.0 && length(viewSpacePosition) < voxyDistance;
bool vanillaTranslucentInFront = transparency > 0.01;
float vanillaCompositeAlpha = clamp(transparency, 0.0, 1.0);
vanillaOpaqueInFront = vanillaOpaqueInFront && !vanillaTranslucentInFront;
float voxyOpaqueVisibility = 0.0;
if (voxyViewDepth.a > 0.0 && !vanillaOpaqueInFront) {
	voxyOpaqueVisibility = 1.0;
}
vec3 voxyViewPos = viewRayDirection * voxyDistance;
vec3 voxyEyePos = (gbufferModelViewInverse * vec4(voxyViewPos, 1.0)).xyz;
vec3 voxyWorldPos = voxyEyePos + eyeCameraPosition;

	vec3 voxyTranslucentViewPos = viewRayDirection * voxyTranslucentDistance;
	vec3 voxyOpaqueLayer = voxyOpaqueColor.rgb;
	if (voxyTranslucentColor.a <= 0.0) {
		voxyOpaqueLayer = applyFog(
			voxyOpaqueColor.rgb,
			voxyDistance,
			cameraPosition,
			normalize(voxyWorldPos - cameraPosition),
			sunDirectionEyePlayerPos,
			moonDirectionEyePlayerPos,
			mix(6.0 * FOG_INTENSITY / 1000.0,
				6.0 * RAIN_FOG_INTENSITY / 1000.0, rainStrength),
			0.01,
			false
		);
	}
	vec3 vanillaTransparentPremultiplied = transparencyFull.rgb;
	if (vanillaTranslucentInFront) {
		vec3 transparentViewPos = viewSpacePosition;
		if (depthT < 1.0) {
			transparentViewPos = viewSpacePositionT;
		}
		float transparentDistance = length(transparentViewPos);
		vec3 transparentEyePos = (gbufferModelViewInverse * vec4(transparentViewPos, 1.0)).xyz;
		vec3 transparentWorldPos = transparentEyePos + eyeCameraPosition;
		vec3 transparentColor = transparencyFull.rgb / max(vanillaCompositeAlpha, 0.01);
		transparentColor = applyFog(
			transparentColor,
			transparentDistance,
			cameraPosition,
			normalize(transparentWorldPos - cameraPosition),
			sunDirectionEyePlayerPos,
			moonDirectionEyePlayerPos,
			mix(6.0 * FOG_INTENSITY / 1000.0,
				6.0 * RAIN_FOG_INTENSITY / 1000.0, rainStrength),
			0.01,
			false
		);
		vanillaTransparentPremultiplied = transparentColor * vanillaCompositeAlpha;
	}
	if (vanillaTranslucentInFront) {
		voxyOpaqueLayer = vanillaTransparentPremultiplied
			+ voxyOpaqueLayer * (1.0 - vanillaCompositeAlpha);
	}
	color = mix(color, voxyOpaqueLayer, voxyOpaqueColor.a * voxyOpaqueVisibility);
	bool vanillaOpaqueInFrontOfVoxyTranslucent = depth < 1.0
		&& length(viewSpacePosition) < voxyTranslucentDistance
		&& !vanillaTranslucentInFront;
	float voxyTranslucentVisibility = 0.0;
	if (voxyTranslucentDepth.a > 0.0 && !vanillaOpaqueInFrontOfVoxyTranslucent) {
		voxyTranslucentVisibility = 1.0;
	}
	float voxyTranslucentAlpha = voxyTranslucentColor.a * voxyTranslucentVisibility;
	vec3 voxyTranslucentEyePos = (gbufferModelViewInverse * vec4(voxyTranslucentViewPos, 1.0)).xyz;
	vec3 voxyTranslucentWorldPos = voxyTranslucentEyePos + eyeCameraPosition;
	float voxyTranslucentFogDistance = length(voxyTranslucentWorldPos - cameraPosition);
	vec3 voxyTranslucentStraightColor = voxyTranslucentColor.rgb
		/ max(voxyTranslucentColor.a, 1e-6);
	vec3 TransparentVoxyFog = applyFog(
		voxyTranslucentStraightColor,
		voxyTranslucentFogDistance,
		cameraPosition,
		normalize(voxyTranslucentWorldPos - cameraPosition),
		sunDirectionEyePlayerPos,
		moonDirectionEyePlayerPos,
		mix(6.0 * FOG_INTENSITY / 1000.0,
			6.0 * RAIN_FOG_INTENSITY / 1000.0, rainStrength),
		0.01,
		false
	);
	vec3 voxyTranslucentLayer = TransparentVoxyFog;
	if (vanillaTranslucentInFront) {
		voxyTranslucentLayer = vanillaTransparentPremultiplied
			+ TransparentVoxyFog * (1.0 - vanillaCompositeAlpha);
	}
	color = mix(color, voxyTranslucentLayer, voxyTranslucentAlpha);
#endif
	vec3 viewPosnt = viewSpacePosition;
	vec3 viewPos2 = viewSpacePositionT;

	
	float center = CLOUDS_HEIGHT;
	float thick = CLOUDS_WIDTH;
	float scale = CLOUDS_SCALE;	
	if (cloud) {
		vec3 lightDirectionWorld = normalize((gbufferModelViewInverse * vec4(shadowLightPosition, 0.0)).xyz);
		vec3 cloudRayEndWorld = worldPos;
		float cloudMaxDist = length(cloudRayEndWorld - cameraPosition);
		bool hasSceneDepth = depthT < 1.0;
		float TransparencyDepth = length(viewPosnt);
		#ifdef DISTANT_HORIZONS
		float cloudDhDepth = texture(dhDepthTex0, texCoord).r;
		if (cloudDhDepth < 1.0) {
			vec3 cloudDhNdc = vec3(texCoord.xy, cloudDhDepth) * 2.0 - 1.0;
			vec3 cloudDhViewPos = projectAndDivide(dhProjectionInverse, cloudDhNdc);
			vec3 cloudDhEyePos = (gbufferModelViewInverse * vec4(cloudDhViewPos, 1.0)).xyz;
			vec3 cloudDhWorldPos = cloudDhEyePos + eyeCameraPosition;
			float cloudDhDistance = length(cloudDhWorldPos - cameraPosition);
			if (!hasSceneDepth || cloudDhDistance < cloudMaxDist) {
				cloudRayEndWorld = cloudDhWorldPos;
				cloudMaxDist = cloudDhDistance;
			}
			hasSceneDepth = true;
		}
		#endif
		#ifdef VOXY
		if (voxyViewDepth.a > 0.0) {
			vec3 voxyViewPos = viewRayDirection * voxyDistance;
			vec3 voxyEyePlayerPos = (gbufferModelViewInverse * vec4(voxyViewPos, 1.0)).xyz;
			vec3 voxyWorldPos = voxyEyePlayerPos + eyeCameraPosition;
			float voxyCloudDistance = length(voxyWorldPos - cameraPosition);
			if (!hasSceneDepth || voxyCloudDistance < cloudMaxDist) {
				cloudRayEndWorld = voxyWorldPos;
				cloudMaxDist = voxyCloudDistance;
			}
			hasSceneDepth = true;
		
		}
		#endif
		if (!hasSceneDepth) {
			cloudMaxDist = max(cloudMaxDist, far + 1000000.0);
		}
		cloudMaxDist = min(cloudMaxDist, 2.0*CLOUDS_DISTANCE);
		vec3 cloudRayDirection = normalize(cloudRayEndWorld - cameraPosition);
		floatvec3 dirtrace = traceClouds(cameraPosition, cloudRayDirection, cloudMaxDist, frameTimeCounter , 0.3/(0.05*thick), center, thick, scale, colortex8, cloudMaxDist);
		floatvec3 ligtrace;
		float bottomboost = (-dirtrace.vector3.y + center + thick/2.0)/thick;
		if (dirtrace.scalar > 1E-13 && cloudLightTrace) {
			ligtrace = traceClouds(dirtrace.vector3, lightDirectionWorld, 10000000000.0, frameTimeCounter , 0.025/(0.05*thick), center, thick, scale, colortex8, 10000000000.0);
		} else {
			ligtrace = floatvec3(float(bottomboost*0.4), vec3(0.0));
		}
		float fadeEnd = CLOUDS_DISTANCE;   // fully faded by this distance
		float fadeStart = 0.3 * fadeEnd;

		float cloudDistance = length(dirtrace.vector3 - cameraPosition);
		float distanceFade = 1.0 - smoothstep(fadeStart, fadeEnd, cloudDistance);
		float cloudOpacity = dirtrace.scalar;
		float edge = 4.0 * cloudOpacity*(1.0 - cloudOpacity);
		float mid = 0.2*cloudOpacity/(cloudOpacity*0.3 + 1.);
		float cloudShadow = clamp(pow(ligtrace.scalar +  mid/2.0, 0.5), 0.0, 1.0);
		vec3 viewDir = normalize(worldPos - cameraPosition);
		vec4 transparencyEdit = vec4(transparencyFull.rgb, transparency);
		if (TransparencyDepth > cloudDistance) {
			transparencyEdit = vec4(1.0, 1.0, 1.0, 0.0);
		}

		float sunDot = pow(max(dot(viewDir, lightDirectionWorld), 0.0), 2.0);
		vec3 edgeBoost = edge * sunDot * 1.2 * sunColor;
		cloudShadow = smoothstep(0.01, 0.9, max(cloudShadow/(1.0+.6*pow(sunDot, 8.0)) - (edgeBoost.r + edgeBoost.g + edgeBoost.b)/2.0, 0.0));
		
		vec3 cloudColor = mix(vec3(increaseSaturation(sunColor, 1.2)*1.0 + pow(sunDot, 4.0)*increaseSaturation(sunColor, 1.2)*1.0 + 0.025) + vec3(increaseSaturation(upSky, 0.3) + vec3(0.05, 0.05, 0.1)), vec3(increaseSaturation(upSky, 0.3) + vec3(0.05, 0.05, 0.1)), cloudShadow);
		color = mix(color, (cloudColor + 0.05 - bottomboost*0.05)*(1.0 - 0.5*rainStrength)*mix(transparencyEdit.rgb, vec3(1.0), transparencyEdit.a), clamp((cloudOpacity)*distanceFade - transparencyEdit.a, 0.0, 1.0));
		mul = mul* (1.0 - cloudOpacity*distanceFade);
	}
	


	color = mix(color, colorCloud.rgb, colorCloud.a);
	color = mix(color, texture2D(colortex9, texCoord).rgb, texture2D(colortex9, texCoord).a);
	color = mix(color, colorParticles.rgb, Particlestransparency);
	vec3 baseColor = color;
	float brightness = GetLuminance(baseColor);
	float bloomThreshold = 0.5;
	#if TONEMAP == 0
		bloomThreshold = 0.6;
	#endif
	float bloom = max(brightness - bloomThreshold, 0.0);
	color = baseColor * pow(clamp(bloom, 0.0, 1.0), 5.0) * BLOOM_STRENGTH/2.;
	
	mul = mul*clamp(upDot*3.0 + 0.3, 0.0, 1.0);
	#ifdef VOXY
	mul *= 1.0 - voxyOpaqueColor.a * voxyOpaqueVisibility;
	#endif

		/*DRAWBUFFERS:014 */
		gl_FragData[0] = vec4(baseColor, 1.0);

		//gl_FragData[0] = vec4(texture2D(colortex15, texCoord).rgb,1.0);
		gl_FragData[1] = vec4(color, 1.0);
		gl_FragData[2] = vec4(mul, 1.0);

}
