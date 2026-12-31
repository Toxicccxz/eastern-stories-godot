shader_type spatial;
render_mode unshaded;
#include "res://presentation/title/breeze/cloud_shadow.gdshaderinc"

uniform sampler2D painting : source_color, filter_linear, repeat_disable;
uniform float travel;
uniform vec2 edges[24];
uniform float span;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Reflect each cross section in the water, using the actual deck endpoints.
// X is distance from the centre line, Y is distance along the bay.
vec2 bridge(vec2 at) {
	float bay = (travel - at.y) / span;
	vec2 ends = edges[int(mod(floor(bay), float(edges.length())))];
	return vec2(abs(at.x - mix(ends.x, ends.y, fract(bay))), abs(fract(bay) - 0.5) * span);
}

void fragment() {
	vec2 uv = projection(pos);
	vec2 p = vec2(pos.x, pos.z - travel);
	float waves = gnoise(p * vec2(1.34, 6.6) + seconds * vec2(0.08, 0.71));
	float fine = gnoise(p * vec2(3.3, 15.5) - seconds * vec2(0.21, 1.09));
	float weight = smoothstep(0.55, 0.76, uv.y);
	vec2 offset = vec2((waves - 0.5) * 0.06, (fine - 0.5) * 0.04);
	vec3 lake = texture(painting, uv + offset * weight).rgb;
	float sun = 1.0 - smoothstep(0.025, 0.26, abs(uv.x - 0.61 + offset.x));
	float glint = smoothstep(0.72, 0.85, waves * 0.68 + 0.32 * fine);
	vec3 jade = vec3(0.055, 0.27, 0.27) * (0.75 + 0.47 * waves);
	lake = mix(lake, jade, weight * (0.48 - 0.33 * sun));
	lake += weight * glint * mix(vec3(0.3, 0.38, 0.35), vec3(1.2, 0.9, 0.54), sun);
	vec2 drift = offset * 6.0;
	vec2 ray = (pos.xz - CAMERA_POSITION_WORLD.xz) / (CAMERA_POSITION_WORLD.y - pos.y);
	vec2 deck = bridge(pos.xz + ray * (-pos.y - 0.17) + drift);
	vec2 rail = bridge(pos.xz + ray * (-pos.y + 0.56) + drift);
	float posts = 1.0 - smoothstep(0.09, 0.20, rail.y);
	float red = 1.0 - smoothstep(0.05, 0.19 + 0.22 * posts, abs(rail.x - 1.48));
	float fade = 1.0 - smoothstep(23.0, 32.0, -pos.z);
	lake = mix(lake, vec3(0.33, 0.093, 0.044), red * fade * 0.46);
	lake = mix(lake, vec3(0.082, 0.051, 0.075), (1.0 - smoothstep(1.51, 1.77, deck.x)) * fade * 0.57);
	lake *= mix(1.0, 0.60 + 0.40 * smoothstep(1.38, 2.83, bridge(pos.xz + drift).x), fade);
	ALBEDO = lake;
}
