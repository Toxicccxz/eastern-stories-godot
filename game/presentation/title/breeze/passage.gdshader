shader_type canvas_item;

// Fit every landscape to the window while keeping the traveler in frame.
uniform vec2 crop = vec2(1.0);
uniform vec2 anchor = vec2(0.43, 0.91);

void fragment() {
	// A narrow crop leaves more room beside the paper for the subject.
	vec2 uv = (UV - anchor) * crop + anchor;
	COLOR = vec4(texture(TEXTURE, uv).rgb, COLOR.a);
}
