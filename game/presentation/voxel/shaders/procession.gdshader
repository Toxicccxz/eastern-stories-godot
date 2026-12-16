shader_type spatial;
render_mode unshaded, world_vertex_coords, depth_draw_never, shadows_disabled;

// A whole file of mourners in one batch. Each brick of a robe shares its
// wearer's starting interval and gait, with a separate swing for the sleeves.
uniform vec4 lane; // travel direction xz, span, elevation
uniform vec2 origin;
uniform vec3 shroud : source_color;
uniform float pace;
varying vec4 tint;

void vertex() {
	float who = fract(INSTANCE_CUSTOM.y) * TAU;
	float time = TIME + who;
	// Their average pace agrees. Small gains and pauses open and close gaps
	// without letting the mourners overtake one another.
	float stride = time * (3.5 + 0.65 * sin(who));
	float progress = TIME * pace + 0.11 * sin(time * 1.6 + who) + 0.035 * sin(stride);
	float t = fract(INSTANCE_CUSTOM.x + progress / lane.z);
	float presence = smoothstep(0.0, min(0.18, 2.7 / lane.z), min(t, 1.0 - t));

	float up = VERTEX.y - lane.w;
	float fray = 1.0 - smoothstep(-0.16, 1.02, up);
	float sway = 0.095 * sin(time * 0.83) + 0.06 * sin(stride * 0.5);
	float swing = INSTANCE_CUSTOM.z * 0.095 * sin(stride * 0.5 + who);
	float trail = fray * (0.24 + 0.11 * sin(2.4 * time + up * 4.0));
	vec2 side = vec2(lane.y, -lane.x);
	vec2 pivot = origin + side * INSTANCE_CUSTOM.w;
	if (INSTANCE_CUSTOM.y < 0.0) {
		// A few turn, hesitating, then face along the file again.
		float glance = smoothstep(0.36, 0.98, sin(time * 0.47 + who));
		float turn = 1.93 * sign(cos(who)) * glance * smoothstep(0.46, 1.32, up);
		float c = cos(turn), s = sin(turn);
		VERTEX.xz = pivot + mat2(vec2(c,s),vec2(-s,c)) * (VERTEX.xz - pivot);
	}
	VERTEX.xz += lane.xy * ((t - 0.5) * lane.z + swing - trail)
		+ side * (sway + fray * 0.11 * cos(time + up * 5.0));
	VERTEX.y += 0.03 * sin(stride) + 0.095 * sin(time * 1.45) - 0.28 * (1.0 - presence);

	float light = 0.48 + 0.31 * max(dot(NORMAL, vec3(-0.52, 0.85, 0.08)), 0.0);
	// A whole group sinks into the same billow, ragged hems vanishing first.
	float bank = sin(dot(VERTEX.xz, vec2(0.79, 0.61)) - TIME * 0.36);
	float veil = presence * (0.30 + 0.13 * bank + 0.055 * sin(time * 0.75 + who));
	tint = vec4(mix(COLOR.rgb, shroud, 0.69) * light, veil * (1.0 - fray));
}

void fragment() {
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = tint.rgb * (1.0 + 1.25 * rim * rim);
	ALPHA = tint.a;
}
