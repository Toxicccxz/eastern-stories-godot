shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://presentation/title/shaders/title_noise.gdshaderinc"
uniform float seconds;
uniform float gust;

void fragment() {
	float h = 1.0 - UV.y;
	float centre = 0.2 + h * h * 0.44 + 0.04 * sin(h * 11.0 - 2.7 * seconds) * h + 0.14 * gust * h;
	float n = fbm(vec2(9.0 * UV.x, 6.0 * h - seconds * 1.5), 4);
	float width = 0.017 + h * 0.22;
	float opacity = 1.0 - smoothstep(0.0, width, abs(UV.x - centre + (n - 0.5) * width));
	ALBEDO = mix(vec3(0.68, 0.8, 0.9), vec3(1.0, 0.93, 0.79), n);
	ALPHA = opacity * (1.0 - smoothstep(0.16, 0.97, h)) * (0.34 + 0.74 * n) * (1.0 - smoothstep(22.0, 42.0, -VERTEX.z));
}
