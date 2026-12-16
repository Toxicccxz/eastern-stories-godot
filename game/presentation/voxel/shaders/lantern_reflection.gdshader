shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 hue : source_color;
uniform float power;

varying vec2 projected;

void vertex() {
	// Project the broken candle streak toward the viewer on either side.
	projected = (mat3(MODELVIEW_MATRIX) * vec3(UV.x - 0.5, 0.0, UV.y - 0.5)).xy;
}

void fragment() {
	vec2 p = floor(projected * 52.0) / 52.0;
	float row = p.y * 52.0;
	float jump = sin(3.2 * row - 2.0 * TIME) + sin(1.08 * row + TIME);
	p.x += 0.016 * jump;
	float sheen = exp(-p.x * p.x * 270.0 - pow(abs(p.y + 0.095), 2.0) * 83.0);
	float glow = exp(-dot(p,p) * 35.0);
	ALBEDO = hue.rgb * (glow * 0.29 + sheen * (0.49 + 0.22 * jump));
	ALPHA = clamp(power * 0.76, 0.0, 1.0) * (1.0 - smoothstep(0.32,0.49,length(UV - 0.5)));
}
