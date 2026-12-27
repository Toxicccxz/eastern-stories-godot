uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform bool wash = false;
uniform vec4 openings[12];
uniform int count;
uniform float height;
uniform vec2 slope;
uniform float night;
uniform float cloud;
uniform float clock;
#include "wet_ground.gdshaderinc"

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Fixed orthographic view, in either direction.
float eye_depth(vec2 uv, mat4 inv) {
	float z = textureLod(depth_texture, uv, 0.0).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	return inv[2].z * z + inv[3].z;
}

vec3 hit_point(vec2 uv, mat4 inverse_projection, mat4 inverse_view) {
	vec2 xy = (uv * 2.0 - 1.0) * vec2(inverse_projection[0].x, inverse_projection[1].y);
	return (inverse_view * vec4(xy, eye_depth(uv, inverse_projection), 1.0)).xyz;
}

// Smaller sprays stir faster. Cast the same moving fringe on the path,
// and into the column of air above it.
float spray(vec2 p) {
	vec2 drift = vec2(0.13, -0.07) * clock;
	vec2 wave = vec2(sin(1.2 * clock + p.x * 0.66), cos(0.93 * clock + p.y * 0.7));
	return 0.52 * wet_noise(p * 0.62 + drift)
		+ 0.31 * wet_noise(p * 1.68 + wave * 0.36)
		+ 0.17 * wet_noise(p * 4.7 + wave * 1.1);
}
