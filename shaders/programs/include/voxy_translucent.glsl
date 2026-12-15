#include "/settings.glsl"
#include "/programs/include/wave.glsl"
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

mat3 voxyWaterTbn(vec3 normal) {
    vec3 tangentA = cross(normal, vec3(0.0, 0.0, 1.0));
    vec3 tangentB = cross(normal, vec3(0.0, 1.0, 0.0));
    vec3 tangent = tangentA;
    if (dot(tangentA, tangentA) < dot(tangentB, tangentB)) {
        tangent = tangentB;
    }
    tangent = normalize(tangent);
    vec3 bitangent = normalize(cross(normal, tangent));
    return mat3(tangent, bitangent, normal);
}

vec3 voxyWaterNormal(vec3 worldPosition, vec3 faceNormal, vec2 uv) {
    vec3 normal = normalize(faceNormal);
    vec3 tangent = dFdx(worldPosition);
    vec3 bitangent = dFdy(worldPosition);
    if (length(tangent) > 0.00001 && length(bitangent) > 0.00001) {
        vec3 displacedPosition = wave(worldPosition, worldTime);
        vec3 displacedTangent = wave(worldPosition + normalize(tangent) * 0.5, worldTime)
            - displacedPosition;
        vec3 displacedBitangent = wave(worldPosition + normalize(bitangent) * 0.5, worldTime)
            - displacedPosition;
        vec3 waveNormal = normalize(cross(displacedTangent, displacedBitangent));
        if (dot(waveNormal, normal) < 0.0) {
            waveNormal = -waveNormal;
        }
        normal = waveNormal;
    }

    vec2 normalXY = texture2D(normals, uv).xy * 2.0 - 1.0;
    vec3 tangentNormal = vec3(
        normalXY,
        sqrt(max(1.0 - dot(normalXY, normalXY), 0.0))
    );
    return normalize(voxyWaterTbn(normal) * tangentNormal);
}

vec3 voxyWaterBrdf(vec3 lightDir, vec3 viewDir, float roughness, vec3 normal, vec3 albedo, vec3 reflectance) {
    float alpha = pow(roughness, 2.0);
    vec3 halfVector = normalize(lightDir + viewDir);
    float nDotV = clamp(dot(normal, viewDir), 0.001, 1.0);
    float nDotL = clamp(dot(normal, lightDir) + 0.05, 0.001, 1.0);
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
    vec4 sampledColour = parameters.sampledColour;
    vec3 albedo = pow((sampledColour * parameters.tinting).rgb, vec3(2.2));
    float transparency = sampledColour.a * parameters.tinting.a;
    bool vanillaWater = parameters.customId == 10006u;
    if (transparency < 0.1) {
        discard;
    }

#if WATER_STYLE == 1
    if (vanillaWater) {
        if (sampledColour.r > 0.80) {
            float colourSum = albedo.r + albedo.g + albedo.b;
            albedo = vec3(colourSum / 3.0, colourSum / 2.0, colourSum) / 2.5;
        }
#ifndef WATER_TEXTURE
        albedo = parameters.tinting.rgb * vec3(0.07, 0.2, 0.4);
#endif
        transparency = clamp(
            transparency * (albedo.r + albedo.g + albedo.b) * WATER_TRANSLUCENCY_MULTIPLIER,
            0.2,
            2.0
        );
#ifdef WATER_TEXTURE
        albedo += max(0.0, albedo.r - 0.02) * 5.0 * vec3(0.3, 0.6, 0.9);
        transparency += max(0.0, albedo.r - 0.05) * 0.4;
#endif
    }
#endif

    vec3 outputColor = sampledColour.rgb * parameters.tinting.rgb;
    if (vanillaWater) {
        vec2 ndc = gl_FragCoord.xy / vec2(viewWidth, viewHeight) * 2.0 - 1.0;
        vec4 viewPositionH = vxProjInv * vec4(ndc, gl_FragCoord.z * 2.0 - 1.0, 1.0);
        vec3 viewPosition = viewPositionH.xyz / viewPositionH.w;
        vec3 worldPosition = (vxModelViewInv * vec4(viewPosition, 1.0)).xyz + cameraPosition;
        vec3 faceNormal = normalize(voxyFaceNormal(parameters.face));
        vec3 normal = voxyWaterNormal(
            worldPosition,
            faceNormal,
            parameters.uv
        );
        vec3 lightDirection = normalize(mat3(vxModelViewInv) * shadowLightPosition);
        vec3 viewDirection = normalize(cameraPosition - worldPosition);
        float skyLightValue = clamp(parameters.lightMap.y - 0.06666666666, 0.0, 1.0);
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
        float skyLightVal = skyLightValue / 0.9;
        float skyLightDirect = clamp((skyLightVal - 0.5) * 2.0, 0.0, 1.0);
        float skyBlend = clamp(1.0 - ((skyLightVal - skyLightDirect) / max(skyLightVal, 0.001)), 0.0, 1.0);
        float skyAverage = (skyLight.r + skyLight.g + skyLight.b) / 3.0;
        skyLight = mix(vec3(skyAverage), skyLight, skyBlend);
        skyLight *= 1.5;
        skyLight = mix(
            skyLight,
            vec3(0.3) * (skyLight.r + skyLight.g + skyLight.b + 0.2),
            rainStrength
        );

        vec3 blockLight = pow(
            texture2D(lightmaptex, vec2(parameters.lightMap.x, 1.0 / 32.0)).rgb,
            vec3(4.2 / BLOCKLIGHTSPREAD)
        );
        vec3 blockColor = vec3(BLOCKCOLR, BLOCKCOLG, BLOCKCOLB);
#if TONEMAP == 0
        blockColor *= 0.6;
#endif
        vec3 ambientLight = (
            blockLight * 3.0 * AMBIENT_INTENSITY * blockColor
            + 0.2 * skyLight * SKYLIGHT_INTENSITY
        ) * clamp(dot(vec3(0.0, 1.0, 0.0), normal), 0.8, 1.0);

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

        float shadowMultiplier = 1.0;
#ifdef CLOUDS_SHADOW
        if (skyLightValue > 0.05) {
            floatvec3 cloud = traceClouds(
                worldPosition,
                lightDirection,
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
        float metallic = 0.0;
        vec3 waterAlbedo = albedo;
        vec4 specularData = texture2D(specular, parameters.uv);
        vec3 reflectance = vec3(specularData.g);
        if (specularData.g * 255.0 > 299.0) {
            metallic = 1.0;
            reflectance = albedo;
        }
        float roughness = pow(1.0 - specularData.r, 2.0);
#if WATER_STYLE == 1
        reflectance = vec3(WATER_SHININESS * 0.25);
        float averageAlbedo = (albedo.r + albedo.g + albedo.b) / 3.0;
        roughness = 0.05 * WATER_ROUGHNESS
            * (0.1 + 5.0 * pow(averageAlbedo + 0.8, 2.0));
        waterAlbedo *= vec3(0.9, 1.3, 1.0);
#endif

        vec3 waterBrdf = voxyWaterBrdf(
            lightDirection,
            viewDirection,
            roughness,
            normal,
            waterAlbedo,
            reflectance
        );

#if WATER_STYLE == 1
        if (vanillaWater) {
            float averageBrdf = (waterBrdf.r + waterBrdf.g + waterBrdf.b) / 3.0;
            if (averageBrdf * shadowMultiplier > 0.9 && transparency > 0.1) {
                sunColor *= 50.4 * (1.1 - rainStrength);
                sunColor = clamp(sunColor, vec3(0.0), vec3(100.9));
                transparency = mix(transparency + 0.2, 1.5, 1.0 - rainStrength);
                transparency = max(transparency, 1.0);
                waterBrdf = clamp(
                    waterBrdf,
                    vec3(0.0),
                    vec3(4.0 - rainStrength * 1.8)
                );
            }
        }
#endif

        float directSkyLightValue = skyLightVal;

        outputColor = waterAlbedo * ambientLight
            + SHADOW_INTENSITY * directSkyLightValue * shadowMultiplier * sunColor * waterBrdf;
        outputColor += waterAlbedo * (0.005 * MINIMUMLIGHT);
#if WATER_STYLE == 1
        outputColor = clamp(outputColor, vec3(0.0), vec3(1.9));
#endif
        outputColor = pow(max(outputColor, vec3(0.0)), vec3(1.0 / 2.2));
    }

    float translucentAlpha = min(sqrt(max(transparency, 0.0)), 0.9);
    voxyColor = vec4(outputColor, translucentAlpha);
    voxyViewDepth = vec4(-1.0 / gl_FragCoord.w, 0.0, 0.0, 1.0);
}
