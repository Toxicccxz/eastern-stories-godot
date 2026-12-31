shader_type canvas_item;

// Fit every landscape to the window while keeping the traveler in frame.
uniform vec2 crop = vec2(1.0);

void fragment() {
	vec2 anchor = vec2(0.54, 0.91);
	vec2 uv = (UV - anchor) * crop + anchor;
	COLOR = vec4(texture(TEXTURE, uv).rgb, COLOR.a);
}
