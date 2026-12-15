#include "/settings.glsl"
#include "/programs/include/SunColorCalc.glsl"

#ifdef CLOUDS_SHADOW
#include "/programs/include/cloud.glsl"
#endif

layout(location = 0) out vec4 voxyColor;
layout(location = 1) out vec4 voxyViewDepth;

vec3 voxyFaceNormal(uint face) {
    int f = int(face);
    return vec3(
        uint((f >> 1) == 2),
        uint((f >> 1) == 0),
        uint((f >> 1) == 1)
    ) * (float(f & 1) * 2.0 - 1.0);
}

vec3 voxyBrdf(vec3 lightDir, vec3 viewDir, float roughness, vec3 normal, vec3 albedo, vec3 reflectance, bool grass) {
    float alpha = pow(roughness, 2.0);
    vec3 halfVector = normalize(lightDir + viewDir);
    float nDotV = clamp(dot(normal, viewDir), 0.001, 1.0);
    float minNdotL = 0.001;
    if (grass) {
        minNdotL = 0.6;
    }
    float nDotL = clamp(dot(normal, lightDir) + 0.05, minNdotL, 1.0);
    float nDotH = clamp(dot(normal, halfVector), 0.001, 1.0);
    float vDotH = clamp(dot(viewDir, halfVector), 0.001, 1.0);
    vec3 fresnel = reflectance + (1.0 - reflectance) * pow(1.0 - vDotH, 5.0);
    float k = alpha / 2.0;
    float geometry = (nDotL / (nDotL * (1.0 - k) + k))
        * (nDotV / (nDotV * (1.0 - k) + k));
    float lowerTerm = pow(nDotH, 2.0) * (pow(alpha, 2.0) - 1.0) + 1.0;
    float distribution = pow(alpha, 2.0) / (3.14159 * pow(lowerTerm, 2.0));
    vec3 cookTorrance = fresnel * distribution * geometry / (4.0 * nDotL * nDotV);
    return (albedo + cookTorrance) * nDotL;
}

void voxy_emitFragment(VoxyFragmentParameters parameters) {
    vec3 albedo = pow((parameters.sampledColour * parameters.tinting).rgb, vec3(2.2));
    vec3 normal = normalize(voxyFaceNormal(parameters.face));
    vec3 shadowLightDirection = normalize(mat3(vxModelViewInv) * shadowLightPosition);

    vec2 ndc = gl_FragCoord.xy / vec2(viewWidth, viewHeight) * 2.0 - 1.0;
    vec4 viewPositionH = vxProjInv * vec4(ndc, gl_FragCoord.z * 2.0 - 1.0, 1.0);
    vec3 viewPosition = viewPositionH.xyz / viewPositionH.w;
    vec3 worldPosition = (vxModelViewInv * vec4(viewPosition, 1.0)).xyz + cameraPosition;
    vec3 viewDirection = normalize(cameraPosition - worldPosition);

    vec3 blockLight = pow(
        texture2D(lightmaptex, vec2(parameters.lightMap.x, 1.0 / 32.0)).rgb,
        vec3(2.2)
    );
    float skyLightValue = clamp(parameters.lightMap.y - 0.1, 0.0, 1.0);
    vec3 skyLight = vec3(skyLightValue);
    vec3 riseColor = vec3(AMBRISECOLR, AMBRISECOLG, AMBRISECOLB);
    vec3 dayColor = vec3(AMBDAYCOLR, AMBDAYCOLG, AMBDAYCOLB);
    vec3 nightColor = vec3(AMBNIGHTCOLR, AMBNIGHTCOLG, AMBNIGHTCOLB);

    if (sunAngle > 0.00 && sunAngle < 0.025) {
        skyLight *= riseColor;
    }
    if (sunAngle > 0.025 && sunAngle < 0.075) {
        skyLight *= mix(riseColor, dayColor, 1.0 / 0.05 * (sunAngle - 0.025));
    }
    if (sunAngle > 0.075 && sunAngle < 0.425) {
        skyLight *= dayColor;
    }
    if (sunAngle > 0.425 && sunAngle < 0.475) {
        skyLight *= mix(dayColor, riseColor, 1.0 / 0.05 * (sunAngle - 0.425));
    }
    if (sunAngle > 0.475 && sunAngle < 0.50) {
        skyLight *= riseColor;
    }
    if (sunAngle > 0.50 && sunAngle < 0.525) {
        skyLight *= mix(riseColor, nightColor, 1.0 / 0.025 * (sunAngle - 0.5));
    }
    if (sunAngle > 0.525 && sunAngle < 0.975) {
        skyLight *= nightColor;
    }
    if (sunAngle > 0.975 && sunAngle < 1.0) {
        skyLight *= mix(nightColor, riseColor, 1.0 / 0.025 * (sunAngle - 0.975));
    }

    skyLight *= 1.5;
    skyLight = mix(skyLight, vec3(0.3) * (skyLight.r + skyLight.g + skyLight.b + 0.2), rainStrength);

    vec3 sunColor = SunColor(sunAngle, rainStrength);
    if (sunAngle > 0.0 && sunAngle < 0.01) {
        sunColor *= 100.0 * sunAngle;
    }
    if (sunAngle - 0.5 > 0.0 && sunAngle - 0.5 < 0.01) {
        sunColor *= 100.0 * (sunAngle - 0.5);
    }
    if (0.5 - sunAngle > 0.0 && 0.5 - sunAngle < 0.01) {
        sunColor *= 100.0 * (0.5 - sunAngle);
    }
    if (1.0 - sunAngle > 0.0 && 1.0 - sunAngle < 0.01) {
        sunColor *= 100.0 * (1.0 - sunAngle);
    }
    vec4 specularData = texture2D(specular, parameters.uv);
    vec3 reflectance = vec3(specularData.g);
    float perceptualSmoothness = specularData.r;
    bool grass = parameters.customId == 10008u;
    vec3 brdf = voxyBrdf(
        shadowLightDirection,
        viewDirection,
        perceptualSmoothness,
        normal,
        albedo,
        reflectance,
        grass
    );
    vec3 blockColor = vec3(BLOCKCOLR, BLOCKCOLG, BLOCKCOLB);
    vec3 ambientLightDirection = vec3(0.0, 1.0, 0.0);
    vec3 ambientLight = (
        blockLight * 3.0 * AMBIENT_INTENSITY * blockColor
        + 0.2 * skyLight * SKYLIGHT_INTENSITY
    ) * clamp(dot(ambientLightDirection, normal), 0.6, 1.0);

    float shadowMultiplier = 1.0;
    #ifdef CLOUDS_SHADOW
    if (skyLightValue > 0.05) {
        floatvec3 cloud = traceClouds(
            worldPosition,
            shadowLightDirection,
            2000.0 * CLOUDS_DISTANCE,
            frameTimeCounter,
            0.3 / (0.05 * CLOUDS_WIDTH),
            CLOUDS_HEIGHT,
            CLOUDS_WIDTH,
            CLOUDS_SCALE,
            colortex8,
            2000.0 * CLOUDS_DISTANCE
        );
        shadowMultiplier *= 1.0 - cloud.scalar * CLOUDS_SHADOW_STRENGTH;
    }
    #endif

    vec3 outputColor = albedo * (ambientLight + 0.01)
        + SHADOW_INTENSITY * skyLightValue * sunColor * brdf * shadowMultiplier;
    if (parameters.customId == 10005u) {
        outputColor += vec3(2.0) * albedo * 1.8 + 5.5 * albedo.b;
    }
    voxyColor = vec4(pow(max(outputColor, vec3(0.0)), vec3(1.0 / 2.2)), 1.0);
    voxyViewDepth = vec4(-1.0 / gl_FragCoord.w, 0.0, 0.0, 1.0);
}
