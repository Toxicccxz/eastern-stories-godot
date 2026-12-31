shader_type canvas_item;

// Keep the ink and menu sharp through a quick camera move.
uniform vec2 crop = vec2(1.0);
uniform float sweep = 0.0;

void fragment() {
	vec2 anchor = vec2(0.54, 0.91);
	vec2 uv = (UV - anchor) * crop + anchor;
	vec3 rgb = texture(TEXTURE, uv).rgb;
	if (sweep > 0.0) {
		vec2 step_uv = vec2(0.0026, (uv.y - 0.62) * 0.003) * sweep;
		for (int i = 1; i <= 4; i++) {
			rgb += texture(TEXTURE, uv + step_uv * float(i)).rgb;
			rgb += texture(TEXTURE, uv - step_uv * float(i)).rgb;
		}
		rgb /= 9.0;
	}
	COLOR = vec4(rgb, COLOR.a);
}
