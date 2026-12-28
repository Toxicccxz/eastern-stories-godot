shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// DECISIONS「夜色与雨后」 (VoxelWetGround): the streak a lamp or a lit window leaves on wet paving, as
// a wet street carries a light toward the eye. One flat piece per light, lying just over the
// ground from the light's foot toward the camera (the camera is orthographic: one line of
// sight, so every image lies the same way), added over the picture: long and soft on wet
// stone, shorter and brighter in a pool, broken into the picture's own blocks and wavering
// with the rain. Nothing on dry ground, earth or grass.
#include "wet_ground.gdshaderinc"
// How far into night it is (a window is lit by night alone; a lamp goes from its day's light
// to its night's), and all of the streaks' strength.
uniform float night = 0.0;
uniform float streak = 1.0;
varying vec3 world_vertex;
varying float strength;

void vertex() {
	world_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The instance's own: its light by day and by night.
	strength = mix(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, night);
}

void fragment() {
	float stone = paved_at(world_vertex.xz);
	float water = wet_at(world_vertex.xz);
	float soaked = water * stone;
	vec2 block = wet_block(world_vertex.xz);
	float grain = wet_hash(block);
	float pool = pool_at(block, stone, water);
	// Across (x) and along (y) the piece, 2.2 spreads to its edge; a pool holds the image tighter.
	vec2 q = (UV * 2.0 - 1.0) * 2.2;
	// A stone lying askew mirrors a place a little off: the streak breaks stone by stone.
	q.x += (wet_hash(floor(world_vertex.xz * 2.0)) - 0.5) * 0.5 * (1.0 - pool);
	q *= mix(1.0, 1.6, pool);
	float image = exp(-dot(q, q));
	// Nothing at the piece's edge, whatever the break moved.
	vec2 rim = abs(UV * 2.0 - 1.0);
	image *= 1.0 - smoothstep(0.8, 1.0, max(rim.x, rim.y));
	float shimmer = 0.75 + 0.25 * sin(TIME * (5.0 + grain * 4.0) + grain * 40.0);
	ALBEDO = COLOR.rgb * strength * streak * image * soaked * shimmer * mix(0.7 + 0.3 * grain, 1.5, pool);
}
