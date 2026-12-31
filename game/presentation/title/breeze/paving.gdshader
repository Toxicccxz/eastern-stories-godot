shader_type spatial;
render_mode specular_disabled;
#include "res://presentation/title/breeze/panorama.gdshaderinc"

uniform float travel;
uniform float interval;
uniform vec2 post;
uniform vec2 stall;
uniform float hook;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = panorama_uv(pos);
	// The stone pattern repeats every 60 courses, four lanterns. The grit,
	// chipped joints and pools of reflected light travel with the paving.
	vec2 stone = vec2(pos.x + 0.15, travel - pos.z);
	vec2 pixel = max(fwidth(stone), vec2(0.0001));
	vec2 tile = stone / vec2(1.15, 0.64);
	tile.x += 0.5 * mod(floor(tile.y), 2.0);
	vec2 index = mod(floor(tile), vec2(256.0, 60.0));
	vec2 bevel = (0.5 - abs(fract(tile) - 0.5)) * vec2(1.15, 0.64);
	float edge = min(bevel.x, bevel.y);
	float fine = hash(floor(fract(tile) * vec2(88.0, 47.0)) + index);
	float fleck = hash(floor(fract(tile) * vec2(16.0, 10.0)) + index);
	fine = mix(fine, 0.5, smoothstep(0.008, 0.025, pixel.y));
	fleck = mix(fleck, 0.5, smoothstep(0.033, 0.13, pixel.y));
	float footprint = min(0.11, bevel.x < bevel.y ? pixel.x : pixel.y);
	float crack = 0.011 - 0.006 * fleck;
	float joints = smoothstep(crack - footprint, crack + footprint, edge);
	joints = mix(joints, 0.97, smoothstep(0.028, 0.10, footprint));
	float damp = 0.66 + 0.26 * hash(index) + 0.12 * fine + 0.09 * fleck;
	vec3 slate = vec3(0.15, 0.21, 0.33) * damp * mix(0.26, 1.0, joints);
	float rim = (1.0 - smoothstep(0.012, 0.029, edge)) * joints;
	slate += vec3(0.066, 0.082, 0.11) * rim * fine;
	// Warm pools directly beneath the hooks, and the reflections of
	// the same lamps seen in the wet stone between them and the eye.
	float side = pos.x > 0.0 ? 1.0 : -1.0;
	float start = post.y + (side > 0.0 ? 0.0 : interval * 0.5);
	vec2 lamp = vec2(side * (post.x + hook), start);
	vec2 to_lamp = vec2(pos.x, stone.y) - lamp;
	to_lamp.y -= interval * round(to_lamp.y / interval);
	vec2 reflected = pos.xz + (pos.xz - CAMERA_POSITION_WORLD.xz) * (2.5 / CAMERA_POSITION_WORLD.y);
	vec2 delta = vec2(reflected.x, travel - reflected.y) - lamp;
	delta.y -= interval * round(delta.y / interval);
	delta.x += (fleck - 0.5) * 0.92;
	float lantern = exp(-3.8 * delta.x * delta.x - 0.34 * delta.y * delta.y);
	float pool = exp(-2.6 * to_lamp.x * to_lamp.x - 0.35 * to_lamp.y * to_lamp.y);
	float sheen = (0.16 + 0.7 * fleck) * mix(0.3, 1.0, joints);
	vec3 sky = texture(painting, vec2(uv.x + (fleck - 0.5) * 0.035, 0.69 + fine * 0.09)).rgb;
	vec3 shine = sky * 0.27 + vec3(0.075, 0.14, 0.25);
	shine += vec3(0.92, 0.26, 0.035) * (0.55 * pool + 0.85 * lantern);
	float curb = 1.0 - smoothstep(0.018, 0.038 + pixel.x, abs(abs(pos.x) - 3.18));
	// Local contact shade stays under the feet of the props even where
	// the moonlight's shadow map ends.
	vec2 base = vec2(abs(pos.x) - post.x, to_lamp.y);
	vec2 awning = vec2(abs(pos.x) - stall.x - 0.68, to_lamp.y - stall.y);
	awning.y -= interval * round(awning.y / interval);
	float shade = smoothstep(0.14, 0.55, length(base)) * 0.60 + 0.40;
	shade *= 0.42 + 0.58 * smoothstep(0.0, 0.73, length(max(abs(awning) - vec2(0.58, 0.96), vec2(0.0))));
	ALBEDO = slate * (1.0 + 0.45 * curb) * shade;
	EMISSION = shine * sheen * shade;
}
