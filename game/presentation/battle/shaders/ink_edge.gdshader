shader_type canvas_item;

// 战斗观感 B (DECISIONS「战斗观感 B」): ink closing in from the screen's edges as a blow lands with
// weight — a torn, blotted border `amount` (0 .. 1) deep, the same blots for the same `seed`.
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ink : source_color = vec4(0.045, 0.04, 0.045, 0.94);
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 from_middle = abs(UV - 0.5) * 2.0;
	// How near the edge (1 at it), the corners a little more.
	float edge = max(from_middle.x, from_middle.y) + 0.18 * from_middle.x * from_middle.y;
	float blots = noise(UV * vec2(7.0, 4.0) + seed) * 0.6 + noise(UV * vec2(23.0, 13.0) + seed * 1.7) * 0.3 + noise(UV * vec2(71.0, 40.0)) * 0.1;
	float reach = mix(1.3, 0.8, amount);
	float alpha = smoothstep(reach - 0.015, reach + 0.03, edge + (blots - 0.5) * 0.34);
	COLOR = vec4(ink.rgb, alpha * ink.a * step(0.001, amount));
}
