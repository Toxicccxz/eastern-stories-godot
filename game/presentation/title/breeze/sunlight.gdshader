shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://presentation/title/breeze/cloud_shadow.gdshaderinc"

uniform sampler2D hills : source_color, filter_linear, repeat_disable;
varying vec3 location;

void vertex() {
	location = VERTEX;
}

void fragment() {
	// Reproject at each fragment rather than interpolating UV across a slope.
	vec2 uv = projection(location);
	vec3 paint = texture(hills, uv).rgb;
	if (uv.y < 0.32) {
		// High, fast streaks of vapour in front of the tall cumulus.
		float sky = smoothstep(0.32, 0.79, paint.b) * (1.0 - smoothstep(0.13, 0.32, uv.y));
		vec2 breeze = vec2(uv.x - seconds * 0.011, uv.y + uv.x * 0.08);
		float vapour = fbm(breeze * vec2(7.0, 18.0), 5);
		paint = mix(paint, vec3(0.94, 0.97, 1.0), sky * 0.24 * smoothstep(0.52, 0.83, vapour));
	}
	ALBEDO = paint * sunlight(uv);
}

// Preserve the painted light except where the figure blocks the sun.
void light() {
	DIFFUSE_LIGHT += mix(vec3(0.15, 0.18, 0.30), vec3(1.0), ATTENUATION);
}
