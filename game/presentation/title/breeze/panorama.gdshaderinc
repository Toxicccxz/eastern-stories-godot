#include "res://presentation/title/breeze/cloud_shadow.gdshaderinc"

uniform sampler2D painting : source_color, filter_linear, repeat_disable;
uniform float spread = 1.0;

// Share the same projection across the horizon. Let the outer quarters
// of the painting fill the flanks, leaving the sun and moon circular.
vec2 panorama_uv(vec3 point) {
	vec2 uv = projection(point);
	float edge = abs(uv.x - 0.5) - 0.25;
	if (spread > 1.0 && edge > 0.0) {
		// Ease into a constant scale over the first tenth to keep eaves straight.
		float extra = 0.5 * (spread - 1.0);
		float t = min(edge / 0.1, 1.0);
		float flank = t * (edge - 0.05 * t);
		uv.x -= sign(uv.x - 0.5) * flank * extra / (0.20 + extra);
	}
	return uv;
}
