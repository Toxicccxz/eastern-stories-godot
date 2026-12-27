shader_type spatial;
// (No depth written: what reads the picture's depth — the fight's veil, the water — sees past
// the map what it always saw, nothing.)
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

// 地图外面 (DECISIONS「地图外面」): what lies far under the map, on a plane below everything that
// follows the eye — the haze in the sky's colour, thin cloud passing in blocks, and (land_share
// 1) the 沙盘's land far down through it, the part of the world this map stands in.
#include "res://presentation/voxel/shaders/outside.gdshaderinc"

uniform sampler2D land : source_color, filter_linear, repeat_disable;
uniform float land_share = 1.0;
uniform bool wash = false;
uniform vec3 paper = vec3(0.635, 0.613, 0.491);
uniform vec3 ink = vec3(0.100, 0.246, 0.230);
// Where the eye rests on the map (world), and the camera's right and up on the picture.
uniform vec3 focus = vec3(0.0);
uniform vec3 eye_right = vec3(1.0, 0.0, 0.0);
uniform vec3 eye_up = vec3(0.0, 1.0, 0.0);
// The land below: units of the picture across the texture, how tall the texture is to its width,
// how much of the eye's walk it follows (an orthographic view has no parallax of its own: the
// little it moves is what makes it far), and where in it this map lies.
uniform float land_span = 150.0;
uniform float land_aspect = 0.554;
uniform float land_follow = 0.12;
uniform vec2 land_centre = vec2(0.5);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Use the atlas coordinates, including the eye's slow travel, for the ridges as well.
// In the fixed-angle view about five ridges cross one picture. At any one point only
// the nearest ridge and its neighbours can contribute, even when the camera pulls back.
vec3 mountains(vec2 uv, vec3 land_colour, float light, float edge) {
	vec2 p = uv * vec2(3.52, 3.46);
	float sun = smoothstep(0.20, 0.74, light);
	float mist = fbm(p * vec2(3.0, 19.0) + drift * 0.005);
	vec3 haze = mix(vec3(0.040, 0.059, 0.083), paper, sun);
	vec3 pigment = mix(vec3(0.009, 0.018, 0.027), ink, sun);
	vec3 page = haze * (0.884 + 0.242 * mist);
	// Let the actual forests, rivers and paths show in the density of the pigment.
	float tone = dot(land_colour, vec3(0.299, 0.587, 0.114));
	vec3 under = mix(pigment, haze, smoothstep(0.02, 0.52, tone));
	page = mix(page, under, edge * 0.23);
	float nearest = floor((p.y - 0.054) / 0.224 + 0.5);
	for (int i = -1; i <= 1; i++) {
		float layer = nearest + float(i);
		float x = p.x + 0.022 * p.y + 0.317 * layer;
		float peaks = sin((12.0 + layer) * x + layer * 0.97 + 0.78 * cos(x * 24.3));
		float ridge = sin(36.0 * x + 1.4 * sin(x * 17.0 + layer)) + 0.47 * sin(61.0 * x + layer);
		float small = sin(x * 131.0 + 1.64 * cos(62.0 * x)) + 0.52 * cos(252.0 * x + layer * 0.82) + 0.30 * sin(443.0 * x);
		float grain = fbm(vec2(140.0 * x, 14.5 + layer));
		float rise = p.y - (0.054 + layer * 0.224 + 0.069 * peaks + 0.027 * ridge + 0.0085 * small + 0.022 * (grain - 0.5));
		float horizon = smoothstep(-0.004, 0.006, rise) * (1.0 - smoothstep(0.005, 0.20, rise));
		float fog_line = smoothstep(0.26, 0.78, fbm(p * vec2(3.0, 22.0) + 17.9 * layer));
		float depth = clamp(layer * 0.25, 0.0, 4.0);
		vec3 hill = mix(pigment, vec3(0.101, 0.22, 0.199), sun * 0.04 * depth);
		page = mix(page, hill, horizon * (0.165 + 0.039 * depth + 0.13 * fog_line + 0.20 * sun));
	}
	return page * (0.93 + 0.14 * mist);
}

void fragment() {
	vec2 at = blocks(world.xz, 0.5);
	float light = daylight();
	// The haze alone: the sky's colour, deeper, slow swells in it.
	vec3 colour = sky * mix(0.70, 0.90, fbm(at * 0.03 - drift * 0.006));
	if (land_share > 0.0) {
		// The picture is itself a view from above at a slant: laid on the screen, not on the ground.
		vec3 from = world - focus;
		vec2 on_screen = vec2(dot(from, eye_right), -dot(from, eye_up));
		vec2 walked = vec2(dot(focus, eye_right), -dot(focus, eye_up)) * land_follow;
		vec2 uv = land_centre + (on_screen + walked) / vec2(land_span, land_span * land_aspect);
		vec3 far = texture(land, uv).rgb;
		far = mix(far, vec3(dot(far, vec3(0.299, 0.587, 0.114))), 0.30);
		// The air between: the darker the sky, the less of the land comes through it.
		vec3 below = mix(far * 0.50 * light, sky * 0.92, mix(0.55, 0.36, light));
		// Past the picture's own edge there is only the haze.
		vec2 margin = smoothstep(vec2(0.0), vec2(0.04, 0.07), uv) * smoothstep(vec2(0.0), vec2(0.04, 0.07), vec2(1.0) - uv);
		float edge = margin.x * margin.y * land_share;
		colour = wash ? mountains(uv, far, light, edge) : mix(colour, below, edge);
	}
	// Thin cloud passing over, in blocks.
	float cloud = smoothstep(0.56, 0.74, fbm(at * 0.05 - drift * 0.012));
	cloud = floor(cloud * 3.0 + 0.5) / 3.0;
	ALBEDO = mix(colour, mix(sky * 1.45 + vec3(0.006), sky * 1.14 + vec3(0.02), light), cloud * (wash ? 0.21 : 0.62));
}
