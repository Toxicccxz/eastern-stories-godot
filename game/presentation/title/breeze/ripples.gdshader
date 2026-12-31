shader_type spatial;
render_mode unshaded;
#include "res://presentation/title/breeze/panorama.gdshaderinc"

uniform vec2 centre;
uniform vec2 landing;
uniform vec3 lamp;
uniform vec2 turn;
uniform float radius;
uniform float span;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The same fixed lake coordinates as the planks, piers and lily beds.
vec2 lake_space(vec2 at) {
	return mat2(turn, vec2(-turn.y, turn.x)) * (at - centre);
}

void fragment() {
	vec2 uv = panorama_uv(pos);
	vec2 p = lake_space(pos.xz);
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
	float deck = abs(length(lake_space(pos.xz + ray * (-pos.y - 0.17) + drift)) - radius);
	vec2 top = pos.xz + ray * (-pos.y + 0.56) + drift;
	vec2 rail = lake_space(top);
	float arc = atan(rail.y, -rail.x) * radius;
	float posts = 1.0 - smoothstep(0.09, 0.20, abs(mod(arc + span * 0.5, span) - span * 0.5));
	float red = 1.0 - smoothstep(0.05, 0.19 + 0.22 * posts, abs(abs(length(rail) - radius) - 1.48));
	vec2 across = normalize(centre - landing);
	mat2 quay = mat2(across, vec2(-across.y, across.x));
	// The reflections end with the bridge, even at the edge of an ultrawide frame.
	float fade = smoothstep(-1.0, 4.0, dot(top - landing, quay[1]));
	lake = mix(lake, vec3(0.33, 0.093, 0.044), red * fade * 0.46);
	lake = mix(lake, vec3(0.082, 0.051, 0.075), (1.0 - smoothstep(1.51, 1.77, deck)) * fade * 0.57);
	lake *= mix(1.0, 0.60 + 0.40 * smoothstep(1.38, 2.83, abs(length(p + drift) - radius)), fade);
	// Follow the two edges of the landing, oriented along the same
	// tangent as the end of the bridge. Reflection breaks into ripples.
	vec2 local = (pos.xz + ray * (0.28 - pos.y) + drift * 3.0 - landing) * quay;
	float base = (1.0 - smoothstep(7.0, 8.8, abs(local.x))) * smoothstep(-13.0, -10.0, local.y) * (1.0 - smoothstep(1.1, 2.2, local.y));
	lake = mix(lake, vec3(0.10, 0.091, 0.096), base * 0.65);
	vec2 crown = (pos.xz + ray * (lamp.y - pos.y) + drift * 6.0 - landing) * quay;
	float trees = (1.0 - smoothstep(6.1, 8.5, abs(crown.x))) * smoothstep(1.2, 3.6, abs(crown.x));
	trees *= smoothstep(-13.5, -8.5, crown.y) * (1.0 - smoothstep(-1.6, 1.5, crown.y));
	lake = mix(lake, vec3(0.12, 0.19, 0.112), trees * 0.4);
	float light = length((vec2(abs(crown.x), crown.y) - lamp.xz) * vec2(1.0, 0.56));
	lake += vec3(0.37, 0.146, 0.022) * (1.0 - smoothstep(0.09, 0.76, light));
	ALBEDO = lake;
}
