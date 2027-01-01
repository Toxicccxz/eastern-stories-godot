shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float seconds;
uniform float gust;
varying float fold;

void vertex() {
	float t = seconds * 4.3;
	float u = UV.x;
	float ripple = u * 7.5 - t + 0.8 * sin(UV.y * 2.4 + t * 0.72);
	fold = sin(ripple);
	VERTEX.x -= u * 0.23 * (1.0 - gust);
	VERTEX.y += u * (0.11 * sin(ripple) + 0.21 * gust - 0.18);
	VERTEX.z += u * cos(ripple) * 0.36;
}

void fragment() {
	float hem = abs(UV.y - 0.5);
	if (UV.x > 0.83 + 0.25 * hem + 0.09 * sin(UV.y * 23.0)) {
		discard;
	}
	float ring = length((UV - vec2(0.405, 0.5)) * vec2(1.25, 1.0));
	float silk = 1.0 - smoothstep(0.014, 0.036, abs(ring - 0.204));
	silk += 1.0 - smoothstep(0.07, 0.12, ring);
	silk += 0.62 * smoothstep(0.443, 0.48, hem);
	vec3 dye = mix(vec3(0.69, 0.045, 0.021), vec3(1.0, 0.82, 0.5), silk);
	ALBEDO = dye * (0.93 + 0.29 * fold) + vec3(0.04, 0.035, 0.044);
}
