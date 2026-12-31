shader_type spatial;
render_mode specular_disabled;
#include "res://presentation/title/breeze/cloud_shadow.gdshaderinc"

uniform sampler2D painting : source_color, filter_linear, repeat_disable;
uniform float travel;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = projection(pos);
	vec3 painted = texture(painting, uv).rgb;
	// 60 staggered courses between passes of the same lantern. The grit,
	// chipped joints and pools of reflected light travel with the paving.
	vec2 stone = vec2(pos.x + 0.15, travel - pos.z);
	vec2 tile = stone / vec2(1.15, 0.64);
	tile.x += 0.5 * mod(floor(tile.y), 2.0);
	vec2 index = mod(floor(tile), vec2(256.0, 60.0));
	vec2 bevel = (0.5 - abs(fract(tile) - 0.5)) * vec2(1.15, 0.64);
	float edge = min(bevel.x, bevel.y);
	float fine = hash(floor(fract(tile) * vec2(88.0, 47.0)) + index);
	float fleck = hash(floor(fract(tile) * vec2(16.0, 10.0)) + index);
	float joints = smoothstep(0.003, 0.016, edge + 0.009 * fleck);
	float damp = 0.66 + 0.26 * hash(index) + 0.12 * fine + 0.09 * fleck;
	vec3 slate = vec3(0.15, 0.21, 0.33) * damp * mix(0.26, 1.0, joints);
	float rim = (1.0 - smoothstep(0.012, 0.029, edge)) * joints;
	slate += vec3(0.066, 0.082, 0.11) * rim * fine;
	// Break up the vertical reflections on each worn slab.
	float scatter = (fine * 0.25 + fleck * 0.75 - 0.5) * 0.054;
	vec2 reflected = vec2(uv.x + scatter, 0.678 + 0.18 * fract(tile.y * 0.5));
	vec3 shine = texture(painting, reflected).rgb * (0.21 + 0.43 * fleck);
	float lamp_z = mod(stone.y - (pos.x > 0.0 ? 2.0 : 6.8) + 4.8, 9.6) - 4.8;
	float across = (abs(pos.x) - 2.58 + scatter * 6.0) * 2.6;
	shine += vec3(0.89, 0.25, 0.028) * exp(-across * across - lamp_z * lamp_z * 0.31) * fleck;
	float near = smoothstep(0.646, 0.732, uv.y);
	ALBEDO = near * slate;
	EMISSION = mix(painted, shine * mix(0.25, 1.0, joints), near);
}
