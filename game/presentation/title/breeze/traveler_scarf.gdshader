shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform float seconds;
uniform float gust;
uniform float tail;
uniform float motion = 0.0;
varying float shade;

// Pitch and sweep back along the silk. The knot rises first with the
// shoulder. Each end carries a different wave out to its free edge.
vec2 angles(float t, float wind, float wave, float swell) {
	float phase = wave - (7.6 - 1.5 * tail) * t;
	float hang = smoothstep(0.0, 0.68, t);
	float pitch = -0.04 - 0.22 * tail - hang * (0.82 - 0.86 * wind) - 0.16 * t * t;
	pitch -= 0.052 * motion * smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.2, 0.63, t));
	pitch += t * ((0.22 + 0.18 * wind) * sin(phase) + 0.15 * sin(swell - 2.9 * t));
	pitch += t * t * 0.14 * sin(1.67 * phase + 1.3 * tail);
	float sweep = 0.34 + 0.17 * tail - 0.17 * wind * hang + 0.12 * t * sin(phase + 1.2);
	return vec2(pitch, sweep);
}

vec3 tangent_at(vec2 a) {
	return vec3(cos(a.x) * cos(a.y), sin(a.x), cos(a.x) * sin(a.y));
}

void vertex() {
	float v = 0.5 - UV.y;
	float u = UV.x - 0.048 * smoothstep(0.87, 1.0, UV.x) * (1.0 - 2.0 * abs(v));
	float wind = smoothstep(0.0, 1.0, gust);
	float swell = (1.32 + 0.16 * tail) * seconds + 0.76 * tail;
	float wave = (3.49 + 0.46 * tail) * seconds + 0.47 * sin(swell) + tail;

	// Sum equal lengths of cloth, so a falling end draws in as it drops.
	vec3 path = vec3(0.0);
	for (int i = 0; i < 10; i++) {
		float t = u * (float(i) + 0.5) * 0.1;
		path += tangent_at(angles(t, wind, wave, swell));
	}
	path *= 0.1 * u * mix(0.98, 0.72, tail);
	vec2 a = angles(u, wind, wave, swell);
	vec3 along = tangent_at(a);
	vec3 back = vec3(-sin(a.y), 0.0, cos(a.y));
	float twist = u * (0.51 * sin(wave - 5.3 * u) + 0.32 * sin(swell + u));
	vec3 across = cross(back, along) * cos(twist) + back * sin(twist);
	float width = mix(0.062, 0.096, smoothstep(0.0, 0.24, u)) * (1.0 - 0.13 * tail);
	VERTEX = path + v * width * across;
	NORMAL = normalize(cross(along, across));
	shade = mix(0.60, 1.0, smoothstep(0.0, 0.26, u)) * (1.0 - tail * 0.16);
}

void fragment() {
	vec3 scarlet = mix(vec3(0.32, 0.018, 0.014), vec3(0.75, 0.057, 0.021), 1.0 - UV.y);
	float selvage = step(0.93, UV.y) + step(UV.y, 0.066);
	ALBEDO = scarlet * (1.0 + 0.31 * selvage) * shade;
}
