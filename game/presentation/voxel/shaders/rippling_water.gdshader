shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never;
#include "water.gdshaderinc"
#include "planar_reflection.gdshaderinc"

uniform float sparkle = 1.0;
uniform float night = 0.0;
uniform bool mirror = false;
uniform float wind_clock = 0.0;
uniform float wind_strength = 0.0;
uniform vec2 wind_dir = vec2(0.8, 0.6);

float scatter(vec2 at) {
	vec3 p = fract(at.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float fleck(vec2 at) {
	vec2 p = floor(at);
	vec2 t = fract(at);
	t = t*t*(3.0 - 2.0*t);
	return mix(mix(scatter(p), scatter(p+vec2(1.0,0.0)), t.x),
		mix(scatter(p+vec2(0.0,1.0)), scatter(p+vec2(1.0)), t.x), t.y);
}

// Occasional paired rings open and fade amongst the longer ripples.
// Each site moves after the last ring has completely faded.
float rings(vec2 p) {
	vec2 tile = floor(p);
	float t = wind_clock * 0.085 + scatter(tile);
	vec2 place = tile + floor(t);
	vec2 centre = 0.32 + 0.36 * vec2(scatter(place + 5.0), scatter(place + 14.0));
	float age = fract(t) * 4.2;
	float r = length(fract(p) - centre) - 0.28 * age;
	float gap = min(abs(r), abs(r + 0.078));
	return (1.0 - smoothstep(0.004, 0.021, gap)) * (1.0 - smoothstep(0.25, 1.0, age));
}

void fragment() {
	// One wind crosses the grass, the trees and the lake (VoxelWind.at).
	// Keep each facet on the water even as the player swaps camera sides.
	vec2 p = (floor(world.xz * 16.0) + 0.5) / 16.0;
	float wave = sin(wind_clock * 1.25 - dot(p, wind_dir) * 0.6);
	float blow = wind_strength * (0.25 + 0.75 * smoothstep(-0.3, 1.0, wave));
	vec2 drift = p - flow * speed * wind_clock;
	float shoal = fleck(drift * 0.34);
	float glass = fleck(drift * 0.78 + 0.12 * wind_clock);
	// Short strokes of light are broken where a second train of waves crosses.
	vec2 crease = vec2(p.x - p.y, p.x + p.y);
	float roll = fleck(crease * vec2(0.93, 4.5) - vec2(0.07, 0.46) * wind_clock + shoal * 2.4);
	float chop = fleck((crease.yx - 0.28 * crease) * vec2(1.78, 5.8) + vec2(0.6, 0.39) * wind_clock);
	float peak = 0.68 * roll + 0.32 * chop;
	float thin = smoothstep(0.74, 0.88, peak + 0.083 * blow);
	float opening = smoothstep(0.44, 0.80, 0.32 * shoal + 0.68 * glass);
	float ring = rings(p * 0.23);
	float sheen = thin * (0.08 + 0.92 * opening) + ring * 0.14;
	vec3 water = COLOR.rgb * (0.51 + 0.48 * shoal + 0.24 * glass + 0.27 * (peak - 0.5));
	water *= mix(vec3(1.0), vec3(0.70, 0.43, 0.86), night);
	// The low sun gilds the open crests. The hollows keep their green.
	float ember = smoothstep(0.29, 0.94, shoal + 0.33 * (glass - 0.5));
	water = mix(water, sunset.rgb, min(1.0, sunset_amount * (0.06 + 1.26 * ember)));
	vec3 flash = mix(glint.rgb, sunset.rgb * vec3(1.15, 0.70, 0.56), min(1.0, sunset_amount * 1.68));
	water = mix(water, foam.rgb, COLOR.a * smoothstep(0.24, 0.85, roll));
	vec3 albedo;
	vec3 through;
	see_through(water, COLOR.a, SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, albedo, through);
	vec2 slope = (vec2(roll, chop) - 0.5) * (0.10 + 0.22 * blow);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(slope.x, 0.0, slope.y));
	vec3 light = through * mix(vec3(1.0), vec3(0.78, 0.66, 0.84), night) + albedo * sky * (1.0 - 0.75 * night);
	// Bank distance in world units. Only nearby reeds, boats and trees
	// can reach the ray, so open water skips the depth samples altogether.
	if (mirror && UV.x < 6.0) {
		vec2 offset = (mat3(VIEW_MATRIX) * vec3(slope.x, 0.0, slope.y)).xy;
		vec2 uv = SCREEN_UV + offset * vec2(64.0, 128.0) / VIEWPORT_SIZE;
		vec4 reflected = planar_reflection(uv, VERTEX.z, VIEW_MATRIX, INV_VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, 16, 2.0);
		float weight = reflected.a * (1.0 - smoothstep(3.6, 6.0, UV.x)) * 0.64;
		albedo *= 1.0 - weight;
		light = mix(light, reflected.rgb * tint.rgb, weight);
	}
	ALBEDO = albedo;
	EMISSION = light + flash * sparkle * sheen * mix(1.35, 0.21, night);
	ALPHA = 1.0;
	ROUGHNESS = 0.23;
	SPECULAR = 0.52;
}
