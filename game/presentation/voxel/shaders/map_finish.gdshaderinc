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
