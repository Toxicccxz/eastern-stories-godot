#include "res://presentation/title/shaders/title_noise.gdshaderinc"

uniform vec3 eye;
uniform float focal_length;
uniform float seconds;

vec2 projection(vec3 position) {
	vec3 ray = position - eye;
	return 0.5 + ray.xy * vec2(9.0 / 16.0, -1.0) * focal_length / -ray.z;
}

// Same passing cloud over the trail and the roots of the meadow grasses.
vec3 sunlight(vec2 uv) {
	float land = smoothstep(0.32, 0.62, uv.y);
	vec2 track = vec2(uv.x * 4.2 - 0.19 * seconds, uv.y * 5.0 + 0.045 * seconds);
	float shadow = smoothstep(0.41, 0.74, fbm(track, 3));
	return mix(vec3(1.03), vec3(0.56, 0.72, 0.94), land * shadow);
}
