shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never;
#include "water.gdshaderinc"
#include "planar_reflection.gdshaderinc"

uniform float sparkle = 1.0;
uniform float surf = 0.0;
uniform float night = 0.0;
// Reflected disc in a still pool. Centre on the water, radius in world units.
uniform vec3 moon = vec3(0.0);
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
	float ring = surf > 0.0 ? 0.0 : rings(p * 0.23);
	float sheen = thin * (0.08 + 0.92 * opening) + ring * 0.14;
	vec3 water = COLOR.rgb * (0.51 + 0.48 * shoal + 0.24 * glass + 0.27 * (peak - 0.5));
	water *= mix(vec3(1.0), vec3(0.70, 0.43, 0.86), night);
	// The low sun gilds the open crests. The hollows keep their green.
	float ember = smoothstep(0.29, 0.94, shoal + 0.33 * (glass - 0.5));
	water = mix(water, sunset.rgb, min(1.0, sunset_amount * (0.06 + 1.26 * ember)));
	vec3 flash = mix(glint.rgb, sunset.rgb * vec3(1.15, 0.70, 0.56), min(1.0, sunset_amount * 1.68));
	water = mix(water, foam.rgb, COLOR.a * smoothstep(0.24, 0.85, roll));
	float froth = 0.0;
	if (surf > 0.0) {
		// Long swells come in obliquely. In the shallows the front bends
		// around each pier and reef, then separates into wisps on the ebb.
		vec2 heading = flow / max(length(flow), 0.001);
		vec2 axis = vec2(dot(p, heading), dot(p, vec2(-heading.y, heading.x)));
		float t = wind_clock * swell_speed;
		float drift_line = fleck(axis * vec2(0.37, 0.52) - vec2(0.23, 0.13) * t);
		float wave = sin(axis.x * 1.56 - t + shoal * 2.4 + sin(axis.y * 0.82 - t * 0.56) * 0.71);
		float tide = sin(UV.x * 2.35 + t * 1.18 + drift_line * 2.9 + chop * 0.82);
		float lace = 0.46 * roll + 0.31 * chop + 0.23 * drift_line;
		float bank = 1.0 - smoothstep(0.0, 1.68, UV.x + 0.36 * (chop - 0.5));
		float fold = smoothstep(0.69, 1.0, wave + 0.26 * (roll - 0.5));
		froth = surf * (bank * smoothstep(0.34, 0.67, lace + 0.22 * tide) +
			0.57 * fold * smoothstep(0.45, 0.88, lace) * smoothstep(0.3, 0.72, glass));
		froth = clamp(froth + COLOR.a * lace, 0.0, 1.0);
		water *= 0.88 + 0.20 * wave + 0.27 * drift_line;
		water = mix(water, foam.rgb, froth);
		sheen += (0.09 + 1.55 * thin) * fold * smoothstep(0.36, 0.84, glass);
	}
	vec3 albedo;
	vec3 through;
	see_through(water, max(froth, COLOR.a), SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, albedo, through);
	vec2 slope = (vec2(roll, chop) - 0.5) * (0.10 + 0.22 * blow);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(slope.x, 0.0, slope.y));
	vec3 light = through * mix(vec3(1.0), vec3(0.78, 0.66, 0.84), night) + albedo * sky * (1.0 - 0.75 * night);
	// Bank distance in world units. Only nearby reeds, boats and trees
	// can reach the ray, so open water skips the depth samples altogether.
	if (mirror && UV.x < 6.0) {
		vec2 offset = (mat3(VIEW_MATRIX) * vec3(slope.x, 0.0, slope.y)).xy;
		vec2 uv = SCREEN_UV + offset * vec2(64.0, 128.0) / VIEWPORT_SIZE;
		vec4 reflected = planar_reflection(uv, VERTEX.z, VIEW_MATRIX, INV_VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, 16, 2.0);
		float weight = reflected.a * (1.0 - smoothstep(3.6, 6.0, UV.x)) * 0.64 * (1.0 - froth);
		albedo *= 1.0 - weight;
		light = mix(light, reflected.rgb * tint.rgb, weight);
	}
	ALBEDO = albedo;
	EMISSION = light + flash * sparkle * sheen * mix(1.35, 0.21, night);
	EMISSION += froth * mix(foam.rgb * 0.13, vec3(0.016, 0.17, 0.24), night);
	if (moon.z > 0.0 && night > 0.0) {
		// Resolve wavelets along the current horizon on either camera side.
		vec2 q = (mat3(VIEW_MATRIX) * vec3(p.x - moon.x, 0.0, p.y - moon.y)).xy / moon.z;
		// Leave dark water between short, offset reflections on the crests.
		float row = floor(q.y * 10.0);
		float phase = scatter(vec2(row, 2.0)) * 6.283;
		float t = wind_clock * 1.27;
		q.x += 0.21 * sin(phase + t) + (roll - 0.5) * (0.52 + 0.31 * blow);
		q.y += (chop - 0.5) * 0.19;
		float shard = scatter(vec2(floor(q.x * 2.8 + phase), row));
		float crest = smoothstep(0.31, 0.71, roll * 0.43 + shard * 0.47 + 0.21 * sin(phase - t));
		float face = (1.0 - smoothstep(0.56, 1.14, length(q))) * (0.04 + 0.94 * crest);
		float trail = exp(-dot(q * q, vec2(1.4, 0.085))) * (0.05 + thin * 0.63) * (0.4 + crest);
		EMISSION += night * night * (vec3(0.85, 0.85, 0.74) * (face + trail) + vec3(0.07, 0.17, 0.28) * exp(-length(q)));
	}
	ALPHA = 1.0;
	ROUGHNESS = 0.23;
	SPECULAR = 0.52;
}
