#include "map_finish.gdshaderinc"

// Boards, paving and rugs follow one continuous wear field, even if
// a piece straddles the threshold. Preserve the material's own grain.
uniform vec2 surface_wear = vec2(0.0);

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
