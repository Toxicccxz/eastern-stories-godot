shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
#include "wet_ground.gdshaderinc"

uniform sampler2D under_colour : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D under_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float falling = 0.0;
uniform float wet_shine = 1.0;

// Individual impacts disturb the reflected scene only while drops fall.
vec2 ripple(vec2 p) {
	vec2 cell = floor(p);
	float seed = wet_hash(cell);
	vec2 off = fract(p) - 0.3 - 0.4 * vec2(seed, wet_hash(cell + 19.0));
	float age = fract(TIME * (0.65 + seed * 0.4) + seed * 13.0);
	float ring = length(off) - age * 0.30;
	float wave = (1.0 - smoothstep(0.0, 0.063, abs(ring))) * (1.0 - age);
	return off * wave * 58.0;
}

#include "planar_reflection.gdshaderinc"

void fragment() {
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float edge = max(abs(UV.x - 0.5), abs(UV.y - 0.5));
	float stone = smoothstep(0.55, 0.95, paved_at(p.xz));
	float grain = wet_noise(p.xz * 21.0);
	// A shallow film around the deepest pools can still mirror a passerby
	// after the warm streaks have started to dry away.
	float hollow = wet_noise(p.xz * vec2(0.38, 0.54)) * 0.64 +
		wet_noise(p.xz * 0.88) * 0.22 + wet_noise(p.xz * 3.3) * 0.09 + grain * 0.05;
	float water = wet_at(p.xz);
	float pool = smoothstep(0.50, 0.61, hollow - 0.20 * (1.0 - water));
	float amount = stone * pool * water * (1.0 - smoothstep(0.31, 0.50, edge));
	if (amount < 0.01) {
		discard;
	}
	vec2 noise = vec2(wet_noise(p.xz * 12.0), grain) - 0.5;
	vec2 disturbance = noise * vec2(1.8, 2.7);
	if (falling > 0.001) {
		vec2 wave = ripple(p.xz * 1.16);
		disturbance += falling * (mat3(VIEW_MATRIX) * vec3(wave.x, 0.0, wave.y)).xy;
	}
	vec2 uv = SCREEN_UV + disturbance / VIEWPORT_SIZE;
	vec4 reflection = planar_reflection(uv, VERTEX.z, VIEW_MATRIX, INV_VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, 32, 1.0);
	ALBEDO = reflection.rgb;
	ALPHA = 0.74 * amount * reflection.a * wet_shine;
}
