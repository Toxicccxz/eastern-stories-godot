shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Thin wisps slipping between plants and along the ground. The plane depth
// hides them behind the banks and people's legs. Their edges dissolve in place.
uniform vec3 sunlit : source_color;
uniform vec3 moonlit : source_color;
uniform float opacity;
uniform float morning = 1.0;
uniform float speed;
uniform bool dry;
uniform bool dense;
uniform vec2 travel;
uniform float clock;
uniform vec4 air; // daylight transition to night, dawn, rainfall, wind
varying vec2 world;

float scatter(vec2 p) {
	vec3 t = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	t += dot(t, t.yzx + 33.33);
	return fract((t.x + t.y) * t.z);
}

float curl(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(scatter(i), scatter(i + vec2(1,0)), f.x),
			mix(scatter(i + vec2(0,1)), scatter(i + 1.0), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 edge = abs(UV - 0.5);
	float fade = 1.0 - smoothstep(0.29, 0.5, max(edge.x, edge.y));
	vec2 q = world - travel * speed;
	vec2 sample_at = vec2(dot(q, vec2(-0.52,0.854)), dot(q, vec2(0.854,0.52)));
	sample_at *= dry ? vec2(0.19,1.02) : vec2(0.13,0.55);
	float bend = curl(sample_at * 0.56 + clock * 0.047);
	sample_at.y += (bend - 0.5) * 1.55;
	float billow = curl(sample_at) * 0.57 + curl(sample_at * 2.7 - clock * 0.11) * 0.24 + 0.19 * bend;
	float pressure = dry ? (0.32 + 1.15 * air.w) * (1.0 - air.z) : mix(1.0, morning, air.y);
	ALBEDO = mix(sunlit, moonlit, air.x);
	ALPHA = fade * min(0.51, opacity * pressure * smoothstep(0.48, 0.81, billow));
	if (dense) {
		// A wall of cloud can swallow an entire end of a path. Break up its
		// advancing edge, but keep the middle opaque even between gusts.
		float body = 1.0 - smoothstep(0.17, 0.50, max(edge.x,edge.y) + 0.17*(billow-0.5));
		ALBEDO *= 0.22 + 0.78*smoothstep(0.28, 0.79, billow);
		ALPHA = body * opacity;
	}
}
