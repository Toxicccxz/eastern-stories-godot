#include "map_finish.gdshaderinc"

// Boards, paving and rugs follow one continuous wear field, even if
// a piece straddles the threshold. Preserve the material's own grain.
uniform vec2 surface_wear = vec2(0.0);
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

float finish_wear(float local) {
	return mix(surface_wear.x, surface_wear.y, local);
}

// Keep contact shadows on clean floors. Only the neighbouring workshop's
// own wear can bring scuffs onto its boards and cloth.
float finish_scuffs(float local) {
	if (map_style == CLEAR) {
		// Light wear in a kept room means contact only. A neglected
		// storeroom can collect dust without changing its palette.
		float dirt = district_style == 0 ? smoothstep(0.15, 0.45, surface_wear.y) : 1.0;
		return surface_wear.y * local * dirt;
	}
	return finish_wear(local);
}

// Use the same district field and sampling width as the adjoining stone.
void interior_wear(vec2 at, out float wear, out float scuffs, out float ash) {
	if (district_rect.z > 0.0) {
		vec3 weights = districts_at(at, 1.7);
		wear = surface_wear.x * district_base(weights) + dot(weights, district_wear);
		scuffs = wear * (1.0 - style_share(CLEAR, weights));
		ash = style_share(ASH, weights);
	} else {
		float local = district_at(at, 1.6);
		wear = finish_wear(local);
		scuffs = finish_scuffs(local);
		ash = map_style == ASH ? 1.0 : 0.0;
	}
}

// Red holds furniture contact, green fades out over 4.25 units from real walls.
uniform sampler2D finish_contact_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 finish_contact_rect = vec4(0.0);

vec3 finish_layers(vec2 world_xz) {
	vec2 uv = (world_xz - finish_contact_rect.xy) * finish_contact_rect.zw;
	if (finish_contact_rect.z <= 0.0 || min(uv.x, uv.y) < 0.0 || max(uv.x, uv.y) > 1.0) {
		return vec3(0.0);
	}
	return texture(finish_contact_map, uv).rgb;
}

float finish_contact(vec2 world_xz) {
	return finish_layers(world_xz).r;
}

float finish_wall_distance(vec3 layers) {
	return 4.25 * (1.0 - layers.g);
}
