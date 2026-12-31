shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
#include "res://presentation/title/shaders/title_noise.gdshaderinc"

uniform float seconds;

// Individual warm sky lanterns rising beyond the roofs, one flight per lane.
void fragment() {
	float lane = floor(UV.x * 22.0);
	float seed = hash(vec2(lane, 1.0));
	float flight = fract(seed * 9.0 + seconds * (0.018 + 0.014 * seed));
	float x = 0.5 + 0.14 * sin(seconds * 0.33 + seed * 34.0);
	vec2 q = vec2(fract(UV.x * 22.0) - x, (UV.y - 1.06 + flight * 1.22) * 5.69);
	q /= 0.032 + 0.073 * seed;
	float paper = 1.0 - smoothstep(0.58, 0.87, max(abs(q.x) * (1.45 + q.y * 0.21), abs(q.y)));
	vec3 light = mix(vec3(1.0, 0.13, 0.016), vec3(1.0, 0.84, 0.28), smoothstep(-0.8, 0.69, q.y));
	float height = 1.0 - smoothstep(0.36 - abs(UV.x - 0.5) * 0.43, 0.445 - abs(UV.x - 0.5) * 0.43, UV.y * 0.46);
	ALBEDO = light * paper + vec3(0.45, 0.075, 0.01) * exp(-length(q));
	ALPHA = height * smoothstep(0.0, 0.12, flight) * (1.0 - smoothstep(1.2, 3.4, length(q)));
}
