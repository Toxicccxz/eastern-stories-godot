// VoxelMapFinish. Missing on unstyled maps. A soft union in world space,
// independent of which side of the boundary the player stands on.
const int CLEAR = 1;
const int ASH = 2;
const int WARM = 3;
const int ROUGH = 4;
const int RURAL = 5;
uniform int map_style = 0;
uniform int district_style = 0;
uniform int district_count = 0;
uniform vec4 district_boxes[4];

// Larger districts share one map on the ground, plants and projected air.
uniform sampler2D district_map : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec4 district_rect = vec4(0.0);
uniform ivec3 district_styles = ivec3(0);

vec3 districts_at(vec2 at, float lod) {
	vec2 uv = (at - district_rect.xy) * district_rect.zw;
	vec3 weights = textureLod(district_map, uv, lod).rgb;
	return weights / max(1.0, dot(weights, vec3(1.0)));
}

float district_base(vec3 weights) {
	return max(0.0, 1.0 - dot(weights, vec3(1.0)));
}

float district_at(vec2 at, float fringe) {
	float distance_to_box = 1000.0;
	for (int i = 0; i < district_count; i++) {
		vec4 box = district_boxes[i];
		vec2 gap = abs(at - box.xy) - box.zw;
		distance_to_box = min(distance_to_box, max(gap.x, gap.y));
	}
	// In a clean courtyard keep the whole transition inside the work area.
	// A wear-only change keeps the usual blend across the threshold.
	float outer = map_style == CLEAR && district_style != 0 ? 0.0 : fringe;
	return 1.0 - smoothstep(-fringe, outer, distance_to_box);
}
