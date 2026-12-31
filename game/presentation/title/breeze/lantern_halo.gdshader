shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

// Keep the glow just in front of the paper as the lantern swings past.
void vertex() {
	float size = length(MODELVIEW_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0), MODELVIEW_MATRIX[3]);
	VERTEX.xy *= size;
	VERTEX.z += 0.32 * size;
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(1.0, 0.23, 0.025);
	ALPHA = 0.48 * exp(-r * 3.1) * (1.0 - smoothstep(0.65, 1.0, r)) * (1.0 - smoothstep(28.0, 55.0, -VERTEX.z));
}
