shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform float seconds;
uniform float gust;
uniform float tail;
varying float shade;

// Two separate ends of the same wrap. Delay the wave progressively along each
// piece of cloth so that the knot stays put, even in a strong gust.
vec3 cloth(float u, float v) {
	float reach = mix(0.96, 0.65, tail);
	float x = u * reach;
	float phase = 8.8 * x - 4.7 * seconds + tail * 0.85;
	float ripple = sin(phase) + 0.29 * sin(phase * 1.86 + 1.5);
	float bend = 0.45 * sin(phase - 0.9) + 0.13 * sin(phase * 2.8);
	float arc = (0.18 - 0.15 * gust + 0.08 * tail) * u;
	float hem = smoothstep(0.89, 1.0, u) * (0.45 - abs(v));
	return vec3(
		x * (0.91 + 0.06 * gust) - hem * 0.082,
		-arc + ripple * (0.031 + 0.029 * gust) * u + v * (0.094 - 0.023 * bend),
		(0.043 * sin(phase + 0.64) + v * bend * 0.11) * u + 0.012 * sin(v * 8.0)
	);
}

void vertex() {
	float u = UV.x;
	float v = 0.5 - UV.y;
	VERTEX = cloth(u, v);
	vec3 along = cloth(u + 0.005, v) - cloth(u - 0.005, v);
	vec3 across = cloth(u, v + 0.005) - cloth(u, v - 0.005);
	NORMAL = normalize(cross(along, across));
	shade = mix(0.52, 1.0, smoothstep(0.0, 0.26, u)) * (1.0 - tail * 0.23);
}

void fragment() {
	vec3 scarlet = mix(vec3(0.32, 0.018, 0.014), vec3(0.75, 0.057, 0.021), 1.0 - UV.y);
	float selvage = step(0.93, UV.y) + step(UV.y, 0.066);
	ALBEDO = scarlet * (1.0 + 0.31 * selvage) * shade;
}
