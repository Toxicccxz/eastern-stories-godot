#include "map_finish.gdshaderinc"

vec3 leaf_tint(vec3 c, int style) {
	if (style == RURAL) {
		float sunlit = smoothstep(0.025, 0.239, c.g);
		return c * mix(vec3(0.90, 1.03, 1.09), vec3(1.25, 1.07, 0.84), sunlit)
				+ mix(vec3(0.008, 0.018, 0.020), vec3(0.029, 0.018, 0.006), sunlit);
	}
	if (style == CLEAR) {
		return mix(c, c * vec3(0.89, 0.92, 0.97) + vec3(0.009, 0.016, 0.022), 0.81);
	}
	if (style == ROUGH) {
		return mix(c, c * vec3(0.94, 0.77, 0.74) + vec3(0.016, 0.012, 0.012), 0.84);
	}
	return mix(c, c * vec3(0.78, 0.77, 0.98) + vec3(0.012, 0.021, 0.025), 0.75);
}

vec3 leaf_colour(vec3 c, vec2 at) {
	float leaf = smoothstep(0.005, 0.088, c.g - c.r) * smoothstep(0.003, 0.087, c.g - c.b);
	vec3 result = leaf_tint(c, map_style);
	if (district_rect.z > 0.0) {
		vec3 w = districts_at(at, 2.0);
		result *= district_base(w);
		for (int i = 0; i < 3; i++) {
			result += w[i] * leaf_tint(c, district_styles[i]);
		}
	} else if (district_count > 0) {
		result = mix(result, leaf_tint(c, district_style), district_at(at, 2.0));
	}
	return mix(c, result, leaf);
}
