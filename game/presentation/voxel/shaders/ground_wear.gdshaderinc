#include "contact.gdshaderinc"

uniform vec4 settled_dust : source_color = vec4(0.0);
uniform vec3 district_wear = vec3(0.0);

float style_share(int style, vec3 weights) {
	float share = map_style == style ? district_base(weights) : 0.0;
	for (int i = 0; i < 3; i++) {
		if (district_styles[i] == style) {
			share += weights[i];
		}
	}
	return share;
}

// Dry residue on top of the authored colour and dress_flag relief. It gathers
// in sheltered spots and recedes in the rain. Never move a seam or cut a stone.
vec3 worn_ground(vec3 base, vec2 at, float rain) {
	float local = district_at(at, 1.6);
	float wear = finish_wear(local);
	bool mixed = district_rect.z > 0.0;
	vec3 weights = vec3(0.0);
	if (mixed) {
		weights = districts_at(at, 1.7);
		wear = surface_wear.x * district_base(weights) + dot(weights, district_wear);
	}
	vec3 layers = finish_layers(at);
	float shelter = layers.r;
	float contact = 1.0 - (0.12 + 0.22 * wear) * shelter;
	bool clear_court = map_style == CLEAR && district_style != 0;
	float kept = mixed ? style_share(CLEAR, weights) : 0.0;
	if ((clear_court && local <= 0.0) || kept >= 1.0) {
		return base * contact;
	}
	vec2 p = floor(at * 51.0) / 51.0;
	float dust = wet_noise(p * 0.54) * 0.37 + wet_noise(p * 2.46) * 0.27
			+ wet_noise(p * 6.4) * 0.23 + wet_noise(p * 19.0) * 0.13;
	float fleck = wet_noise(p * 16.0) * 0.42 + wet_noise(p * 4.3) * 0.36 + wet_noise(p * 32.0) * 0.22;
	float grit = wet_hash(floor(p * 68.0)) - 0.5;
	float stain = smoothstep(0.535, 0.76, dust + 0.043 * grit);
	float track = 1.0 - smoothstep(0.335, 0.447, dust + fleck * 0.06);
	float patina = smoothstep(0.592, 0.62, dust * 0.74 + fleck * 0.26);
	float glint = smoothstep(0.814, 0.887, fleck + 0.075 * grit);
	float value = dot(base, vec3(0.31, 0.6, 0.09));
	vec3 clay = mix(base, value * vec3(1.05, 0.95, 0.85), 0.22);
	clay *= 1.028 - 0.24 * stain - 0.09 * patina + 0.3 * (fleck - 0.5) + 0.112 * grit;
	clay += vec3(0.044, 0.032, 0.022) * track + vec3(0.068, 0.06, 0.039) * glint;
	vec3 soil = clay;
	if (mixed) {
		float grass = smoothstep(0.006, 0.14, base.g - base.r);
		vec3 field = mix(clay * vec3(1.09, 1.064, 1.026), base * vec3(1.09, 1.055, 0.945), grass);
		soil += (field - clay) * style_share(RURAL, weights);
		soil += clay * vec3(-0.26, -0.22, -0.21) * style_share(ASH, weights);
	} else if (map_style == RURAL) {
		float grass = smoothstep(0.006, 0.14, base.g - base.r);
		soil = mix(clay * vec3(1.09, 1.064, 1.026), base * vec3(1.09, 1.055, 0.945), grass);
		if (district_style == CLEAR) {
			soil = mix(soil, clay, local);
		}
	} else if (map_style == ASH) {
		soil *= vec3(0.74, 0.78, 0.79);
	}
	float rough = mixed ? style_share(ROUGH, weights) : (map_style == ROUGH || clear_court ? 1.0 : local);
	if (mixed || map_style == ROUGH || district_style == ROUGH) {
		float mud = smoothstep(0.47, 0.72, dust * 0.58 + fleck * 0.42 + 0.16 * shelter + 0.08 * grit);
		vec3 earth = clay * mix(vec3(0.98, 0.943, 0.864), vec3(0.657, 0.61, 0.571), mud);
		earth += vec3(0.035, 0.027, 0.018) * (1.0 - mud) * track;
		soil = mixed ? soil + rough * (earth - clay) : mix(soil, earth, rough);
	}
	float scuffs = clear_court ? finish_scuffs(local) : wear;
	vec3 worn = mix(base, soil, scuffs * (1.0 - kept) * (1.0 - 0.43 * rain));
	// Keep the original joints and stone colours visible under the dust.
	float residue = smoothstep(0.4, 0.76, fleck + 0.24 * grit + 0.08 * stain);
	float reach = layers.b * (clear_court ? local : 1.0) * (1.0 - kept);
	worn = mix(worn, settled_dust.rgb, reach * settled_dust.a * residue * (1.0 - rain));
	return worn * contact;
}
