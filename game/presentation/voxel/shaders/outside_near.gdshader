shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, blend_mix;

// 地图外面 (DECISIONS「地图外面」): the mist along the land's foot, on a plane just under the
// landmass's sides — dense against the land (the sides' ragged foot is lost in it), thinning to
// drifting wisps a few units out, the land's own shadow on it.
#include "res://presentation/voxel/shaders/outside.gdshaderinc"

uniform vec2 shadow_reach = vec2(1.6, 1.0);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

uniform bool soft_air = false;

void fragment() {
	vec2 place = world.xz;
	vec2 at = blocks(place, 0.25);
	float wisp = fbm(at * 0.16 - drift * 0.07) * 0.6 + fbm(at * 0.42 - drift * 0.16 + vec2(7.0)) * 0.4;
	float away = off_map(place);
	float hug = 1.0 - smoothstep(0.2, 3.6, away);
	float body = smoothstep(0.42, 0.74, wisp * 0.70 + hug * 0.50) * smoothstep(0.0, 0.25, hug);
	body = floor(body * 6.0 + 0.5) / 6.0;
	vec3 colour = mist_colour(daylight());
	float shade = 1.0 - smoothstep(0.0, 2.2, off_map(place - shadow_reach));
	colour *= 1.0 - shade * 0.26;
	float foot = 1.0 - smoothstep(0.4, 3.0, off_map(at));
	ALBEDO = colour;
	// None under the land itself: a pit in the land is open down to its own floor.
	ALPHA = (soft_air ? max(body * 0.305, foot * 0.55) : max(body * 0.58, foot * 0.84)) * smoothstep(0.05, 0.45, away);
}
