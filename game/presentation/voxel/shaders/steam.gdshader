shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Keep the steam rooted to its vessel, with its rise vertical in the room
// and its wisps visible from either side of the table.
varying float phase;

void vertex() {
	vec4 centre = MODELVIEW_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0);
	centre.x += VERTEX.x * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * centre;
	phase = dot(NODE_POSITION_WORLD.xz, vec2(1.72, 2.25));
}

float wisp(vec2 p, float t) {
	float curl = sin(11.0 * p.y - 2.9 * t) + 0.58 * sin(19.0 * p.y - 4.2 * t);
	float x = p.x + (0.022 + 0.073 * p.y) * curl + 0.16 * p.y * sin(t + phase);
	float width = 0.056 + 0.2 * p.y;
	float pulse = 0.61 + 0.39 * sin(16.0 * p.y - 4.5 * t);
	return pulse * (1.0 - smoothstep(0.0, width, abs(x)));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float t = TIME * (0.88 + 0.19 * sin(phase)) + phase;
	float steam = wisp(p, t) + 0.72 * wisp(p + vec2(0.053, 0.0), t * 0.81 + 2.2);
	ALBEDO = vec3(1.0, 0.89, 0.71);
	ALPHA = 0.45 * steam * smoothstep(0.0, 0.12, p.y) * (1.0 - smoothstep(0.34, 0.98, p.y));
}
