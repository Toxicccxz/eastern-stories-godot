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

uniform bool soft_air = false;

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
		colour = mix(colour, below, margin.x * margin.y * land_share);
	}
	// Thin cloud passing over, in blocks.
	float cloud = smoothstep(0.56, 0.74, fbm(at * 0.05 - drift * 0.012));
	cloud = floor(cloud * 3.0 + 0.5) / 3.0;
	ALBEDO = mix(colour, mix(sky * 1.45 + vec3(0.006), sky * 1.14 + vec3(0.02), light), cloud * (soft_air ? 0.39 : 0.62));
	if (soft_air) {
		float grey = dot(ALBEDO, vec3(0.3, 0.61, 0.09));
		ALBEDO = mix(ALBEDO, mix(vec3(0.041, 0.057, 0.075), vec3(0.91, 0.86, 0.69), light) * (0.59 + 0.65 * grey), 0.365);
	}
}
