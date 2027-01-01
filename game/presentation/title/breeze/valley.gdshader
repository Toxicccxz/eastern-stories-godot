shader_type spatial;
render_mode unshaded;
#include "res://presentation/title/breeze/cloud_shadow.gdshaderinc"

varying vec3 tint;
varying vec3 pos;
varying flat float flow;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pos = p;
	flow = float(COLOR.a < 0.75);
	float sun = max(dot(NORMAL, normalize(vec3(-0.96, 1.0, 0.28))), 0.0);
	vec3 light = mix(vec3(0.61, 0.70, 0.90), vec3(1.22, 1.15, 0.98), sun * 1.3);
	tint = COLOR.rgb * light;
}

void fragment() {
	float depth = -pos.z;
	float altitude = pos.y;
	vec3 lit = tint * sunlight(projection(pos));
	if (flow > 0.5) {
		float stream = floor(pos.x * 11.0);
		float fall = pos.y * 1.8 + seconds * (4.7 + hash(vec2(stream, 0.0)) * 1.7);
		float foam = gnoise(vec2(stream, fall)) * 0.44 + 0.27;
		foam += 0.37 * (1.0 - smoothstep(0.0, 0.85, abs(pos.y - 4.92)));
		lit = mix(vec3(0.09, 0.43, 0.57), vec3(0.91, 0.99, 1.0), foam);
	}
	// Each more distant ridge picks up more of the colour of the sky.
	float horizon = smoothstep(52.0, 130.0, depth);
	float mist = smoothstep(48.0, 79.0, depth) * (1.0 - smoothstep(-1.0, 16.0, altitude));
	vec3 haze = mix(vec3(0.042, 0.26, 0.56), vec3(0.29, 0.59, 0.89), horizon);
	vec3 colour = mix(lit, haze, 0.26 * smoothstep(43.0, 66.0, depth) + 0.54 * horizon);
	// Fragments of low cloud pass between peaks and catch in the ravine.
	float drift = gnoise(vec2(pos.x * 0.095 - seconds * 0.096, altitude * 0.57));
	float veil = smoothstep(52.0, 62.0, depth) * (1.0 - smoothstep(7.0, 14.0, altitude));
	ALBEDO = mix(colour, vec3(0.53, 0.82, 0.94), 0.35 * mist + 0.26 * veil * smoothstep(0.41, 0.91, drift));
}
