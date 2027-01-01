shader_type canvas_item;
#include "res://presentation/title/shaders/title_noise.gdshaderinc"

// Position the paper in the same 16:9 box as the lettering. The rest is open sky.
uniform float width_ratio = 1.0;
uniform float opening = 0.0;
uniform float age = 0.0;
uniform float margin = 0.30;
uniform bool night = false;

void fragment() {
	vec2 p = UV * vec2(width_ratio, 1.0);
	if (p.x > 0.94) {
		discard;
	}
	vec2 px = p * vec2(1280.0, 720.0);
	float broad = fbm(p * vec2(5.3, 4.1) + vec2(-0.07, 0.05) * age + 4.0, 4);
	float cloud = fbm(p * vec2(13.0, 8.0) + vec2(1.4 * broad + 0.035 * age, -0.025 * age), 4);
	float mottled = fbm(p * vec2(34.0, 17.0) + 2.0 * cloud, 3);
	float bristle = fbm(px * vec2(0.025, 0.21) + 4.0 * mottled, 3);
	float warp = (broad - 0.5) * 0.28 + (cloud - 0.5) * 0.22 + (mottled - 0.5) * 0.061 + (bristle - 0.5) * 0.03;
	// Let the pine and the trail meet the paper, keeping long captions backed.
	float path = 0.278 + 0.148 * (1.0 - smoothstep(0.24, 0.48, p.y));
	float hillside_support = mix(margin - 0.01, 0.48, smoothstep(0.78, 0.90, p.y));
	float edge = max(path + warp * 0.34, hillside_support + warp * 0.12);
	float d = edge - p.x - 0.82 * (1.0 - opening);
	d *= 1.62;

	float flecks = hash(floor(px));
	float tooth = hash(floor(px / vec2(2.0, 1.0)));
	float fibre = fbm(px * vec2(0.042, 0.37), 2);
	float grain = (flecks - 0.5) * 0.034 + (fibre - 0.5) * 0.032 + (tooth - 0.5) * 0.015;
	vec3 sheet = mix(vec3(0.991, 0.954, 0.848), vec3(0.898, 0.777, 0.613),
			clamp(0.11 + 0.27 * broad + 0.22 * p.y + 0.14 * mottled - 0.18 * cloud, 0.0, 1.0));
	sheet += grain;
	sheet -= vec3(0.035, 0.044, 0.057) * (1.0 - smoothstep(0.012, 0.19, d));
	float ink1 = smoothstep(-0.11, 0.08, d);
	float ink2 = smoothstep(-0.04, 0.18, d + 0.13 * (cloud - 0.5));
	float veil = smoothstep(-0.24, 0.14, d + 0.24 * (cloud - 0.5));
	float tide = smoothstep(-0.085, 0.019, d + 0.05 * (bristle - 0.5)) * (1.0 - smoothstep(0.016, 0.083, d));
	float opacity = clamp(0.43 * veil + 0.23 * ink1 + 0.43 * ink2 + 0.05 * tide, 0.0, 1.0);
	vec3 mist = mix(vec3(0.51, 0.61, 0.56), vec3(0.85, 0.78, 0.65), smoothstep(0.23, 0.68, cloud));
	if (night) {
		mist = mix(vec3(0.10, 0.19, 0.35), vec3(0.44, 0.52, 0.65), cloud);
		sheet = mix(sheet, vec3(0.49, 0.63, 0.79), smoothstep(0.0, 0.39, p.x) * 0.26);
	}
	vec3 col = mix(mist, sheet, 0.36 + 0.64 * smoothstep(-0.136, 0.089, d));
	col = mix(col, vec3(0.29, 0.45, 0.41), 0.29 * tide * smoothstep(0.48, 0.71, broad + mottled * 0.24));
	float rim = 1.0 - smoothstep(0.0006, 0.002, abs(d - 0.013 * (bristle - 0.5)));
	col = mix(col, vec3(0.76, 0.59, 0.32), rim * 0.42 * smoothstep(0.38, 0.66, cloud));
	COLOR = vec4(col, opacity * COLOR.a);
}
